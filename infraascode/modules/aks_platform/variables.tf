variable "location" {
  description = "Azure region for the shared platform resources."
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group hosting shared resources."
  type        = string
}

variable "resource_group_id" {
  description = "Resource ID of the resource group hosting shared resources."
  type        = string
}

variable "acr_name" {
  description = "Globally unique name for the Azure Container Registry."
  type        = string
}

variable "key_vault_name" {
  description = "Globally unique name for the shared AKS Key Vault."
  type        = string
}

variable "acr_sku" {
  description = "SKU for the Azure Container Registry."
  type        = string
  default     = "Basic"
}

variable "aks_cluster_name" {
  description = "Name of the AKS managed cluster."
  type        = string
}

variable "argocd_namespace" {
  description = "Namespace where the Argo CD cluster extension is installed."
  type        = string
}

variable "argocd_server_service_type" {
  description = "Kubernetes service type for the Argo CD server."
  type        = string
  default     = "ClusterIP"
}

variable "admin_group_object_id" {
  description = "Microsoft Entra security group object ID granted AKS administrator access."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}$", var.admin_group_object_id))
    error_message = "admin_group_object_id must be a valid Microsoft Entra object ID (UUID)."
  }
}

variable "aks_dns_prefix" {
  description = "DNS prefix for the AKS cluster."
  type        = string
}

variable "aks_kubernetes_version" {
  description = "Kubernetes version for AKS."
  type        = string
  default     = "1.36"
}

variable "aks_subnet_id" {
  description = "Subnet ID of subnet_bu_shared where AKS nodes are placed."
  type        = string
}

variable "aks_system_node_count" {
  description = "Desired number of nodes in the AKS system agent pool."
  type        = number
  default     = 2
}

variable "aks_system_node_auto_scaling_enabled" {
  description = "Whether autoscaling is enabled for the AKS system agent pool."
  type        = bool
  default     = false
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

variable "azure_monitor_workspace_id" {
  description = "Resource ID of an existing Azure Monitor Workspace for AKS managed Prometheus metrics."
  type        = string
  default     = null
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
