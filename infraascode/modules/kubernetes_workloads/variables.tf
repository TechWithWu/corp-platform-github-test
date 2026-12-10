variable "environment" {
  description = "Target deployment environment tier."
  type        = string
}

variable "business_units" {
  description = "Business-unit namespace, secrets, and Argo CD repository configuration."
  type = map(object({
    namespace              = string
    key_vault_secret_names = list(string)
    argocd_repository_url  = string
  }))
}

variable "argocd_helm_chart_version" {
  description = "Version of the official Argo CD Helm chart."
  type        = string
  default     = "10.20.4"
}

variable "argocd_namespace" {
  description = "Environment-specific namespace to install Argo CD into."
  type        = string
}

variable "argocd_server_service_type" {
  description = "Service type for Argo CD server (ClusterIP or LoadBalancer)."
  type        = string
  default     = "ClusterIP"
}
