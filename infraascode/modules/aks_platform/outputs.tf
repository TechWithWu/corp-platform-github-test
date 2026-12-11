# AKS platform outputs
output "resource_group_name" {
  description = "Name of rg_bu_shared."
  value       = var.resource_group_name
}

output "resource_group_id" {
  description = "Resource ID of rg_bu_shared."
  value       = var.resource_group_id
}

output "aks_cluster_name" {
  description = "Name of the provisioned AKS cluster."
  value       = var.aks_cluster_name
}

output "aks_cluster_id" {
  description = "Resource ID of the AKS cluster."
  value       = module.aks.resource_id
}

output "argocd_extension_version" {
  description = "Version of the installed Argo CD AKS cluster extension."
  value       = azurerm_kubernetes_cluster_extension.argocd.current_version
}

output "oidc_issuer_url" {
  description = "OIDC issuer URL used by federated workload identities."
  value       = module.aks.oidc_issuer_url
}

output "aks_kubelet_identity_object_id" {
  description = "Object ID of the AKS kubelet managed identity."
  value       = module.aks.kubelet_identity_id
}

output "cluster_endpoint" {
  description = "Kubernetes API server endpoint."
  value       = try(module.aks.host, "")
}

output "cluster_ca_certificate" {
  description = "Base64 encoded cluster CA certificate."
  value       = try(module.aks.cluster_ca_certificate, "")
  sensitive   = true
}

output "acr_name" {
  description = "Name of the Azure Container Registry."
  value       = var.acr_name
}

output "acr_id" {
  description = "Resource ID of the Azure Container Registry."
  value       = module.container_registry.resource_id
}

output "acr_login_server" {
  description = "Login server endpoint for the Azure Container Registry."
  value       = try(module.container_registry.login_server, "${var.acr_name}.azurecr.io")
}
