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

output "dba_group_object_id" {
  description = "Object ID of the Microsoft Entra group configured as the eShop SQL administrator."
  value       = azuread_group.dba.object_id
}

output "dba_group_name" {
  description = "Display name of the Microsoft Entra group configured as the eShop SQL administrator."
  value       = local.dba_group_name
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

output "sql_connection_string_secret_name" {
  description = "Key Vault secret name containing the Entra-authenticated SQL connection string."
  value       = azurerm_key_vault_secret.sql_connection_string.name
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
