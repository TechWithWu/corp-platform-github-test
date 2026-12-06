###############################################################################
# Kubernetes Workloads Sub-Module
# Provisions Namespaces, Argo CD via Helm, and Cilium Baseline Network Policies
###############################################################################

# 1. Application Namespaces
resource "kubernetes_namespace" "bu_supply" {
  metadata {
    name = var.aks_namespace_supply
    labels = {
      "app.kubernetes.io/part-of"   = "corp-bu-supply"
      "kubernetes.io/metadata.name" = var.aks_namespace_supply
      "environment"                 = var.environment
    }
  }
}

resource "kubernetes_namespace" "bu_eshop" {
  metadata {
    name = var.aks_namespace_eshop
    labels = {
      "app.kubernetes.io/part-of"   = "corp-bu-eshop"
      "kubernetes.io/metadata.name" = var.aks_namespace_eshop
      "environment"                 = var.environment
    }
  }
}

# 2. Argo CD Helm Installation
resource "helm_release" "argocd" {
  name             = "argocd"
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
    })
  ]
}
