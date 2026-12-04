###############################################################################
# Kubernetes Workloads Sub-Module
# Provisions Namespaces, Argo CD via Helm, and Cilium Baseline Network Policies
###############################################################################

# 1. Application Namespaces
resource "kubernetes_namespace" "bu_shared" {
  metadata {
    name = "bu-shared"
    labels = {
      "app.kubernetes.io/part-of"   = "bu-shared"
      "kubernetes.io/metadata.name" = "bu-shared"
      "environment"                 = var.environment
    }
  }
}

resource "kubernetes_namespace" "bu_eshop" {
  metadata {
    name = "bu-eshop"
    labels = {
      "app.kubernetes.io/part-of"   = "bu-eshop"
      "kubernetes.io/metadata.name" = "bu-eshop"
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
resource "kubernetes_manifest" "eshop_allow_same_namespace_ingress" {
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
            "k8s:io.kubernetes.pod.namespace" = "bu-eshop"
          }
        }]
      }]
    }
  }
}

resource "kubernetes_manifest" "eshop_allow_dns_egress" {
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

resource "kubernetes_manifest" "eshop_allow_observability" {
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

resource "kubernetes_manifest" "allow_shared_to_eshop" {
  manifest = {
    apiVersion = "cilium.io/v2"
    kind       = "CiliumNetworkPolicy"
    metadata = {
      name      = "allow-traffic-from-bu-shared"
      namespace = kubernetes_namespace.bu_eshop.metadata[0].name
    }
    spec = {
      endpointSelector = {
        matchLabels = {
          "k8s:app.kubernetes.io/tier" = "backend"
        }
      }
      ingress = [{
        fromEndpoints = [{
          matchLabels = {
            "k8s:io.kubernetes.pod.namespace" = "bu-shared"
          }
        }]
        toPorts = [{
          ports = [
            { port = "8080", protocol = "TCP" },
            { port = "443", protocol = "TCP" },
          ]
        }]
      }]
    }
  }
}

resource "kubernetes_manifest" "bu_shared_allow_same_namespace_ingress" {
  manifest = {
    apiVersion = "cilium.io/v2"
    kind       = "CiliumNetworkPolicy"
    metadata = {
      name      = "allow-same-namespace-ingress"
      namespace = kubernetes_namespace.bu_shared.metadata[0].name
    }
    spec = {
      endpointSelector = {}
      ingress = [{
        fromEndpoints = [{
          matchLabels = {
            "k8s:io.kubernetes.pod.namespace" = "bu-shared"
          }
        }]
      }]
    }
  }
}

resource "kubernetes_manifest" "bu_shared_allow_dns_egress" {
  manifest = {
    apiVersion = "cilium.io/v2"
    kind       = "CiliumNetworkPolicy"
    metadata = {
      name      = "allow-coredns-egress"
      namespace = kubernetes_namespace.bu_shared.metadata[0].name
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
