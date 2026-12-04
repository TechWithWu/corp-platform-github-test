# AKS platform outputs
output "resource_group_name" {
  description = "Name of rg_bu_shared."
  value       = azurerm_resource_group.rg_bu_shared.name
}

output "resource_group_id" {
  description = "Resource ID of rg_bu_shared."
  value       = azurerm_resource_group.rg_bu_shared.id
}

output "aks_cluster_name" {
  description = "Name of the provisioned AKS cluster."
  value       = var.aks_cluster_name
}

output "aks_cluster_id" {
  description = "Resource ID of the AKS cluster."
  value       = module.aks.resource_id
}

output "oidc_issuer_url" {
  description = "OIDC issuer URL used by federated workload identities."
  value       = module.aks.oidc_issuer_url
}

output "aks_kubelet_identity_object_id" {
  description = "Object ID of the AKS kubelet managed identity."
  value       = try(module.aks.kubelet_identity[0].object_id, module.aks.resource.kubelet_identity[0].object_id, "")
}

output "admin_cluster_endpoint" {
  description = "Kubernetes API server endpoint."
  value       = try(module.aks.admin_cluster_endpoint, module.aks.cluster_portal_fqdn, "")
}

output "admin_cluster_certificate" {
  description = "Base64 encoded admin certificate."
  value       = try(module.aks.admin_cluster_certificate, "")
  sensitive   = true
}

output "admin_cluster_key" {
  description = "Base64 encoded admin key."
  value       = try(module.aks.admin_cluster_key, "")
  sensitive   = true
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
