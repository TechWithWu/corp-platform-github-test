###############################################################################
# Sample terraform.tfvars.example
# Copy this file to terraform.tfvars or env/{environment}/terraform.tfvars
###############################################################################

environment                   = "prod"
aks_cluster_name              = "corp-bu-shared-prod"
location                      = "centralus"
organization                  = "corp"
resource_group_bu_shared_name = "rg-bu-shared-prod"
resource_group_bu_eshop_name  = "rg-bu-eshop-prod"
resource_group_bu_supply_name = "rg-bu-supply-prod"

business_units = {
  eshop = {
    namespace              = "corp-bu-eshop-prod"
    key_vault_secret_names = []
    argocd_repository_url  = "https://github.com/TechWithWu/appproject-eshop.git"
  }
  supply = {
    namespace              = "corp-bu-supply-prod"
    key_vault_secret_names = []
    argocd_repository_url  = "https://github.com/TechWithWu/appproject-supply.git"
  }
}

# Network CIDRs
vnet_address_space        = ["10.100.0.0/16"]
subnet_bu_shared_prefixes = ["10.100.0.0/22"]

# Observability: Consumes existing Log Analytics Workspace (no new workspace created)
# Provide the complete Azure Resource ID of your pre-existing Log Analytics Workspace
existing_log_analytics_workspace_id = ""

# Optional: Pre-existing Azure Monitor Workspace ID for AKS managed Prometheus
azure_monitor_workspace_id = null

# AKS Configuration
aks_kubernetes_version    = "1.36"
aks_system_node_count     = 2
aks_system_node_min_count = 2
aks_system_node_max_count = 5
aks_system_vm_size        = "Standard_D2s_v6"

# Container Registry
acr_sku = "Basic"

# Azure SQL Server & Database
sql_database_sku = "Basic"
DBA_GROUP_NAME   = "SQL DBA GROUP"
DBA_GROUP_ID     = "000000000000000000000000000000000"

# Argo CD Configuration
argocd_helm_chart_version  = "10.20.4"
argocd_namespace           = "argocd-prod"
argocd_server_service_type = "ClusterIP"
