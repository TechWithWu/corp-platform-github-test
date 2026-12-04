variable "environment" {
  description = "Target deployment environment tier."
  type        = string
}

variable "argocd_helm_chart_version" {
  description = "Version of the official Argo CD Helm chart."
  type        = string
  default     = "7.8.2"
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
