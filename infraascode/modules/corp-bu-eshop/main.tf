###############################################################################
# corp-bu-eshop Sub-Module
# Provisions Resource Group rg_bu_eshop, AVM Key Vault, Azure SQL Server/DB,
# and Passwordless Service Connectors
###############################################################################

data "azurerm_client_config" "current" {}

# 1. Resource Group for eShop
resource "azurerm_resource_group" "rg_bu_eshop" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

# 2. Azure Key Vault (AVM Module)
module "key_vault" {
  source  = "Azure/avm-res-keyvault-vault/azurerm"
  version = "~> 0.9.0"

  name                           = var.key_vault_name
  resource_group_name            = azurerm_resource_group.rg_bu_eshop.name
  location                       = var.location
  tenant_id                      = data.azurerm_client_config.current.tenant_id
  sku_name                       = "standard"
  legacy_access_policies_enabled = false
  purge_protection_enabled       = false
  soft_delete_retention_days     = 7

  # Observability: Consumes existing Log Analytics Workspace
  diagnostic_settings = var.existing_log_analytics_workspace_id != "" ? {
    kv_diagnostics = {
      name                  = "kv-diagnostics"
      workspace_resource_id = var.existing_log_analytics_workspace_id
    }
  } : {}

  tags = var.tags
}

# 3. Azure SQL Server & Database
resource "random_password" "sql_admin_password" {
  length           = 24
  special          = true
  override_special = "!#$%&*()-_=+[]{}<>:?"
}

resource "azurerm_mssql_server" "sql_server" {
  name                          = var.sql_server_name
  resource_group_name           = azurerm_resource_group.rg_bu_eshop.name
  location                      = var.location
  version                       = "12.0"
  minimum_tls_version           = "1.2"
  public_network_access_enabled = true

  administrator_login          = var.sql_admin_username
  administrator_login_password = random_password.sql_admin_password.result

  # Passwordless Entra ID administrator
  azuread_administrator {
    login_username              = var.sql_entra_admin_login
    object_id                   = coalesce(var.sql_entra_admin_object_id, data.azurerm_client_config.current.object_id)
    azuread_authentication_only = true
  }

  tags = var.tags
}

# Allow Azure-hosted workloads to reach the public SQL endpoint.
resource "azurerm_mssql_firewall_rule" "allow_azure_services" {
  name             = "AllowAzureServices"
  server_id        = azurerm_mssql_server.sql_server.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}

# Azure SQL Database for eShop
resource "azurerm_mssql_database" "sql_db" {
  name        = var.sql_database_name
  server_id   = azurerm_mssql_server.sql_server.id
  sku_name    = var.sql_database_sku
  max_size_gb = var.sql_database_sku == "Basic" ? 2 : 50

  tags = var.tags
}

# 4. Passwordless Azure Service Connectors
# Service Connector: AKS to Key Vault (Passwordless)
resource "azapi_resource" "connector_aks_to_keyvault" {
  type      = "Microsoft.ServiceLinker/linkers@2022-11-01-preview"
  name      = "conn_aks_to_keyvault"
  parent_id = var.aks_cluster_id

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
  parent_id = var.aks_cluster_id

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

# 7. Role Assignments: Grant AKS identity Key Vault Secrets User and SQL DB Contributor permissions
resource "azurerm_role_assignment" "aks_kv_secrets_user" {
  scope                = module.key_vault.resource_id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = var.aks_identity_principal_id
}

resource "azurerm_role_assignment" "aks_sql_contributor" {
  scope                = azurerm_mssql_server.sql_server.id
  role_definition_name = "SQL DB Contributor"
  principal_id         = var.aks_identity_principal_id
}
