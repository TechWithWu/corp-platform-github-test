output "argocd_namespace" {
  description = "Namespace where Argo CD is installed."
  value       = var.argocd_namespace
}

output "argocd_chart_version" {
  description = "Version of the installed Argo CD Helm chart."
  value       = var.argocd_helm_chart_version
}

output "namespace_bu_shared" {
  description = "Name of the bu-shared Kubernetes namespace."
  value       = kubernetes_namespace.bu_shared.metadata[0].name
}

output "namespace_bu_eshop" {
  description = "Name of the bu-eshop Kubernetes namespace."
  value       = kubernetes_namespace.bu_eshop.metadata[0].name
}
