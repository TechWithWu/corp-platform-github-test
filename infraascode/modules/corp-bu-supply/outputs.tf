output "resource_group_name" {
  description = "Name of the supply resource group."
  value       = azurerm_resource_group.rg_bu_supply.name
}

output "resource_group_id" {
  description = "Resource ID of the supply resource group."
  value       = azurerm_resource_group.rg_bu_supply.id
}
