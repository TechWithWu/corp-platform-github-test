###############################################################################
# Terraform & Provider Version Requirements
# Pins Terraform CLI, Azure, and Kubernetes providers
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
