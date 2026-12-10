###############################################################################
# Providers Configuration
# Configures Azure, Kubernetes, Helm, and Argo CD providers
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

provider "kubernetes" {
  host                   = module.aks_platform.cluster_endpoint
  cluster_ca_certificate = base64decode(module.aks_platform.cluster_ca_certificate)

  exec {
    api_version = "client.authentication.k8s.io/v1beta1"
    command     = "kubelogin"
    args        = ["get-token", "--login", "azurecli"]
  }
}

provider "helm" {
  kubernetes {
    host                   = module.aks_platform.cluster_endpoint
    cluster_ca_certificate = base64decode(module.aks_platform.cluster_ca_certificate)

    exec {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "kubelogin"
      args        = ["get-token", "--login", "azurecli"]
    }
  }
}

provider "argocd" {
  core = true
}
