###############################################################################
# Input Variables
# Pinned and typed definitions for Azure and Kubernetes infrastructure
###############################################################################

variable "environment" {
  description = "Target deployment environment."
  type        = string
  default     = "dev"

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "The environment variable must be either dev or prod."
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

  validation {
    condition     = endswith(var.resource_group_bu_shared_name, "-${var.environment}")
    error_message = "The shared resource group name must end with the selected environment."
  }
}

variable "resource_group_bu_eshop_name" {
  description = "Name of the resource group hosting eShop business unit resources (Key Vault, SQL Database)."
  type        = string

  validation {
    condition     = endswith(var.resource_group_bu_eshop_name, "-${var.environment}")
    error_message = "The eShop resource group name must end with the selected environment."
  }
}

variable "resource_group_bu_supply_name" {
  description = "Name of the separate resource group for supply business unit resources."
  type        = string

  validation {
    condition     = endswith(var.resource_group_bu_supply_name, "-${var.environment}")
    error_message = "The supply resource group name must end with the selected environment."
  }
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
  description = "AKS cluster name using prod or nonprod as its environment suffix."
  type        = string

  validation {
    condition = (
      length(var.aks_cluster_name) <= 63 &&
      can(regex("^[a-z0-9]([-a-z0-9]*[a-z0-9])?$", var.aks_cluster_name)) &&
      endswith(var.aks_cluster_name, var.environment == "prod" ? "-prod" : "-nonprod")
    )
    error_message = "The AKS cluster name must be lowercase DNS-compatible, no longer than 63 characters, and end with -prod or -nonprod as appropriate."
  }
}

variable "aks_admin_group_object_id" {
  description = "Microsoft Entra security group object ID granted AKS administrator access."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$", var.aks_admin_group_object_id))
    error_message = "aks_admin_group_object_id must be a valid Microsoft Entra object ID (UUID)."
  }
}

variable "business_units" {
  description = "Environment-specific configuration keyed by business unit."
  type = map(object({
    namespace             = string
    argocd_repository_url = string
  }))

  validation {
    condition = (
      length(var.business_units) == 2 &&
      contains(keys(var.business_units), "eshop") &&
      contains(keys(var.business_units), "supply") &&
      alltrue([
        for config in values(var.business_units) :
        length(config.namespace) <= 63 &&
        can(regex("^[a-z0-9]([-a-z0-9]*[a-z0-9])?$", config.namespace)) &&
        endswith(config.namespace, "-${var.environment}") &&
        can(regex("^(https://|ssh://|git@)", config.argocd_repository_url))
      ]) &&
      var.business_units["eshop"].namespace != var.business_units["supply"].namespace
    )
    error_message = "Configure exactly eshop and supply, with distinct valid Kubernetes namespaces and valid Git repository URLs."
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

variable "sql_database_sku" {
  description = "Performance SKU for the eShop Azure SQL Database."
  type        = string
  default     = "Basic"
}

variable "DBA_GROUP_NAME" {
  description = "Microsoft Entra ID display name of the DBA group for Azure SQL Server."
  type        = string

  validation {
    condition     = length(trimspace(var.DBA_GROUP_NAME)) > 0
    error_message = "DBA_GROUP_NAME must not be empty."
  }
}

variable "DBA_GROUP_ID" {
  description = "Microsoft Entra ID object ID of the DBA group for Azure SQL Server."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$", var.DBA_GROUP_ID))
    error_message = "DBA_GROUP_ID must be a valid Microsoft Entra object ID (UUID)."
  }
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
  description = "Environment-specific Kubernetes namespace to install Argo CD into."
  type        = string

  validation {
    condition     = endswith(var.argocd_namespace, "-${var.environment}")
    error_message = "The Argo CD namespace must end with the selected environment."
  }
}

variable "platform_argocd_repository_url" {
  description = "Git repository URL containing the shared platform Argo CD base configuration."
  type        = string

  validation {
    condition     = can(regex("^(https://|ssh://|git@)", var.platform_argocd_repository_url))
    error_message = "platform_argocd_repository_url must be a valid HTTPS or SSH Git repository URL."
  }
}

variable "argocd_server_service_type" {
  description = "Kubernetes service type for the Argo CD server (e.g. ClusterIP or LoadBalancer)."
  type        = string
  default     = "ClusterIP"
}

variable "argocd_github_app_id" {
  description = "GitHub App ID used by Argo CD to authenticate to business-unit repositories."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+$", var.argocd_github_app_id))
    error_message = "argocd_github_app_id must be a numeric GitHub App ID."
  }
}

variable "argocd_github_app_installation_id" {
  description = "GitHub App installation ID used by Argo CD to authenticate to business-unit repositories."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+$", var.argocd_github_app_installation_id))
    error_message = "argocd_github_app_installation_id must be a numeric installation ID."
  }
}

variable "argocd_github_app_private_key" {
  description = "PEM private key for the GitHub App used by Argo CD."
  type        = string
  sensitive   = true

  validation {
    condition     = nonsensitive(length(trimspace(var.argocd_github_app_private_key)) > 0)
    error_message = "argocd_github_app_private_key must not be empty."
  }
}
