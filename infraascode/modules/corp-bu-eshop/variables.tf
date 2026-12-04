terraform {
  required_providers {
    azurerm = {
      source = "hashicorp/azurerm"
    }
    kubernetes = {
      source = "hashicorp/kubernetes"
    }
    random = {
      source = "hashicorp/random"
    }
  }
}

variable "location" {
  description = "Azure region for eShop business unit resources."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group hosting corp-bu-eshop resources."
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
  default     = "Basic"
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

variable "aks_oidc_issuer_url" {
  description = "OIDC issuer URL of the AKS cluster."
  type        = string
}

variable "kubernetes_namespace" {
  description = "Kubernetes namespace hosting eShop workloads."
  type        = string
}

variable "workload_identity_name" {
  description = "Name of the eShop user-assigned workload identity."
  type        = string
}

variable "key_vault_secret_names" {
  description = "Existing Key Vault secret names to expose through the CSI provider."
  type        = list(string)
  default     = []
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
