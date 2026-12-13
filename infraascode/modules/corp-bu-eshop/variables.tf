terraform {
  required_providers {
    azurerm = {
      source = "hashicorp/azurerm"
    }
    azuread = {
      source = "hashicorp/azuread"
    }
    kubernetes = {
      source = "hashicorp/kubernetes"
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

variable "sql_database_sku" {
  description = "Performance SKU for the Azure SQL Database."
  type        = string
  default     = "Basic"
}

variable "environment" {
  description = "Deployment environment used to name the eShop workload identity."
  type        = string
}

variable "environment_suffix" {
  description = "Shared environment suffix used in generated group names."
  type        = string
}

variable "aks_oidc_issuer_url" {
  description = "OIDC issuer URL of the AKS cluster."
  type        = string
}

variable "kubernetes_namespace" {
  description = "Kubernetes namespace hosting eShop workloads."
  type        = string
}

variable "current_context_user_object_id" {
  description = "Object ID of the current Azure CLI user."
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
