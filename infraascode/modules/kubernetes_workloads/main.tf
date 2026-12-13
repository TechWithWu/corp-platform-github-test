###############################################################################
# Kubernetes Workloads Sub-Module
# Provisions the configured Kubernetes namespaces
###############################################################################

resource "kubernetes_namespace" "workload" {
  for_each = toset(var.kubernetes_namespaces)

  metadata {
    name = each.value
    labels = {
      "kubernetes.io/metadata.name" = each.value
      "environment"                 = var.environment
    }
  }
}
