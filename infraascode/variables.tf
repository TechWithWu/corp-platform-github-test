###############################################################################
# Input Variables
# Pinned and typed definitions for Azure and Kubernetes infrastructure
###############################################################################

variable "environment" {
  description = "Target deployment tier (e.g. dev, test, staging, prod)."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "development", "test", "qa", "lte", "stage", "staging", "prod", "production"], lower(var.environment))
    error_message = "The environment variable must be one of: dev, test, qa, lte, stage, staging, prod."
  }
}

variable "location" {
  description = "Primary Azure region for all deployed resources."
  type        = string
  default     = "centralus"
}

variable "organization" {
  description = "Short organization prefix for resource naming and globally unique identifiers."
  type        = string
  default     = "corp"
}

variable "resource_group_bu_shared_name" {
  description = "Name of the resource group hosting shared business unit resources (AKS, ACR, VNet)."
  type        = string
  default     = "rg_bu_shared"
}

variable "resource_group_bu_eshop_name" {
  description = "Name of the resource group hosting eShop business unit resources (Key Vault, SQL Database)."
  type        = string
  default     = "rg_bu_eshop"
}

variable "resource_group_bu_supply_name" {
  description = "Name of the separate resource group for supply business unit resources."
  type        = string
  default     = "rg_bu_supply"
}

###############################################################################
# Networking Variables
###############################################################################

variable "vnet_address_space" {
  description = "Address space for the primary Virtual Network in rg_bu_shared."
  type        = list(string)
  default     = ["10.100.0.0/16"]
}

variable "subnet_bu_shared_prefixes" {
  description = "Address prefix for subnet_bu_shared (hosts AKS cluster nodes and shared workloads)."
  type        = list(string)
  default     = ["10.100.0.0/22"]
}

variable "aks_cluster_name" {
  description = "AKS cluster name for this environment, for example corp-bu-shared-nonprod."
  type        = string

  validation {
    condition     = length(var.aks_cluster_name) <= 63 && can(regex("^[a-z0-9]([-a-z0-9]*[a-z0-9])?$", var.aks_cluster_name))
    error_message = "The AKS cluster name must be a lowercase DNS-compatible name no longer than 63 characters."
  }
}

variable "aks_namespace_supply" {
  description = "Environment-specific Kubernetes namespace for the supply workloads."
  type        = string

  validation {
    condition     = length(var.aks_namespace_supply) <= 63 && can(regex("^[a-z0-9]([-a-z0-9]*[a-z0-9])?$", var.aks_namespace_supply))
    error_message = "The supply namespace must be a valid lowercase Kubernetes namespace name."
  }
}

variable "aks_namespace_eshop" {
  description = "Environment-specific Kubernetes namespace for the eShop workloads."
  type        = string

  validation {
    condition     = var.aks_namespace_supply != var.aks_namespace_eshop && length(var.aks_namespace_eshop) <= 63 && can(regex("^[a-z0-9]([-a-z0-9]*[a-z0-9])?$", var.aks_namespace_eshop))
    error_message = "The eShop namespace must be a valid lowercase Kubernetes namespace name distinct from the supply namespace."
  }
}

###############################################################################
# Observability Variables (Existing Resources Only - No Creation)
###############################################################################

variable "existing_log_analytics_workspace_id" {
  description = "Resource ID of the existing Azure Log Analytics Workspace used for cluster diagnostics and audit logging. Required; no new workspace is created."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.OperationalInsights/workspaces/[^/]+$", var.existing_log_analytics_workspace_id)) || var.existing_log_analytics_workspace_id == ""
    error_message = "The existing_log_analytics_workspace_id must be a valid Azure resource ID or left empty for initial plan testing."
  }
}

variable "azure_monitor_workspace_id" {
  description = "Resource ID of an existing Azure Monitor Workspace for AKS managed Prometheus metrics. Leave null to disable managed Prometheus."
  type        = string
  default     = null

  validation {
    condition     = var.azure_monitor_workspace_id == null || can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.Monitor/accounts/[^/]+$", var.azure_monitor_workspace_id))
    error_message = "The azure_monitor_workspace_id must be a valid Azure Monitor Workspace resource ID or null."
  }
}

###############################################################################
# AKS Cluster Variables
###############################################################################

variable "aks_kubernetes_version" {
  description = "Kubernetes version to deploy for the managed AKS cluster."
  type        = string
  default     = "1.36"
}

variable "aks_system_node_count" {
  description = "Desired number of nodes in the AKS system agent pool."
  type        = number
  default     = 2
}

variable "aks_system_node_min_count" {
  description = "Minimum node count for autoscaling in the system agent pool."
  type        = number
  default     = 2
}

variable "aks_system_node_max_count" {
  description = "Maximum node count for autoscaling in the system agent pool."
  type        = number
  default     = 5
}

variable "aks_system_vm_size" {
  description = "Virtual machine SKU for the AKS system node pool."
  type        = string
  default     = "Standard_D2s_v6"
}

###############################################################################
# Container Registry Variables
###############################################################################

variable "acr_sku" {
  description = "SKU for the Azure Container Registry."
  type        = string
  default     = "Basic"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.acr_sku)
    error_message = "ACR SKU must be one of: Basic, Standard, Premium."
  }
}

###############################################################################
# Azure SQL & Key Vault Variables
###############################################################################

variable "sql_admin_username" {
  description = "Administrator login username for Azure SQL Server."
  type        = string
  default     = "sqladmin"
}

variable "sql_database_sku" {
  description = "Performance SKU for the eShop Azure SQL Database."
  type        = string
  default     = "Basic"
}

variable "sql_entra_admin_login" {
  description = "Display name / group name for the Entra ID administrator of Azure SQL Server."
  type        = string
  default     = "AzureSQLAdmins"
}

variable "sql_entra_admin_object_id" {
  description = "Entra ID Object ID for the designated Azure SQL administrator group/service principal (passwordless authentication)."
  type        = string
  default     = ""
}

variable "eshop_key_vault_secret_names" {
  description = "Names of existing eShop Key Vault secrets to mount through the Secrets Store CSI Driver."
  type        = list(string)
  default     = []
}

variable "supply_key_vault_secret_names" {
  description = "Names of existing supply Key Vault secrets to mount through the Secrets Store CSI Driver."
  type        = list(string)
  default     = []
}

###############################################################################
# Argo CD Variables
###############################################################################

variable "argocd_helm_chart_version" {
  description = "Version of the official Argo CD Helm chart to install."
  type        = string
  default     = "10.20.4"
}

variable "argocd_namespace" {
  description = "Kubernetes namespace to install Argo CD into."
  type        = string
  default     = "argocd"
}

variable "argocd_server_service_type" {
  description = "Kubernetes service type for the Argo CD server (e.g. ClusterIP or LoadBalancer)."
  type        = string
  default     = "ClusterIP"
}
