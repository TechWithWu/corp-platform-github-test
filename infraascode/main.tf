###############################################################################
# Main Infrastructure Orchestration
# Provisions Resource Groups, VNet, AKS, ACR, Key Vault, Azure SQL, Private Endpoints,
# Role Assignments, and Passwordless Service Connectors using Azure Verified Modules (AVM)
###############################################################################

resource "random_id" "unique" {
  byte_length = 4
}

###############################################################################
# 1. Resource Groups
###############################################################################

# Resource group for shared platform resources (AKS, ACR, VNet)
resource "azurerm_resource_group" "rg_bu_shared" {
  name     = var.resource_group_bu_shared_name
  location = var.location
  tags     = local.tags
}

# Resource group for eShop business unit resources (Key Vault, SQL Database)
resource "azurerm_resource_group" "rg_bu_eshop" {
  name     = var.resource_group_bu_eshop_name
  location = var.location
  tags     = local.tags
}

###############################################################################
# 2. Network Security Group for subnet_bu_eshop
# Restricts access by default to traffic originating from subnet_bu_shared
###############################################################################

resource "azurerm_network_security_group" "nsg_bu_eshop" {
  name                = local.nsg_eshop_name
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_bu_eshop.name
  tags                = local.tags

  # Allow inbound SQL traffic (port 1433) strictly from subnet_bu_shared
  security_rule {
    name                       = "Allow-SQL-From-SharedSubnet"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "1433"
    source_address_prefixes    = var.subnet_bu_shared_prefixes
    destination_address_prefix = "*"
  }

  # Allow inbound HTTPS traffic (port 443) strictly from subnet_bu_shared
  security_rule {
    name                       = "Allow-HTTPS-From-SharedSubnet"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "443"
    source_address_prefixes    = var.subnet_bu_shared_prefixes
    destination_address_prefix = "*"
  }

  # Default Network Deny: Block all other inbound traffic into subnet_bu_eshop
  security_rule {
    name                       = "Deny-All-Other-Inbound"
    priority                   = 1000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "*"
    destination_address_prefix = "*"
  }
}

###############################################################################
# 3. Virtual Network & Subnets (AVM Module)
###############################################################################

module "virtual_network" {
  source  = "Azure/avm-res-network-virtualnetwork/azurerm"
  version = "~> 0.8.0"

  name                = local.vnet_name
  resource_group_name = azurerm_resource_group.rg_bu_shared.name
  location            = var.location
  address_space       = var.vnet_address_space

  subnets = {
    subnet_bu_shared = {
      name             = local.subnet_shared_name
      address_prefixes = var.subnet_bu_shared_prefixes
      service_endpoints = [
        "Microsoft.KeyVault",
        "Microsoft.Sql",
        "Microsoft.ContainerRegistry"
      ]
    }
    subnet_bu_eshop = {
      name                      = local.subnet_eshop_name
      address_prefixes          = var.subnet_bu_eshop_prefixes
      network_security_group_id = azurerm_network_security_group.nsg_bu_eshop.id
      service_endpoints         = ["Microsoft.KeyVault", "Microsoft.Sql"]
    }
    subnet_bu_eshop_pe = {
      name                              = local.subnet_pe_name
      address_prefixes                  = var.subnet_bu_eshop_pe_prefixes
      private_endpoint_network_policies = "Enabled"
    }
  }

  tags = local.tags
}

###############################################################################
# 4. Azure Container Registry (AVM Module)
# Disabled admin user for passwordless Entra ID authentication
###############################################################################

module "container_registry" {
  source  = "Azure/avm-res-containerregistry-registry/azurerm"
  version = "~> 0.4.0"

  name                          = local.acr_name
  resource_group_name           = azurerm_resource_group.rg_bu_shared.name
  location                      = var.location
  sku                           = var.acr_sku
  admin_enabled                 = false # Enforces passwordless token & managed identity authentication
  public_network_access_enabled = true
  tags                          = local.tags
}

###############################################################################
# 5. AKS Cluster (AVM Module)
# Configured with Azure CNI Overlay and Cilium for advanced network policies
###############################################################################

module "aks" {
  source  = "Azure/avm-res-containerservice-managedcluster/azurerm"
  version = "~> 0.3.0"

