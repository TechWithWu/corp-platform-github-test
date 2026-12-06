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

# 3. Cilium Network Policies
# AKS-managed Cilium is installed by the cluster's Azure CNI data plane configuration.
resource "kubernetes_manifest" "bu_eshop_allow_same_namespace_ingress" {
  manifest = {
    apiVersion = "cilium.io/v2"
    kind       = "CiliumNetworkPolicy"
    metadata = {
      name      = "allow-same-namespace-ingress"
      namespace = kubernetes_namespace.bu_eshop.metadata[0].name
    }
    spec = {
      endpointSelector = {}
      ingress = [{
        fromEndpoints = [{
          matchLabels = {
            "k8s:io.kubernetes.pod.namespace" = var.aks_namespace_eshop
          }
        }]
      }]
    }
  }
}

resource "kubernetes_manifest" "bu_eshop_allow_dns_egress" {
  manifest = {
    apiVersion = "cilium.io/v2"
    kind       = "CiliumNetworkPolicy"
    metadata = {
      name      = "allow-coredns-egress"
      namespace = kubernetes_namespace.bu_eshop.metadata[0].name
    }
    spec = {
      endpointSelector = {}
      egress = [{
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
        }]
      }]
    }
  }
}

resource "kubernetes_manifest" "bu_eshop_allow_observability" {
  manifest = {
    apiVersion = "cilium.io/v2"
    kind       = "CiliumNetworkPolicy"
    metadata = {
      name      = "allow-observability-metrics"
      namespace = kubernetes_namespace.bu_eshop.metadata[0].name
    }
    spec = {
      endpointSelector = {}
      ingress = [{
        fromEndpoints = [{
          matchLabels = {
            "k8s:io.kubernetes.pod.namespace" = "kube-system"
          }
        }]
        toPorts = [{
          ports = [
            { port = "9090", protocol = "TCP" },
            { port = "8080", protocol = "TCP" },
          ]
        }]
      }]
    }
  }
}

resource "kubernetes_manifest" "bu_supply_allow_same_namespace_ingress" {
  manifest = {
    apiVersion = "cilium.io/v2"
    kind       = "CiliumNetworkPolicy"
    metadata = {
      name      = "allow-same-namespace-ingress"
      namespace = kubernetes_namespace.bu_supply.metadata[0].name
    }
    spec = {
      endpointSelector = {}
      ingress = [{
        fromEndpoints = [{
          matchLabels = {
            "k8s:io.kubernetes.pod.namespace" = var.aks_namespace_supply
          }
        }]
      }]
    }
  }
}

resource "kubernetes_manifest" "bu_supply_allow_dns_egress" {
  manifest = {
    apiVersion = "cilium.io/v2"
    kind       = "CiliumNetworkPolicy"
    metadata = {
      name      = "allow-coredns-egress"
      namespace = kubernetes_namespace.bu_supply.metadata[0].name
    }
    spec = {
      endpointSelector = {}
      egress = [{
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
        }]
      }]
    }
  }
}

resource "kubernetes_manifest" "bu_supply_allow_observability" {
  manifest = {
    apiVersion = "cilium.io/v2"
    kind       = "CiliumNetworkPolicy"
    metadata = {
      name      = "allow-observability-metrics"
      namespace = kubernetes_namespace.bu_supply.metadata[0].name
    }
    spec = {
      endpointSelector = {}
      ingress = [{
        fromEndpoints = [{
          matchLabels = {
            "k8s:io.kubernetes.pod.namespace" = "kube-system"
          }
        }]
        toPorts = [{
          ports = [
            { port = "9090", protocol = "TCP" },
            { port = "8080", protocol = "TCP" },
          ]
        }]
      }]
    }
  }
}