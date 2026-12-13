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
