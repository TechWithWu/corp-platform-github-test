###############################################################################
# Dev Environment tfvars
###############################################################################

environment                   = "dev"
aks_cluster_name              = "corp-bu-shared-nonprod"
location                      = "centralus"
organization                  = "corp"
resource_group_bu_shared_name = "rg-bu-shared-dev"
resource_group_bu_eshop_name  = "rg-bu-eshop-dev"
resource_group_bu_supply_name = "rg-bu-supply-dev"

business_units = {
  eshop = {
    namespace              = "corp-bu-eshop-dev"
    key_vault_secret_names = []
    argocd_repository_url  = "https://github.com/TechWithWu/appproject-eshop.git"
  }
  supply = {
    namespace              = "corp-bu-supply-dev"
    key_vault_secret_names = []
    argocd_repository_url  = "https://github.com/TechWithWu/appproject-supply.git"
  }
}

# Network CIDRs
vnet_address_space        = ["10.100.0.0/16"]
subnet_bu_shared_prefixes = ["10.100.0.0/22"]

# Optional: Existing Azure Monitor Workspace ID for AKS managed Prometheus
azure_monitor_workspace_id = null

# Existing Observability Workspace ID
existing_log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-corp-monitoring/providers/Microsoft.OperationalInsights/workspaces/corp-platform-log-analytics"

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
DBA_GROUP_NAME   = "GuokasWu"
DBA_GROUP_ID     = "cd016e03-5f34-404d-bb50-c139970285c3"

# Argo CD Configuration
argocd_helm_chart_version  = "10.20.4"
argocd_namespace           = "argocd-dev"
argocd_server_service_type = "ClusterIP"