  name                = local.aks_cluster_name
  resource_group_name = azurerm_resource_group.rg_bu_shared.name
  location            = var.location
  kubernetes_version  = var.aks_kubernetes_version
  dns_prefix          = local.aks_dns_prefix

  managed_identities = {
    system_assigned = true
  }

  # Cilium data plane & network policy enforcement on Azure CNI Overlay
  network_plugin      = "azure"
  network_plugin_mode = "overlay"
  network_data_plane  = "cilium"
  network_policy      = "cilium"

  vnet_subnet_id = module.virtual_network.subnets[local.subnet_shared_name].resource_id

  default_node_pool = {
    name                = "systempool"
    vm_size             = var.aks_system_vm_size
    node_count          = var.aks_system_node_count
    min_count           = var.aks_system_node_min_count
    max_count           = var.aks_system_node_max_count
    enable_auto_scaling = true
    os_disk_size_gb     = 128
    vnet_subnet_id      = module.virtual_network.subnets[local.subnet_shared_name].resource_id
  }

  # Observability: Wires directly into the pre-existing Log Analytics Workspace without creating new monitoring resources
  diagnostic_settings = var.existing_log_analytics_workspace_id != "" ? {
    aks_diagnostics = {
      name                  = "aks-diagnostics"
      workspace_resource_id = var.existing_log_analytics_workspace_id
    }
  } : {}

  tags = local.tags
}

###############################################################################
# 6. Passwordless Role Assignment: AKS Kubelet AcrPull on ACR
###############################################################################

resource "azurerm_role_assignment" "aks_kubelet_acr_pull" {
  scope                = module.container_registry.resource_id
  role_definition_name = "AcrPull"
  principal_id         = try(module.aks.kubelet_identity[0].object_id, module.aks.resource.kubelet_identity[0].object_id, "")
}

###############################################################################
# 7. Azure Key Vault in rg_bu_eshop (AVM Module)
# Restricts access by default to subnet_bu_shared via network ACLs
###############################################################################

module "key_vault" {
  source  = "Azure/avm-res-keyvault-vault/azurerm"
  version = "~> 0.9.0"

  name                       = local.key_vault_name
  resource_group_name        = azurerm_resource_group.rg_bu_eshop.name
  location                   = var.location
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  enable_rbac_authorization  = true
  purge_protection_enabled   = false
  soft_delete_retention_days = 7

  network_acls = {
    default_action             = "Deny"
    bypass                     = "AzureServices"
    virtual_network_subnet_ids = [module.virtual_network.subnets[local.subnet_shared_name].resource_id]
  }

  # Wire diagnostic settings to existing Log Analytics Workspace
  diagnostic_settings = var.existing_log_analytics_workspace_id != "" ? {
    kv_diagnostics = {
      name                  = "kv-diagnostics"
      workspace_resource_id = var.existing_log_analytics_workspace_id
    }
  } : {}

  tags = local.tags
}

###############################################################################
# 8. Azure SQL Server & SQL Database in rg_bu_eshop
# Network-restricted, passwordless Entra ID admin enabled
###############################################################################

