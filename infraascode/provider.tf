###############################################################################
# Providers Configuration
# Configures Azure, Microsoft Entra ID, and Kubernetes providers
###############################################################################

data "azurerm_client_config" "current" {}

provider "azurerm" {
  features {
    key_vault {
      purge_soft_delete_on_destroy    = false
      recover_soft_deleted_key_vaults = true
    }
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
  use_oidc = true
}

provider "azuread" {
  tenant_id = data.azurerm_client_config.current.tenant_id
  use_cli   = true
}

provider "kubernetes" {
  host                   = module.aks_platform.cluster_endpoint
  cluster_ca_certificate = base64decode(module.aks_platform.cluster_ca_certificate)

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "kubelogin"
    args        = ["get-token", "--login", "azurecli", "--server-id", "6dae42f8-4368-4678-94ff-3960e28e3630"]
  }
}
