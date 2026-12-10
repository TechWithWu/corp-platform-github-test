terraform {
  required_providers {
    argocd = {
      source = "argoproj-labs/argocd"
    }
    helm = {
      source = "hashicorp/helm"
    }
    kubernetes = {
      source = "hashicorp/kubernetes"
    }
  }
}

variable "environment" {
  description = "Target deployment environment tier."
  type        = string
}

variable "business_units" {
  description = "Business-unit namespace and Argo CD repository configuration."
  type = map(object({
    namespace             = string
    argocd_repository_url = string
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

variable "platform_argocd_repository_url" {
  description = "Git repository URL containing the platform Argo CD base configuration."
  type        = string
}

variable "argocd_server_service_type" {
  description = "Service type for Argo CD server (ClusterIP or LoadBalancer)."
  type        = string
  default     = "ClusterIP"
}

variable "argocd_github_app_id" {
  description = "GitHub App ID used for repository authentication."
  type        = string
}

variable "argocd_github_app_installation_id" {
  description = "GitHub App installation ID used for repository authentication."
  type        = string
}

variable "argocd_github_app_private_key" {
  description = "PEM private key for the GitHub App."
  type        = string
  sensitive   = true
}
