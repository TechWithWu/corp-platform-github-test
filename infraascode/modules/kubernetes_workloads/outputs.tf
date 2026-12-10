output "argocd_namespace" {
  description = "Namespace where Argo CD is installed."
  value       = var.argocd_namespace
}

output "argocd_chart_version" {
  description = "Version of the installed Argo CD Helm chart."
  value       = var.argocd_helm_chart_version
}

output "namespace_bu_supply" {
  description = "Configured name of the supply Kubernetes namespace."
  value       = kubernetes_namespace.bu_supply.metadata[0].name
}

output "namespace_bu_eshop" {
  description = "Configured name of the eShop Kubernetes namespace."
  value       = kubernetes_namespace.bu_eshop.metadata[0].name
}

output "namespace_platform" {
  description = "Configured name of the shared platform Kubernetes namespace."
  value       = kubernetes_namespace.platform.metadata[0].name
}
