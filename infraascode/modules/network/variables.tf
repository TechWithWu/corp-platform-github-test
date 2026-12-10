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

variable "subnet_name" {
  description = "Environment-specific name of the AKS node subnet."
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

variable "tags" {
  description = "Resource tags."
  type        = map(string)
  default     = {}
}
