###############################################################################
# Dev Environment tfvars
###############################################################################

environment                   = "dev"
location                      = "centralus"
organization                  = "corp"
resource_group_bu_shared_name = "rg_bu_shared_dev"
resource_group_bu_eshop_name  = "rg_bu_eshop_dev"

# Network CIDRs
vnet_address_space        = ["10.100.0.0/16"]
subnet_bu_shared_prefixes = ["10.100.0.0/22"]

# Optional: Existing Azure Monitor Workspace ID for AKS managed Prometheus
azure_monitor_workspace_id = null

# Existing Observability Workspace ID
existing_log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-corp-monitoring/providers/Microsoft.OperationalInsights/workspaces/corp-platform-log-analytics"

# AKS Configuration
aks_kubernetes_version    = "1.30"
aks_system_node_count     = 2
aks_system_node_min_count = 2
aks_system_node_max_count = 5
aks_system_vm_size        = "Standard_D4s_v5"

# Container Registry
acr_sku = "Premium"

# Azure SQL Server & Database
sql_admin_username = "sqladmin"
sql_database_sku   = "S0"

# Argo CD Configuration
argocd_helm_chart_version  = "7.8.2"
argocd_namespace           = "argocd"
argocd_server_service_type = "ClusterIP"