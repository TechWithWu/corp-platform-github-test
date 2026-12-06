variable "environment" {
  description = "Target deployment environment tier."
  type        = string
}

variable "aks_namespace_supply" {
  description = "Environment-specific namespace for supply workloads."
  type        = string
}

variable "aks_namespace_eshop" {
  description = "Environment-specific namespace for eShop workloads."
  type        = string
}

variable "argocd_helm_chart_version" {
  description = "Version of the official Argo CD Helm chart."
  type        = string
  default     = "10.20.4"
}

variable "argocd_namespace" {
  description = "Namespace to install Argo CD into."
  type        = string
  default     = "argocd"
}

variable "argocd_server_service_type" {
  description = "Service type for Argo CD server (ClusterIP or LoadBalancer)."
  type        = string
  default     = "ClusterIP"
}
