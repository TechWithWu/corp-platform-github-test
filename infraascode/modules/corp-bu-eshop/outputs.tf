# corp-bu-eshop outputs
output "resource_group_name" {
  description = "Name of rg_bu_eshop."
  value       = azurerm_resource_group.rg_bu_eshop.name
}

output "resource_group_id" {
  description = "Resource ID of rg_bu_eshop."
  value       = azurerm_resource_group.rg_bu_eshop.id
}

output "key_vault_name" {
  description = "Name of the Azure Key Vault."
  value       = var.key_vault_name
}

output "key_vault_id" {
  description = "Resource ID of the Azure Key Vault."
  value       = module.key_vault.resource_id
}

output "key_vault_uri" {
  description = "Vault URI for the Azure Key Vault."
  value       = try(module.key_vault.vault_uri, "https://${var.key_vault_name}.vault.azure.net/")
}

output "sql_server_name" {
  description = "Name of the Azure SQL Server."
  value       = azurerm_mssql_server.sql_server.name
}

output "sql_server_fqdn" {
  description = "Fully Qualified Domain Name of the Azure SQL Server."
  value       = azurerm_mssql_server.sql_server.fully_qualified_domain_name
}

output "sql_database_name" {
  description = "Name of the eShop SQL Database."
  value       = azurerm_mssql_database.sql_db.name
}

output "workload_identity_client_id" {
  description = "Client ID of the eShop user-assigned workload identity."
  value       = azurerm_user_assigned_identity.workload.client_id
}

output "workload_identity_principal_id" {
  description = "Principal ID of the eShop user-assigned workload identity."
  value       = azurerm_user_assigned_identity.workload.principal_id
}

output "workload_identity_name" {
  description = "Name of the eShop user-assigned workload identity."
  value       = azurerm_user_assigned_identity.workload.name
}

output "workload_identity_service_account_name" {
  description = "Kubernetes service account federated with the eShop workload identity."
  value       = kubernetes_service_account_v1.workload.metadata[0].name
}
