variable "location" {
  description = "Azure region for eShop business unit resources."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group hosting eShop resources."
  type        = string
}

variable "vnet_id" {
  description = "Resource ID of the primary Virtual Network."
  type        = string
}

variable "subnet_shared_id" {
  description = "Resource ID of subnet_bu_shared for network ACL whitelisting."
  type        = string
}

variable "subnet_pe_id" {
  description = "Resource ID of subnet_bu_eshop_pe dedicated to Private Endpoints."
  type        = string
}

variable "key_vault_name" {
  description = "Globally unique name for the Key Vault."
  type        = string
}

variable "sql_server_name" {
  description = "Globally unique name for the Azure SQL Server."
  type        = string
}

variable "sql_database_name" {
  description = "Name of the eShop SQL Database."
  type        = string
}

variable "sql_admin_username" {
  description = "Administrator username for Azure SQL Server."
  type        = string
  default     = "sqladmin"
}

variable "sql_database_sku" {
  description = "Performance SKU for the Azure SQL Database."
  type        = string
  default     = "S0"
}

variable "sql_entra_admin_login" {
  description = "Display name / group name for the Entra ID administrator."
  type        = string
  default     = "AzureSQLAdmins"
}

variable "sql_entra_admin_object_id" {
  description = "Entra ID Object ID for the designated Azure SQL administrator group/service principal."
  type        = string
  default     = ""
}

variable "aks_cluster_id" {
  description = "Resource ID of the AKS cluster (parent for Service Connectors)."
  type        = string
}

variable "aks_identity_principal_id" {
  description = "Principal ID of the AKS managed identity for RBAC assignments."
  type        = string
}

variable "existing_log_analytics_workspace_id" {
  description = "Resource ID of the existing Azure Log Analytics Workspace for diagnostics."
  type        = string
  default     = ""
}

variable "tags" {
  description = "Resource tags."
  type        = map(string)
  default     = {}
}
