###############################################################################
# Terraform & Provider Version Requirements
# Pins Terraform CLI, Azure, Entra ID, and Kubernetes providers
###############################################################################

terraform {
  required_version = ">= 1.9, < 2.0"

  # backend "azurerm" {
  #   use_oidc = true
  # }

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.35"
    }

    azuread = {
      source  = "hashicorp/azuread"
      version = "~> 3.0"
    }

    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }

    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.35"
    }

  }
}