resource "random_password" "sql_admin_password" {
  length           = 24
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "azurerm_mssql_server" "sql_server" {
  name                          = local.sql_server_name
  resource_group_name           = azurerm_resource_group.rg_bu_eshop.name
  location                      = var.location
  version                       = "12.0"
  minimum_tls_version           = "1.2"
  public_network_access_enabled = false

  administrator_login          = var.sql_admin_username
  administrator_login_password = random_password.sql_admin_password.result

  # Passwordless Entra ID administrator
  azuread_administrator {
    login_username              = var.sql_entra_admin_login
    object_id                   = coalesce(var.sql_entra_admin_object_id, data.azurerm_client_config.current.object_id)
    azuread_authentication_only = true
  }

  tags = local.tags
}

# Restrict VNet access to traffic originating from subnet_bu_shared
resource "azurerm_mssql_virtual_network_rule" "sql_vnet_rule_shared" {
  name      = "allow-subnet-bu-shared"
  server_id = azurerm_mssql_server.sql_server.id
  subnet_id = module.virtual_network.subnets[local.subnet_shared_name].resource_id
}

# Azure SQL Database for eShop
resource "azurerm_mssql_database" "sql_db" {
  name         = local.sql_database_name
  server_id    = azurerm_mssql_server.sql_server.id
  sku_name     = var.sql_database_sku
  max_size_gb  = 50
  enclave_type = "VBS"

  tags = local.tags
}

###############################################################################
# 9. Private Endpoints & Private DNS for rg_bu_eshop Resources
###############################################################################

# Private DNS Zone for Key Vault
resource "azurerm_private_dns_zone" "dns_vault" {
  name                = "privatelink.vaultcore.azure.net"
  resource_group_name = azurerm_resource_group.rg_bu_eshop.name
  tags                = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "dns_link_vault" {
  name                  = "link-vault-vnet"
  resource_group_name   = azurerm_resource_group.rg_bu_eshop.name
  private_dns_zone_name = azurerm_private_dns_zone.dns_vault.name
  virtual_network_id    = module.virtual_network.resource_id
  registration_enabled  = false
  tags                  = local.tags
}

resource "azurerm_private_endpoint" "pe_key_vault" {
  name                = "pe-${local.key_vault_name}"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_bu_eshop.name
  subnet_id           = module.virtual_network.subnets[local.subnet_pe_name].resource_id
  tags                = local.tags

  private_service_connection {
    name                           = "psc-keyvault"
    private_connection_resource_id = module.key_vault.resource_id
    is_manual_connection           = false
    subresource_names              = ["vault"]
  }

  private_dns_zone_group {
    name                 = "vault-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.dns_vault.id]
  }
}

# Private DNS Zone for Azure SQL
resource "azurerm_private_dns_zone" "dns_sql" {
  name                = "privatelink.database.windows.net"
  resource_group_name = azurerm_resource_group.rg_bu_eshop.name
  tags                = local.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "dns_link_sql" {
  name                  = "link-sql-vnet"
  resource_group_name   = azurerm_resource_group.rg_bu_eshop.name
  private_dns_zone_name = azurerm_private_dns_zone.dns_sql.name
  virtual_network_id    = module.virtual_network.resource_id
  registration_enabled  = false
  tags                  = local.tags
}

resource "azurerm_private_endpoint" "pe_sql" {
  name                = "pe-${local.sql_server_name}"
  location            = var.location
  resource_group_name = azurerm_resource_group.rg_bu_eshop.name
  subnet_id           = module.virtual_network.subnets[local.subnet_pe_name].resource_id
  tags                = local.tags

  private_service_connection {
    name                           = "psc-sql"
    private_connection_resource_id = azurerm_mssql_server.sql_server.id
    is_manual_connection           = false
    subresource_names              = ["sqlServer"]
  }

  private_dns_zone_group {
    name                 = "sql-dns-zone-group"
    private_dns_zone_ids = [azurerm_private_dns_zone.dns_sql.id]
  }
}

###############################################################################
# 10. Passwordless Azure Service Connectors
# Links AKS compute to Key Vault and SQL Database via Managed Identity
###############################################################################

# Service Connector: AKS to Key Vault (Passwordless)
resource "azapi_resource" "connector_aks_to_keyvault" {
  type      = "Microsoft.ServiceLinker/linkers@2022-11-01-preview"
  name      = "conn_aks_to_keyvault"
  parent_id = module.aks.resource_id

  body = {
    properties = {
      targetService = {
        type = "AzureResource"
        id   = module.key_vault.resource_id
      }
      authInfo = {
        authType = "systemAssignedIdentity"
      }
      clientType = "dotnet"
    }
  }
}

# Service Connector: AKS to Azure SQL (Passwordless)
resource "azapi_resource" "connector_aks_to_sql" {
  type      = "Microsoft.ServiceLinker/linkers@2022-11-01-preview"
  name      = "conn_aks_to_sql"
  parent_id = module.aks.resource_id

  body = {
    properties = {
      targetService = {
        type = "AzureResource"
        id   = azurerm_mssql_database.sql_db.id
      }
      authInfo = {
        authType = "systemAssignedIdentity"
      }
      clientType = "dotnet"
    }
  }
}

# RBAC: Grant AKS identity Key Vault Secrets User permissions for passwordless access
resource "azurerm_role_assignment" "aks_kv_secrets_user" {
  scope                = module.key_vault.resource_id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = try(module.aks.kubelet_identity[0].object_id, module.aks.resource.kubelet_identity[0].object_id, "")
}