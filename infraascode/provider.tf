###############################################################################
# Providers Configuration
# Configures Azure, AzAPI, Kubernetes, and Helm providers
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

provider "azapi" {
  use_oidc = true
}

provider "kubernetes" {
  host                   = module.aks_platform.admin_cluster_endpoint
  client_certificate     = base64decode(module.aks_platform.admin_cluster_certificate)
  client_key             = base64decode(module.aks_platform.admin_cluster_key)
  cluster_ca_certificate = base64decode(module.aks_platform.cluster_ca_certificate)
}

provider "helm" {
  kubernetes {
    host                   = module.aks_platform.admin_cluster_endpoint
    client_certificate     = base64decode(module.aks_platform.admin_cluster_certificate)
    client_key             = base64decode(module.aks_platform.admin_cluster_key)
    cluster_ca_certificate = base64decode(module.aks_platform.cluster_ca_certificate)
  }
}
