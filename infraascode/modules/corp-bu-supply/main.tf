###############################################################################
# corp-bu-supply Sub-Module
# Provisions supply resources and its federated AKS workload integration
###############################################################################

data "azurerm_client_config" "current" {}

locals {
  product_name           = "supply-api"
  workload_identity_name = "id-corp-bu-supply-${local.product_name}-${var.environment}"
}

resource "azurerm_resource_group" "rg_bu_supply" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

module "key_vault" {
  source  = "Azure/avm-res-keyvault-vault/azurerm"
  version = "~> 0.9.0"

  name                           = var.key_vault_name
  resource_group_name            = azurerm_resource_group.rg_bu_supply.name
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

  diagnostic_settings = var.existing_log_analytics_workspace_id != "" ? {
    kv_diagnostics = {
      name                  = "kv-diagnostics"
      workspace_resource_id = var.existing_log_analytics_workspace_id
    }
  } : {}

  tags = var.tags
}

resource "azurerm_user_assigned_identity" "workload" {
  name                = local.workload_identity_name
  resource_group_name = azurerm_resource_group.rg_bu_supply.name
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
