###############################################################################
# Outputs
# Exposes provisioned infrastructure IDs, endpoints, and credentials
###############################################################################

###############################################################################
# Resource Groups
###############################################################################

output "resource_group_bu_shared_name" {
  description = "Name of the resource group hosting shared resources."
  value       = azurerm_resource_group.rg_bu_shared.name
}

output "resource_group_bu_shared_id" {
  description = "Resource ID of the shared resource group."
  value       = azurerm_resource_group.rg_bu_shared.id
}

output "resource_group_bu_eshop_name" {
  description = "Name of the resource group hosting eShop resources."
  value       = azurerm_resource_group.rg_bu_eshop.name
}

output "resource_group_bu_eshop_id" {
  description = "Resource ID of the eShop resource group."
  value       = azurerm_resource_group.rg_bu_eshop.id
}

###############################################################################
# Virtual Network & Subnets
###############################################################################

output "vnet_name" {
  description = "Name of the primary Virtual Network."
  value       = local.vnet_name
}

output "vnet_id" {
  description = "Resource ID of the primary Virtual Network."
  value       = module.virtual_network.resource_id
}

output "subnet_bu_shared_id" {
  description = "Subnet ID of subnet_bu_shared (where AKS nodes are placed)."
  value       = module.virtual_network.subnets[local.subnet_shared_name].resource_id
}

output "subnet_bu_eshop_id" {
  description = "Subnet ID of subnet_bu_eshop (where eShop resources reside)."
  value       = module.virtual_network.subnets[local.subnet_eshop_name].resource_id
}

output "subnet_bu_eshop_pe_id" {
  description = "Subnet ID dedicated to Private Endpoints."
  value       = module.virtual_network.subnets[local.subnet_pe_name].resource_id
}

###############################################################################
# AKS Cluster
###############################################################################

output "aks_cluster_name" {
  description = "Name of the AKS managed cluster."
  value       = local.aks_cluster_name
}

output "aks_cluster_id" {
  description = "Resource ID of the AKS managed cluster."
  value       = module.aks.resource_id
}

output "aks_kubelet_identity_object_id" {
  description = "Object ID of the AKS kubelet managed identity granted AcrPull role."
  value       = try(module.aks.kubelet_identity[0].object_id, module.aks.resource.kubelet_identity[0].object_id, "")
}

###############################################################################
# Azure Container Registry (ACR)
###############################################################################

output "acr_name" {
  description = "Name of the Azure Container Registry."
  value       = local.acr_name
}

output "acr_id" {
  description = "Resource ID of the Azure Container Registry."
  value       = module.container_registry.resource_id
}

output "acr_login_server" {
  description = "Login server endpoint for the Azure Container Registry (e.g., cr***.azurecr.io)."
  value       = try(module.container_registry.login_server, "${local.acr_name}.azurecr.io")
}

###############################################################################
# Azure Key Vault
###############################################################################

output "key_vault_name" {
  description = "Name of the Azure Key Vault in rg_bu_eshop."
  value       = local.key_vault_name
}

output "key_vault_id" {
  description = "Resource ID of the Azure Key Vault."
  value       = module.key_vault.resource_id
}

output "key_vault_uri" {
  description = "Vault URI for Key Vault access."
  value       = try(module.key_vault.vault_uri, "https://${local.key_vault_name}.vault.azure.net/")
}

###############################################################################
# Azure SQL Server & Database
###############################################################################

output "sql_server_name" {
  description = "Name of the Azure SQL Server in rg_bu_eshop."
  value       = azurerm_mssql_server.sql_server.name
}

output "sql_server_fqdn" {
  description = "Fully Qualified Domain Name (FQDN) of the Azure SQL Server."
  value       = azurerm_mssql_server.sql_server.fully_qualified_domain_name
}

output "sql_database_name" {
  description = "Name of the eShop SQL Database."
  value       = azurerm_mssql_database.sql_db.name
}

###############################################################################
# Argo CD & Kubernetes
###############################################################################

output "argocd_namespace" {
  description = "Kubernetes namespace where Argo CD is installed."
  value       = var.argocd_namespace
}

output "argocd_chart_version" {
  description = "Version of the installed Argo CD Helm chart."
  value       = var.argocd_helm_chart_version
}
