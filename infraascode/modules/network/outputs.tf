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
