###############################################################################
# Root Outputs
# Exposes provisioned infrastructure IDs, endpoints, and credentials from sub-modules
###############################################################################

###############################################################################
# Resource Groups
###############################################################################

output "resource_group_bu_shared_name" {
  description = "Name of the resource group hosting shared resources."
  value       = module.aks_platform.resource_group_name
}

output "resource_group_bu_shared_id" {
  description = "Resource ID of the shared resource group."
  value       = module.aks_platform.resource_group_id
}

output "resource_group_bu_eshop_name" {
  description = "Name of the resource group hosting eShop resources."
  value       = module.corp_bu_eshop.resource_group_name
}

output "resource_group_bu_eshop_id" {
  description = "Resource ID of the eShop resource group."
  value       = module.corp_bu_eshop.resource_group_id
}

output "resource_group_bu_supply_name" {
  description = "Name of the separate supply resource group."
  value       = module.corp_bu_supply.resource_group_name
}

output "resource_group_bu_supply_id" {
  description = "Resource ID of the separate supply resource group."
  value       = module.corp_bu_supply.resource_group_id
}

output "workload_identity_eshop_client_id" {
  description = "Client ID of the eShop workload identity."
  value       = module.corp_bu_eshop.workload_identity_client_id
}

output "workload_identity_eshop_principal_id" {
  description = "Principal ID of the eShop workload identity, used when creating its SQL database user."
  value       = module.corp_bu_eshop.workload_identity_principal_id
}

output "workload_identity_eshop_name" {
  description = "Name of the eShop workload identity, used when creating its SQL database user."
  value       = module.corp_bu_eshop.workload_identity_name
}

output "workload_identity_supply_client_id" {
  description = "Client ID of the supply workload identity."
  value       = module.corp_bu_supply.workload_identity_client_id
}

output "workload_identity_supply_principal_id" {
  description = "Principal ID of the supply workload identity."
  value       = module.corp_bu_supply.workload_identity_principal_id
}

output "workload_identity_supply_name" {
  description = "Name of the supply workload identity."
  value       = module.corp_bu_supply.workload_identity_name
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

###############################################################################
# AKS Cluster
###############################################################################

output "aks_cluster_name" {
  description = "Name of the AKS managed cluster."
  value       = module.aks_platform.aks_cluster_name
}

output "aks_admin_group_id" {
  description = "Object ID of the generated AKS administrator group."
  value       = azuread_group.aks_admin.object_id
}

output "aks_admin_group_name" {
  description = "Display name of the generated AKS administrator group."
  value       = azuread_group.aks_admin.display_name
}

output "aks_namespace_access_groups" {
  description = "Generated namespace access groups keyed by namespace and team."
  value = {
    for key, group in azuread_group.namespace_access : key => {
      display_name = group.display_name
      object_id    = group.object_id
    }
  }
}

output "aks_cluster_id" {
  description = "Resource ID of the AKS managed cluster."
  value       = module.aks_platform.aks_cluster_id
}

output "aks_oidc_issuer_url" {
  description = "OIDC issuer URL for AKS workload identity federations."
  value       = module.aks_platform.oidc_issuer_url
}

output "aks_kubelet_identity_object_id" {
  description = "Object ID of the AKS kubelet managed identity granted AcrPull role."
  value       = module.aks_platform.aks_kubelet_identity_object_id
}

output "aks_key_vault_name" {
  description = "Name of the shared AKS Key Vault."
  value       = module.aks_platform.key_vault_name
}

output "aks_key_vault_id" {
  description = "Resource ID of the shared AKS Key Vault."
  value       = module.aks_platform.key_vault_id
}

output "aks_key_vault_uri" {
  description = "URI of the shared AKS Key Vault."
  value       = module.aks_platform.key_vault_uri
}

output "aks_key_vault_secrets_provider_object_id" {
  description = "Object ID of the AKS Key Vault Secrets Provider managed identity."
  value       = module.aks_platform.key_vault_secrets_provider_object_id
}

###############################################################################
# Azure Container Registry (ACR)
###############################################################################

output "acr_name" {
  description = "Name of the Azure Container Registry."
  value       = module.aks_platform.acr_name
}

output "acr_id" {
  description = "Resource ID of the Azure Container Registry."
  value       = module.aks_platform.acr_id
}

output "acr_login_server" {
  description = "Login server endpoint for the Azure Container Registry (e.g., cr***.azurecr.io)."
  value       = module.aks_platform.acr_login_server
}

###############################################################################
# Azure Key Vault
###############################################################################

output "key_vault_name" {
  description = "Name of the Azure Key Vault in rg_bu_eshop."
  value       = module.corp_bu_eshop.key_vault_name
}

output "key_vault_id" {
  description = "Resource ID of the Azure Key Vault."
  value       = module.corp_bu_eshop.key_vault_id
}

output "key_vault_uri" {
  description = "Vault URI for Key Vault access."
  value       = module.corp_bu_eshop.key_vault_uri
}

###############################################################################
# Azure SQL Server & Database
###############################################################################

output "sql_server_name" {
  description = "Name of the Azure SQL Server in rg_bu_eshop."
  value       = module.corp_bu_eshop.sql_server_name
}

output "sql_server_fqdn" {
  description = "Fully Qualified Domain Name (FQDN) of the Azure SQL Server."
  value       = module.corp_bu_eshop.sql_server_fqdn
}

output "sql_database_name" {
  description = "Name of the eShop SQL Database."
  value       = module.corp_bu_eshop.sql_database_name
}

output "sql_connection_string_secret_name" {
  description = "Key Vault secret name containing the Entra-authenticated SQL connection string."
  value       = module.corp_bu_eshop.sql_connection_string_secret_name
}

output "key_vault_supply_name" {
  description = "Name of the supply Key Vault."
  value       = module.corp_bu_supply.key_vault_name
}

output "key_vault_supply_uri" {
  description = "URI of the supply Key Vault."
  value       = module.corp_bu_supply.key_vault_uri
}

output "key_vault_supply_id" {
  description = "Resource ID of the supply Key Vault."
  value       = module.corp_bu_supply.key_vault_id
}

output "eshop_dba_group_id" {
  description = "Object ID of the generated eShop SQL administrator group."
  value       = module.corp_bu_eshop.dba_group_object_id
}

output "eshop_dba_group_name" {
  description = "Display name of the generated eShop SQL administrator group."
  value       = module.corp_bu_eshop.dba_group_name
}

###############################################################################
# Argo CD & Kubernetes
###############################################################################

output "argocd_namespace" {
  description = "Kubernetes namespace where Argo CD is installed."
  value       = local.argocd_namespace
}

output "argocd_extension_version" {
  description = "Version of the Argo CD AKS cluster extension."
  value       = module.aks_platform.argocd_extension_version
}

output "namespace_bu_supply" {
  description = "Configured name of the supply Kubernetes namespace."
  value       = module.kubernetes_workloads.kubernetes_namespaces[var.business_units["supply"].namespace]
}

output "namespace_bu_eshop" {
  description = "Configured name of the eShop Kubernetes namespace."
  value       = module.kubernetes_workloads.kubernetes_namespaces[var.business_units["eshop"].namespace]
}
