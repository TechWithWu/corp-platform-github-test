terraform {
  required_providers {
    azurerm = {
      source = "hashicorp/azurerm"
    }
    kubernetes = {
      source = "hashicorp/kubernetes"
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

variable "environment" {
  description = "Deployment environment used to name the supply workload identity."
  type        = string
}

variable "aks_oidc_issuer_url" {
  description = "OIDC issuer URL of the AKS cluster."
  type        = string
}

variable "kubernetes_namespace" {
  description = "Kubernetes namespace hosting supply workloads."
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
