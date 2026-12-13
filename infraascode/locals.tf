###############################################################################
# Local Variables
# Computes consistent resource naming, unique identifiers, and standard tags
###############################################################################

locals {
  is_production             = lower(var.environment) == "prod"
  shared_environment_suffix = local.is_production ? "prod" : "nonprod"
  argocd_namespace          = "argocd-${local.shared_environment_suffix}"

  namespace_access_groups = {
    for group in flatten([
      for namespace in var.kubernetes_namespaces : [
        {
          namespace = namespace
          team      = "leader"
          aks_role  = "Azure Kubernetes Service RBAC Admin"
        },
        {
          namespace = namespace
          team      = "developer"
          aks_role  = "Azure Kubernetes Service RBAC Writer"
        },
        {
          namespace = namespace
          team      = "qa"
          aks_role  = "Azure Kubernetes Service RBAC Reader"
        },
      ]
    ]) : "${group.namespace}-${group.team}" => group
  }

  # Normalized organization string
  org_clean = lower(replace(var.organization, "/[^a-zA-Z0-9]/", ""))

  # Resource Names
  vnet_name          = "vnet-bu-shared-${var.environment}"
  subnet_shared_name = "subnet-bu-shared-${var.environment}"
  aks_dns_prefix     = "aks-shared-${local.shared_environment_suffix}"

  # Globally unique names for Azure PaaS services (ACR, Key Vault, Azure SQL)
  acr_name              = "cr${local.org_clean}${local.shared_environment_suffix}${random_id.unique.hex}"
  aks_key_vault_name    = "kvaks${substr(local.org_clean, 0, 3)}${local.shared_environment_suffix}${random_id.unique.hex}"
  key_vault_name        = "kv-eshop-${lower(var.environment)}-${random_id.unique.hex}"
  sql_server_name       = "sql-eshop-${lower(var.environment)}-${random_id.unique.hex}"
  sql_database_name     = "sqldb-eshop-${lower(var.environment)}"
  supply_key_vault_name = "kv-supply-${lower(var.environment)}-${random_id.unique.hex}"

  # Standard resource tags
  tags = {
    Environment  = var.environment
    Organization = var.organization
    ManagedBy    = "terraform"
    Architecture = "azure-verified-modules"
    Workload     = "aks-shared-and-eshop"
  }
}