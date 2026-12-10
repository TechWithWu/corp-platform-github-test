###############################################################################
# Kubernetes Workloads Sub-Module
# Provisions Namespaces, Argo CD via Helm, and Cilium Baseline Network Policies
###############################################################################

locals {
  argocd_app_objects = flatten([
    for business_unit, config in var.business_units : [
      {
        apiVersion = "argoproj.io/v1alpha1"
        kind       = "AppProject"
        metadata = {
          name      = "app-${business_unit}-${var.environment}"
          namespace = var.argocd_namespace
        }
        spec = {
          description = "Argo CD project for the ${business_unit} business unit (${var.environment})."
          sourceRepos = [config.argocd_repository_url]
          destinations = [{
            namespace = config.namespace
            server    = "https://kubernetes.default.svc"
          }]
          clusterResourceWhitelist   = []
          namespaceResourceWhitelist = [{ group = "*", kind = "*" }]
        }
      },
      {
        apiVersion = "argoproj.io/v1alpha1"
        kind       = "Application"
        metadata = {
          name      = "app-${business_unit}-${var.environment}"
          namespace = var.argocd_namespace
        }
        spec = {
          project = "app-${business_unit}-${var.environment}"
          source = {
            repoURL        = config.argocd_repository_url
            targetRevision = "HEAD"
            path           = "env/${var.environment}"
          }
          destination = {
            server    = "https://kubernetes.default.svc"
            namespace = config.namespace
          }
        }
      }
    ]
  ])
}

# 1. Application Namespaces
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

# 2. Argo CD Helm Installation
resource "helm_release" "argocd" {
  name             = "argocd-${var.environment}"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_helm_chart_version
  namespace        = var.argocd_namespace
  create_namespace = true
  wait             = false # Avoids blocking terraform orchestration during cluster bootstrap

  values = [
    yamlencode({
      global = {
        logging = {
          level = "info"
        }
      }
      server = {
        service = {
          type = var.argocd_server_service_type
        }
        extraArgs = [
          "--insecure"
        ]
      }

      controller = {
        metrics = {
          enabled = true
        }
      }
      repoServer = {
        metrics = {
          enabled = true
        }
      }
      dex = {
        enabled = false
      }
      redis-ha = {
        enabled = false
      }
      extraObjects = local.argocd_app_objects
    })
  ]
}

resource "kubernetes_secret_v1" "argocd_repository" {
  for_each = var.business_units

  metadata {
    name      = "repo-${each.key}-${var.environment}"
    namespace = var.argocd_namespace
    labels = {
      "argocd.argoproj.io/secret-type" = "repository"
    }
  }

  type = "Opaque"
  data = {
    type                    = "git"
    url                     = each.value.argocd_repository_url
    githubAppID             = var.argocd_github_app_id
    githubAppInstallationID = var.argocd_github_app_installation_id
    githubAppPrivateKey     = var.argocd_github_app_private_key
  }

  depends_on = [helm_release.argocd]
}
