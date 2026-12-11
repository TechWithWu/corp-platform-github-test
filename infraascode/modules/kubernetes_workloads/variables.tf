terraform {
  required_providers {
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

variable "argocd_namespace" {
  description = "Resolved environment-tier namespace where Argo CD is installed."
  type        = string
}

variable "platform_namespace" {
  description = "Resolved environment-tier namespace for shared platform resources."
  type        = string
}

variable "platform_argocd_repository_url" {
  description = "Git repository URL containing the platform Argo CD base configuration."
  type        = string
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
