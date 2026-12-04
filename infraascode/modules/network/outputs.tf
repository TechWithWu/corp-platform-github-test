output "vnet_id" {
  description = "Resource ID of the provisioned Virtual Network."
  value       = module.virtual_network.resource_id
}

output "vnet_name" {
  description = "Name of the provisioned Virtual Network."
  value       = var.vnet_name
}

output "subnet_bu_shared_id" {
  description = "Subnet ID of subnet_bu_shared where AKS nodes are placed."
  value       = module.virtual_network.subnets["subnet_bu_shared"].resource_id
}

output "subnet_bu_eshop_id" {
  description = "Subnet ID of subnet_bu_eshop."
  value       = module.virtual_network.subnets["subnet_bu_eshop"].resource_id
}

output "subnet_bu_eshop_pe_id" {
  description = "Subnet ID dedicated to Private Endpoints."
  value       = module.virtual_network.subnets["subnet_bu_eshop_pe"].resource_id
}

output "nsg_bu_eshop_id" {
  description = "ID of the Network Security Group isolating subnet_bu_eshop."
  value       = azurerm_network_security_group.nsg_bu_eshop.id
}
