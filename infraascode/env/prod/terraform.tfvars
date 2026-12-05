###############################################################################
# Sample terraform.tfvars.example
# Copy this file to terraform.tfvars or env/{environment}/terraform.tfvars
###############################################################################

environment                   = "dev"
aks_cluster_name               = "corp-bu-shared-nonprod"
aks_namespace_supply           = "corp-bu-supply-dev"
aks_namespace_eshop             = "corp-bu-eshop-dev"
location                      = "centralus"
organization                  = "corp"
resource_group_bu_shared_name = "rg_bu_shared"
resource_group_bu_eshop_name  = "rg_bu_eshop"
resource_group_bu_supply_name = "rg_bu_supply"

# Network CIDRs
vnet_address_space        = ["10.100.0.0/16"]
subnet_bu_shared_prefixes = ["10.100.0.0/22"]

# Observability: Consumes existing Log Analytics Workspace (no new workspace created)
# Provide the complete Azure Resource ID of your pre-existing Log Analytics Workspace
existing_log_analytics_workspace_id = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-corp-monitoring/providers/Microsoft.OperationalInsights/workspaces/corp-platform-log-analytics"

# Optional: Pre-existing Azure Monitor Workspace ID for AKS managed Prometheus
azure_monitor_workspace_id = null

# AKS Configuration
aks_kubernetes_version    = "1.30"
aks_system_node_count     = 2
aks_system_node_min_count = 2
aks_system_node_max_count = 5
aks_system_vm_size        = "Standard_B2s"

# Container Registry
acr_sku = "Basic"

# Azure SQL Server & Database
sql_admin_username        = "sqladmin"
sql_database_sku          = "Basic"
eshop_key_vault_secret_names  = []
supply_key_vault_secret_names = []
sql_entra_admin_login     = "GuokasWu"
sql_entra_admin_object_id = "cd016e03-5f34-404d-bb50-c139970285c3"

# Argo CD Configuration
argocd_helm_chart_version  = "7.8.2"
argocd_namespace           = "argocd"
argocd_server_service_type = "ClusterIP"
