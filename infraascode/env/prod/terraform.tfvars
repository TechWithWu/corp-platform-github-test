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
    namespace = "corp-bu-eshop-prod"
  }
  supply = {
    namespace = "corp-bu-supply-prod"
  }
}

kubernetes_namespaces = [
  "corp-bu-eshop-prod",
  "corp-bu-supply-prod",
]

# Network CIDRs
vnet_address_space        = ["10.100.0.0/16"]
subnet_bu_shared_prefixes = ["10.100.0.0/22"]

# Observability: Consumes existing Log Analytics Workspace (no new workspace created)
# Provide the complete Azure Resource ID of your pre-existing Log Analytics Workspace
existing_log_analytics_workspace_id = ""

# Optional: Pre-existing Azure Monitor Workspace ID for AKS managed Prometheus
azure_monitor_workspace_id = null

# AKS Configuration
aks_kubernetes_version               = "1.36"
aks_system_node_count                = 1
aks_system_node_auto_scaling_enabled = false
aks_system_node_min_count            = 1
aks_system_node_max_count            = 3
aks_system_vm_size                   = "Standard_D2s_v6"

# Container Registry
acr_sku = "Basic"

# Azure SQL Server & Database
sql_database_sku = "Basic"
# Argo CD Configuration
argocd_server_service_type = "ClusterIP"