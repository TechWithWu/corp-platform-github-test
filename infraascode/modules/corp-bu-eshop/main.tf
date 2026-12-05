###############################################################################
# corp-bu-eshop Sub-Module
# Provisions Resource Group rg_bu_eshop, AVM Key Vault, Azure SQL Server/DB,
# and a federated workload identity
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
    azuread_authentication_only = false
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

# 4. Dedicated workload identity for eShop workloads
resource "azurerm_user_assigned_identity" "workload" {
  name                = var.workload_identity_name
  resource_group_name = azurerm_resource_group.rg_bu_eshop.name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_federated_identity_credential" "workload" {
  name                = "fic-${var.kubernetes_namespace}"
  resource_group_name = azurerm_resource_group.rg_bu_eshop.name
  parent_id           = azurerm_user_assigned_identity.workload.id
  audience            = ["api://AzureADTokenExchange"]
  issuer              = var.aks_oidc_issuer_url
  subject             = "system:serviceaccount:${var.kubernetes_namespace}:workload-identity"
}

resource "azurerm_role_assignment" "workload_kv_secrets_user" {
  scope                            = module.key_vault.resource_id
  role_definition_name             = "Key Vault Secrets User"
  principal_id                     = azurerm_user_assigned_identity.workload.principal_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

resource "kubernetes_service_account_v1" "workload" {
  metadata {
    name      = "workload-identity"
    namespace = var.kubernetes_namespace
    annotations = {
      "azure.workload.identity/client-id" = azurerm_user_assigned_identity.workload.client_id
    }
  }

  depends_on = [azurerm_federated_identity_credential.workload]
}

resource "kubernetes_manifest" "key_vault_secret_provider_class" {
  count = length(var.key_vault_secret_names) > 0 ? 1 : 0

  manifest = {
    apiVersion = "secrets-store.csi.x-k8s.io/v1"
    kind       = "SecretProviderClass"
    metadata = {
      name      = "azure-keyvault-secrets"
      namespace = var.kubernetes_namespace
    }
    spec = {
      provider = "azure"
      parameters = {
        clientID             = azurerm_user_assigned_identity.workload.client_id
        keyvaultName         = var.key_vault_name
        tenantId             = data.azurerm_client_config.current.tenant_id
        usePodIdentity       = "false"
        useVMManagedIdentity = "false"
        objects = yamlencode({
          array = [
            for secret_name in var.key_vault_secret_names :
            "objectName: ${secret_name}\nobjectType: secret\nobjectVersion: \"\""
          ]
        })
      }
    }
  }

  depends_on = [kubernetes_service_account_v1.workload]
}

resource "kubernetes_manifest" "workload_data_egress" {
  manifest = {
    apiVersion = "cilium.io/v2"
    kind       = "CiliumNetworkPolicy"
    metadata = {
      name      = "allow-workload-identity-data-egress"
      namespace = var.kubernetes_namespace
    }
    spec = {
      endpointSelector = {
        matchLabels = {
          "azure.workload.identity/use" = "true"
        }
      }
      egress = [
        {
          toEndpoints = [{
            matchLabels = {
              "k8s:io.kubernetes.pod.namespace" = "kube-system"
            }
          }]
          toPorts = [{
            ports = [
              { port = "53", protocol = "UDP" },
              { port = "53", protocol = "TCP" },
            ]
            rules = {
              dns = [{ matchPattern = "*" }]
            }
          }]
        },
        {
          toFQDNs = [
            { matchName = "login.microsoftonline.com" },
            { matchName = "${var.key_vault_name}.vault.azure.net" },
          ]
          toPorts = [{
            ports = [{
              port     = "443"
              protocol = "TCP"
            }]
          }]
        },
        {
          toFQDNs = [{
            matchName = "${var.sql_server_name}.database.windows.net"
          }]
          toPorts = [{
            ports = [{
              port     = "1433"
              protocol = "TCP"
            }]
          }]
        }
      ]
    }
  }
}
