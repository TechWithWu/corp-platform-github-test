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
  description = "Azure region for the supply business unit resource group."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the separate supply business unit resource group."
  type        = string
}

variable "key_vault_name" {
  description = "Globally unique name for the supply Key Vault."
  type        = string
}

variable "sql_server_name" {
  description = "Globally unique name for the supply Azure SQL Server."
  type        = string
}

variable "sql_database_name" {
  description = "Name of the supply Azure SQL Database."
  type        = string
}

variable "sql_admin_username" {
  description = "Administrator username required by the Azure SQL Server resource."
  type        = string
}

variable "sql_database_sku" {
  description = "Performance SKU for the supply Azure SQL Database."
  type        = string
  default     = "Basic"
}

variable "sql_entra_admin_login" {
  description = "Display name of the Entra ID administrator for the supply SQL Server."
  type        = string
}

variable "sql_entra_admin_object_id" {
  description = "Entra ID object ID of the supply SQL Server administrator."
  type        = string
  default     = ""
}

variable "aks_oidc_issuer_url" {
  description = "OIDC issuer URL of the AKS cluster."
  type        = string
}

variable "kubernetes_namespace" {
  description = "Kubernetes namespace hosting supply workloads."
  type        = string
}

variable "workload_identity_name" {
  description = "Name of the supply user-assigned workload identity."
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
