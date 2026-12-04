###############################################################################
# Root Outputs
# Exposes provisioned infrastructure IDs, endpoints, and credentials from sub-modules
###############################################################################

###############################################################################
# Resource Groups
###############################################################################

output "resource_group_bu_shared_name" {
  description = "Name of the resource group hosting shared resources."
  value       = module.shared_platform.resource_group_name
}

output "resource_group_bu_shared_id" {
  description = "Resource ID of the shared resource group."
  value       = module.shared_platform.resource_group_id
}

output "resource_group_bu_eshop_name" {
  description = "Name of the resource group hosting eShop resources."
  value       = module.eshop.resource_group_name
}

output "resource_group_bu_eshop_id" {
  description = "Resource ID of the eShop resource group."
  value       = module.eshop.resource_group_id
}

###############################################################################
# Virtual Network & Subnets
###############################################################################

output "vnet_name" {
  description = "Name of the primary Virtual Network."
  value       = module.network.vnet_name
}

output "vnet_id" {
  description = "Resource ID of the primary Virtual Network."
  value       = module.network.vnet_id
}

output "subnet_bu_shared_id" {
  description = "Subnet ID of subnet_bu_shared (where AKS nodes are placed)."
  value       = module.network.subnet_bu_shared_id
}

output "subnet_bu_eshop_id" {
  description = "Subnet ID of subnet_bu_eshop (where eShop resources reside)."
  value       = module.network.subnet_bu_eshop_id
}

output "subnet_bu_eshop_pe_id" {
  description = "Subnet ID dedicated to Private Endpoints."
  value       = module.network.subnet_bu_eshop_pe_id
}

###############################################################################
# AKS Cluster
###############################################################################

output "aks_cluster_name" {
  description = "Name of the AKS managed cluster."
  value       = module.shared_platform.aks_cluster_name
}

output "aks_cluster_id" {
  description = "Resource ID of the AKS managed cluster."
  value       = module.shared_platform.aks_cluster_id
}

output "aks_kubelet_identity_object_id" {
  description = "Object ID of the AKS kubelet managed identity granted AcrPull role."
  value       = module.shared_platform.aks_kubelet_identity_object_id
}

###############################################################################
# Azure Container Registry (ACR)
###############################################################################

output "acr_name" {
  description = "Name of the Azure Container Registry."
  value       = module.shared_platform.acr_name
}

output "acr_id" {
  description = "Resource ID of the Azure Container Registry."
  value       = module.shared_platform.acr_id
}

output "acr_login_server" {
  description = "Login server endpoint for the Azure Container Registry (e.g., cr***.azurecr.io)."
  value       = module.shared_platform.acr_login_server
}

###############################################################################
# Azure Key Vault
###############################################################################

output "key_vault_name" {
  description = "Name of the Azure Key Vault in rg_bu_eshop."
  value       = module.eshop.key_vault_name
}

output "key_vault_id" {
  description = "Resource ID of the Azure Key Vault."
  value       = module.eshop.key_vault_id
}

output "key_vault_uri" {
  description = "Vault URI for Key Vault access."
  value       = module.eshop.key_vault_uri
}

###############################################################################
# Azure SQL Server & Database
###############################################################################

output "sql_server_name" {
  description = "Name of the Azure SQL Server in rg_bu_eshop."
  value       = module.eshop.sql_server_name
}

output "sql_server_fqdn" {
  description = "Fully Qualified Domain Name (FQDN) of the Azure SQL Server."
  value       = module.eshop.sql_server_fqdn
}

output "sql_database_name" {
  description = "Name of the eShop SQL Database."
  value       = module.eshop.sql_database_name
}

###############################################################################
# Private Endpoints
###############################################################################

output "pe_key_vault_id" {
  description = "Resource ID of the Key Vault Private Endpoint."
  value       = module.eshop.pe_key_vault_id
}

output "pe_sql_id" {
  description = "Resource ID of the Azure SQL Server Private Endpoint."
  value       = module.eshop.pe_sql_id
}

###############################################################################
# Argo CD & Kubernetes
###############################################################################

output "argocd_namespace" {
  description = "Kubernetes namespace where Argo CD is installed."
  value       = module.kubernetes_workloads.argocd_namespace
}

output "argocd_chart_version" {
  description = "Version of the installed Argo CD Helm chart."
  value       = module.kubernetes_workloads.argocd_chart_version
}

output "namespace_bu_shared" {
  description = "Name of the bu-shared Kubernetes namespace."
  value       = module.kubernetes_workloads.namespace_bu_shared
}

output "namespace_bu_eshop" {
  description = "Name of the bu-eshop Kubernetes namespace."
  value       = module.kubernetes_workloads.namespace_bu_eshop
}
