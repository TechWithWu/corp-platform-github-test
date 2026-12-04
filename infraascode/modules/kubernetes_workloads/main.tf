###############################################################################
# Kubernetes Workloads Sub-Module
# Provisions Namespaces, Argo CD via Helm, and Cilium Baseline Network Policies
###############################################################################

# 1. Application Namespaces
resource "kubernetes_namespace" "bu_shared" {
  metadata {
    name = "bu-shared"
    labels = {
      "app.kubernetes.io/part-of"    = "bu-shared"
      "kubernetes.io/metadata.name" = "bu-shared"
      "environment"                  = var.environment
    }
  }
}

resource "kubernetes_namespace" "bu_eshop" {
  metadata {
    name = "bu-eshop"
    labels = {
      "app.kubernetes.io/part-of"    = "bu-eshop"
      "kubernetes.io/metadata.name" = "bu-eshop"
      "environment"                  = var.environment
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

# 3. Cilium & Baseline Namespace Network Policies
# Policy 1: Default Deny All Cross-Namespace Ingress for bu-eshop
resource "kubernetes_network_policy" "eshop_default_deny_cross_namespace" {
  metadata {
    name      = "default-deny-cross-namespace-ingress"
    namespace = kubernetes_namespace.bu_eshop.metadata[0].name
  }

  spec {
    pod_selector {}

    policy_types = ["Ingress"]

    # Allow intra-namespace pod-to-pod communication within bu-eshop
    ingress {
      from {
        pod_selector {}
      }
    }
  }
}

# Policy 2: Allow Essential CoreDNS Egress for bu-eshop (UDP/TCP 53 to kube-system)
resource "kubernetes_network_policy" "eshop_allow_dns_egress" {
  metadata {
    name      = "allow-coredns-egress"
    namespace = kubernetes_namespace.bu_eshop.metadata[0].name
  }

  spec {
    pod_selector {}

    policy_types = ["Egress"]

    egress {
      ports {
        port     = "53"
        protocol = "UDP"
      }
      ports {
        port     = "53"
        protocol = "TCP"
      }

      to {
        namespace_selector {
          match_labels = {
            "kubernetes.io/metadata.name" = "kube-system"
          }
        }
      }
    }
  }
}

# Policy 3: Allow Observability & Prometheus Scraping from kube-system
resource "kubernetes_network_policy" "eshop_allow_observability" {
  metadata {
    name      = "allow-observability-metrics"
    namespace = kubernetes_namespace.bu_eshop.metadata[0].name
  }

  spec {
    pod_selector {}

    policy_types = ["Ingress"]

    ingress {
      ports {
        port     = "9090"
        protocol = "TCP"
      }
      ports {
        port     = "8080"
        protocol = "TCP"
      }

      from {
        namespace_selector {
          match_labels = {
            "kubernetes.io/metadata.name" = "kube-system"
          }
        }
      }
    }
  }
}

# Policy 4: Explicit Cross-Namespace Traffic from bu-shared to bu-eshop
resource "kubernetes_network_policy" "allow_shared_to_eshop" {
  metadata {
    name      = "allow-traffic-from-bu-shared"
    namespace = kubernetes_namespace.bu_eshop.metadata[0].name
  }

  spec {
    pod_selector {
      match_labels = {
        "app.kubernetes.io/tier" = "backend"
      }
    }

    policy_types = ["Ingress"]

    ingress {
      ports {
        port     = "8080"
        protocol = "TCP"
      }
      ports {
        port     = "443"
        protocol = "TCP"
      }

      from {
        namespace_selector {
          match_labels = {
            "kubernetes.io/metadata.name" = "bu-shared"
          }
        }
      }
    }
  }
}

# Policy 5: Default Deny All Cross-Namespace Ingress for bu-shared
resource "kubernetes_network_policy" "bu_shared_default_deny_cross_namespace" {
  metadata {
    name      = "default-deny-cross-namespace-ingress"
    namespace = kubernetes_namespace.bu_shared.metadata[0].name
  }

  spec {
    pod_selector {}

    policy_types = ["Ingress"]

    # Allow intra-namespace communication within bu-shared
    ingress {
      from {
        pod_selector {}
      }
    }
  }
}

# Policy 6: Allow Essential CoreDNS Egress for bu-shared (UDP/TCP 53 to kube-system)
resource "kubernetes_network_policy" "bu_shared_allow_dns_egress" {
  metadata {
    name      = "allow-coredns-egress"
    namespace = kubernetes_namespace.bu_shared.metadata[0].name
  }

  spec {
    pod_selector {}

    policy_types = ["Egress"]

    egress {
      ports {
        port     = "53"
        protocol = "UDP"
      }
      ports {
        port     = "53"
        protocol = "TCP"
      }

      to {
        namespace_selector {
          match_labels = {
            "kubernetes.io/metadata.name" = "kube-system"
          }
        }
      }
    }
  }
}
