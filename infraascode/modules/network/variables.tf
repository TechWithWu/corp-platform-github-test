variable "location" {
  description = "Azure region for the network infrastructure."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group hosting the Virtual Network."
  type        = string
}

variable "vnet_name" {
  description = "Name of the Virtual Network."
  type        = string
}

variable "address_space" {
  description = "Address space CIDRs for the Virtual Network."
  type        = list(string)
}

variable "subnet_bu_shared_prefixes" {
  description = "CIDR prefixes for subnet_bu_shared (AKS nodes & shared platform)."
  type        = list(string)
}

variable "subnet_bu_eshop_prefixes" {
  description = "CIDR prefixes for subnet_bu_eshop (eShop workloads)."
  type        = list(string)
}

variable "subnet_bu_eshop_pe_prefixes" {
  description = "CIDR prefixes for subnet_bu_eshop_pe (Private Endpoints)."
  type        = list(string)
}

variable "nsg_name" {
  description = "Name of the Network Security Group for subnet_bu_eshop."
  type        = string
}

variable "tags" {
  description = "Resource tags."
  type        = map(string)
  default     = {}
}
