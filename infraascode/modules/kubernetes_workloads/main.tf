###############################################################################
# Kubernetes Workloads Sub-Module
# Provisions Namespaces, Argo CD via Helm, and Cilium Baseline Network Policies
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

resource "kubernetes_namespace" "argocd" {
  metadata {
    name = var.argocd_namespace
    labels = {
      "app.kubernetes.io/part-of" = "argocd"
      environment                 = var.environment
    }
  }
}

# 2. Install Argo CD and wait for its workloads and CRDs to become ready.
resource "helm_release" "argocd" {
  name             = "argocd-${var.environment}"
  repository       = "https://argoproj.github.io/argo-helm"
  chart            = "argo-cd"
  version          = var.argocd_helm_chart_version
  namespace        = var.argocd_namespace
  create_namespace = false
  wait             = true
  timeout          = 900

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

  depends_on = [
    kubernetes_namespace.argocd,
    kubernetes_namespace.platform,
    kubernetes_namespace.bu_eshop,
    kubernetes_namespace.bu_supply,
  ]
}

# 3. Manage the platform project and repository through the Argo CD provider.
resource "argocd_project" "platform" {
  metadata {
    name      = "platform-${var.environment}"
    namespace = var.argocd_namespace
  }

  spec {
    description  = "Shared platform configuration for ${var.environment}."
    source_repos = [var.platform_argocd_repository_url]

    destination {
      server    = "https://kubernetes.default.svc"
      namespace = local.platform_namespace
    }

    namespace_resource_whitelist {
      group = "*"
      kind  = "*"
    }

    cluster_resource_whitelist {
      group = "cilium.io"
      kind  = "CiliumClusterwideNetworkPolicy"
    }
  }

  depends_on = [
    helm_release.argocd,
    kubernetes_namespace.platform,
  ]
}

resource "argocd_repository" "platform" {
  repo                      = var.platform_argocd_repository_url
  type                      = "git"
  project                   = argocd_project.platform.metadata[0].name
  githubapp_id              = var.argocd_github_app_id
  githubapp_installation_id = var.argocd_github_app_installation_id
  githubapp_private_key     = var.argocd_github_app_private_key

  depends_on = [helm_release.argocd]
}

# 4. Manage business-unit projects, private repositories, and Applications.
resource "argocd_project" "business_unit" {
  for_each = var.business_units

  metadata {
    name      = "app-${each.key}-${var.environment}"
    namespace = var.argocd_namespace
  }

  spec {
    description  = "Argo CD project for the ${each.key} business unit (${var.environment})."
    source_repos = [each.value.argocd_repository_url]

    destination {
      server    = "https://kubernetes.default.svc"
      namespace = each.value.namespace
    }

    namespace_resource_whitelist {
      group = "*"
      kind  = "*"
    }
  }

  depends_on = [helm_release.argocd]
}

resource "argocd_repository" "business_unit" {
  for_each = var.business_units

  repo                      = each.value.argocd_repository_url
  type                      = "git"
  project                   = argocd_project.business_unit[each.key].metadata[0].name
  githubapp_id              = var.argocd_github_app_id
  githubapp_installation_id = var.argocd_github_app_installation_id
  githubapp_private_key     = var.argocd_github_app_private_key

  depends_on = [helm_release.argocd]
}

resource "argocd_application" "business_unit" {
  for_each = var.business_units

  metadata {
    name      = "app-${each.key}-${var.environment}"
    namespace = var.argocd_namespace
  }

  cascade = false
  wait    = false

  spec {
    project = argocd_project.business_unit[each.key].metadata[0].name

    source {
      repo_url        = argocd_repository.business_unit[each.key].repo
      path            = "env/${var.environment}"
      target_revision = "HEAD"
    }

    destination {
      server    = "https://kubernetes.default.svc"
      namespace = each.value.namespace
    }
  }

  depends_on = [
    argocd_project.business_unit,
    argocd_repository.business_unit,
  ]
}
