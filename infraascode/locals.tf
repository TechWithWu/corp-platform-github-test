###############################################################################
# Local Variables
# Computes consistent resource naming, unique identifiers, and standard tags
###############################################################################

locals {
  is_production = lower(var.environment) == "prod" || lower(var.environment) == "production"

  # Normalized organization string
  org_clean = lower(replace(var.organization, "/[^a-zA-Z0-9]/", ""))

  # Resource Names
  vnet_name          = "vnet-bu-shared-${var.environment}"
  aks_cluster_name   = "aks-bu-shared-${var.environment}"
  aks_dns_prefix     = "aks-shared-${var.environment}"
  nsg_eshop_name     = "nsg-bu-eshop-${var.environment}"
  
  # Globally unique names for Azure PaaS services (ACR, Key Vault, Azure SQL)
  acr_name           = "cr${local.org_clean}${lower(var.environment)}${random_id.unique.hex}"
  key_vault_name     = "kv-eshop-${lower(var.environment)}-${random_id.unique.hex}"
  sql_server_name    = "sql-eshop-${lower(var.environment)}-${random_id.unique.hex}"
  sql_database_name  = "sqldb-eshop-${lower(var.environment)}"

  # Subnet Name Constants
  subnet_shared_name = "subnet_bu_shared"
  subnet_eshop_name  = "subnet_bu_eshop"
  subnet_pe_name     = "subnet_bu_eshop_pe"

  # Standard resource tags
  tags = {
    Environment  = var.environment
    Organization = var.organization
    ManagedBy    = "terraform"
    Architecture = "azure-verified-modules"
    Workload     = "aks-shared-and-eshop"
  }
}