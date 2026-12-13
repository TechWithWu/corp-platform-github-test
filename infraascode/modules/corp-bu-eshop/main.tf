###############################################################################
# corp-bu-eshop Sub-Module
# Provisions Resource Group rg_bu_eshop, AVM Key Vault, Azure SQL Server/DB,
# and a federated workload identity
###############################################################################

data "azurerm_client_config" "current" {}

locals {
  product_name           = "eshop-api"
  workload_identity_name = "id-corp-bu-eshop-${local.product_name}-${var.environment}"
  dba_group_name         = "corp-bu-eshop-dba-${var.environment_suffix}"
}

resource "azuread_group" "dba" {
  display_name     = local.dba_group_name
  description      = "Database administrators for the eShop SQL server."
  security_enabled = true
}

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
  network_acls = {
    bypass         = "AzureServices"
    default_action = "Allow"
  }
  purge_protection_enabled   = false
  soft_delete_retention_days = 7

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
resource "azurerm_mssql_server" "sql_server" {
  name                          = var.sql_server_name
  resource_group_name           = azurerm_resource_group.rg_bu_eshop.name
  location                      = var.location
  version                       = "12.0"
  minimum_tls_version           = "1.2"
  public_network_access_enabled = true

  azuread_administrator {
    login_username              = local.dba_group_name
    object_id                   = azuread_group.dba.object_id
    azuread_authentication_only = true
  }

  tags = var.tags
}

# Allow all public IPv4 clients to reach the SQL endpoint.
resource "azurerm_mssql_firewall_rule" "allow_public_access" {
  name             = "AllowPublicAccess"
  server_id        = azurerm_mssql_server.sql_server.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "255.255.255.255"
}

# Azure SQL Database for eShop
resource "azurerm_mssql_database" "sql_db" {
  name        = var.sql_database_name
  server_id   = azurerm_mssql_server.sql_server.id
  sku_name    = var.sql_database_sku
  max_size_gb = var.sql_database_sku == "Basic" ? 2 : 50

  tags = var.tags
}

resource "azurerm_key_vault_secret" "sql_connection_string" {
  name         = "sql-connection-string-${var.environment}"
  key_vault_id = module.key_vault.resource_id
  content_type = "application/connection-string"
  depends_on   = [azurerm_role_assignment.current_user_secrets_officer]
  value = join(";", [
    "Server=tcp:${azurerm_mssql_server.sql_server.fully_qualified_domain_name},1433",
    "Initial Catalog=${azurerm_mssql_database.sql_db.name}",
    "Encrypt=True",
    "TrustServerCertificate=False",
    "Connection Timeout=30",
    "Authentication=Active Directory Default",
  ])
}

# 4. Dedicated workload identity for eShop workloads
resource "azurerm_user_assigned_identity" "workload" {
  name                = local.workload_identity_name
  resource_group_name = azurerm_resource_group.rg_bu_eshop.name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_federated_identity_credential" "workload" {
  name      = "fic-${var.kubernetes_namespace}"
  parent_id = azurerm_user_assigned_identity.workload.id
  audience  = ["api://AzureADTokenExchange"]
  issuer    = var.aks_oidc_issuer_url
  subject   = "system:serviceaccount:${var.kubernetes_namespace}:workload-identity"
}

resource "azurerm_role_assignment" "workload_kv_secrets_user" {
  scope                            = module.key_vault.resource_id
  role_definition_name             = "Key Vault Secrets User"
  principal_id                     = azurerm_user_assigned_identity.workload.principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

resource "azurerm_role_assignment" "current_user_secrets_officer" {
  scope                = module.key_vault.resource_id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = var.current_context_user_object_id
  principal_type       = "User"
}