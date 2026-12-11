###############################################################################
# Kubernetes Workloads Sub-Module
# Provisions Namespaces, Argo CD configuration, and Cilium Baseline Network Policies
###############################################################################

locals {
  platform_namespace = "platform-${var.environment}"
}

# 1. Workload and platform namespaces
resource "kubernetes_namespace" "bu_supply" {
  metadata {
    name = var.business_units["supply"].namespace
    labels = {
      "app.kubernetes.io/part-of"   = "corp-bu-supply"
      "kubernetes.io/metadata.name" = var.business_units["supply"].namespace
      "environment"                 = var.environment
    }
  }
}

resource "kubernetes_namespace" "bu_eshop" {
  metadata {
    name = var.business_units["eshop"].namespace
    labels = {
      "app.kubernetes.io/part-of"   = "corp-bu-eshop"
      "kubernetes.io/metadata.name" = var.business_units["eshop"].namespace
      "environment"                 = var.environment
    }
  }
}

resource "kubernetes_namespace" "platform" {
  metadata {
    name = local.platform_namespace
    labels = {
      "app.kubernetes.io/part-of" = "platform"
      environment                 = var.environment
    }
  }
}

# 2. Configure the platform project and repository.
resource "kubernetes_secret_v1" "platform_repository" {
  metadata {
    name      = "platform-repository"
    namespace = var.argocd_namespace
    labels = {
      "argocd.argoproj.io/secret-type" = "repository"
    }
  }

  data = {
    url                     = var.platform_argocd_repository_url
    type                    = "git"
    project                 = "platform-${var.environment}"
    githubAppID             = var.argocd_github_app_id
    githubAppInstallationID = var.argocd_github_app_installation_id
    githubAppPrivateKey     = var.argocd_github_app_private_key
  }
}

resource "kubernetes_manifest" "platform_project" {
  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "AppProject"
    metadata = {
      name      = "platform-${var.environment}"
      namespace = var.argocd_namespace
    }
    spec = {
      description = "Shared platform configuration for ${var.environment}."
      sourceRepos = [var.platform_argocd_repository_url]
      destinations = [{
        server    = "https://kubernetes.default.svc"
        namespace = local.platform_namespace
      }]
      namespaceResourceWhitelist = [{
        group = "*"
        kind  = "*"
      }]
      clusterResourceWhitelist = [{
        group = "cilium.io"
        kind  = "CiliumClusterwideNetworkPolicy"
      }]
    }
  }

  depends_on = [
    kubernetes_namespace.platform,
    kubernetes_secret_v1.platform_repository,
  ]
}

# 3. Configure business-unit projects, repositories, and Applications.
resource "kubernetes_secret_v1" "business_unit_repository" {
  for_each = var.business_units

  metadata {
    name      = "repository-${each.key}"
    namespace = var.argocd_namespace
    labels = {
      "argocd.argoproj.io/secret-type" = "repository"
    }
  }

  data = {
    url                     = each.value.argocd_repository_url
    type                    = "git"
    project                 = "app-${each.key}-${var.environment}"
    githubAppID             = var.argocd_github_app_id
    githubAppInstallationID = var.argocd_github_app_installation_id
    githubAppPrivateKey     = var.argocd_github_app_private_key
  }
}

resource "kubernetes_manifest" "business_unit_project" {
  for_each = var.business_units

  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "AppProject"
    metadata = {
      name      = "app-${each.key}-${var.environment}"
      namespace = var.argocd_namespace
    }
    spec = {
      description = "Argo CD project for the ${each.key} business unit (${var.environment})."
      sourceRepos = [each.value.argocd_repository_url]
      destinations = [{
        server    = "https://kubernetes.default.svc"
        namespace = each.value.namespace
      }]
      namespaceResourceWhitelist = [{
        group = "*"
        kind  = "*"
      }]
    }
  }

  depends_on = [
    kubernetes_namespace.bu_eshop,
    kubernetes_namespace.bu_supply,
    kubernetes_secret_v1.business_unit_repository,
  ]
}

resource "kubernetes_manifest" "business_unit_application" {
  for_each = var.business_units

  manifest = {
    apiVersion = "argoproj.io/v1alpha1"
    kind       = "Application"
    metadata = {
      name      = "app-${each.key}-${var.environment}"
      namespace = var.argocd_namespace
    }
    spec = {
      project = "app-${each.key}-${var.environment}"
      source = {
        repoURL        = each.value.argocd_repository_url
        path           = "env/${var.environment}"
        targetRevision = "HEAD"
      }
      destination = {
        server    = "https://kubernetes.default.svc"
        namespace = each.value.namespace
      }
    }
  }

  depends_on = [
    kubernetes_manifest.business_unit_project,
    kubernetes_secret_v1.business_unit_repository,
  ]
}
