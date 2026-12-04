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

# Kubernetes provider dynamically configured from AKS cluster outputs in shared_platform module
provider "kubernetes" {
  host                   = try(module.shared_platform.admin_cluster_endpoint, "")
  client_certificate     = try(base64decode(module.shared_platform.admin_cluster_certificate), null)
  client_key             = try(base64decode(module.shared_platform.admin_cluster_key), null)
  cluster_ca_certificate = try(base64decode(module.shared_platform.cluster_ca_certificate), null)
}

# Helm provider for deploying Argo CD onto the AKS cluster
provider "helm" {
  kubernetes {
    host                   = try(module.shared_platform.admin_cluster_endpoint, "")
    client_certificate     = try(base64decode(module.shared_platform.admin_cluster_certificate), null)
    client_key             = try(base64decode(module.shared_platform.admin_cluster_key), null)
    cluster_ca_certificate = try(base64decode(module.shared_platform.cluster_ca_certificate), null)
  }
}
