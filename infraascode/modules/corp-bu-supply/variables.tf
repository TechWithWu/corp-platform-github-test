variable "location" {
  description = "Azure region for the supply business unit resource group."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the separate supply business unit resource group."
  type        = string
}

variable "tags" {
  description = "Resource tags."
  type        = map(string)
  default     = {}
}
