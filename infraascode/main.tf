###############################################################################
# Root Terraform Orchestration
# Composes sub-modules under ./modules/ using official Azure Verified Modules (AVM)
###############################################################################

resource "random_id" "unique" {
  byte_length = 4
}

moved {
  from = module.shared_platform
  to   = module.aks_platform
}

moved {
  from = module.eshop
  to   = module.corp_bu_eshop
}

###############################################################################
# 1. Network Sub-Module
# Provisions the AKS VNet and node subnet using AVM
###############################################################################

module "network" {
  source = "./modules/network"

  location                  = var.location
  resource_group_name       = var.resource_group_bu_shared_name
  vnet_name                 = local.vnet_name
  address_space             = var.vnet_address_space
  subnet_bu_shared_prefixes = var.subnet_bu_shared_prefixes
  tags                      = local.tags
}

###############################################################################
# 2. AKS Platform Sub-Module
# Provisions rg_bu_shared, AVM Container Registry, AVM AKS (Azure CNI + Cilium),
# AcrPull RBAC assignment, and Passwordless Service Connector to ACR
###############################################################################

module "aks_platform" {
  source = "./modules/aks_platform"

  location                            = var.location
  resource_group_name                 = var.resource_group_bu_shared_name
  acr_name                            = local.acr_name
  acr_sku                             = var.acr_sku
  aks_cluster_name                    = var.aks_cluster_name
  aks_dns_prefix                      = local.aks_dns_prefix
  aks_kubernetes_version              = var.aks_kubernetes_version
  aks_subnet_id                       = module.network.subnet_bu_shared_id
  aks_system_node_count               = var.aks_system_node_count
  aks_system_node_min_count           = var.aks_system_node_min_count
  aks_system_node_max_count           = var.aks_system_node_max_count
  aks_system_vm_size                  = var.aks_system_vm_size
  azure_monitor_workspace_id          = var.azure_monitor_workspace_id
  existing_log_analytics_workspace_id = var.existing_log_analytics_workspace_id
  tags                                = local.tags

  depends_on = [module.network]
}

###############################################################################
# 3. corp-bu-eshop Sub-Module
# Provisions its resource group, Key Vault, Azure SQL, and workload identity integration
###############################################################################

module "corp_bu_eshop" {
  source = "./modules/corp-bu-eshop"

  location                            = var.location
  resource_group_name                 = var.resource_group_bu_eshop_name
  key_vault_name                      = local.key_vault_name
  sql_server_name                     = local.sql_server_name
  sql_database_name                   = local.sql_database_name
  sql_admin_username                  = var.sql_admin_username
  sql_database_sku                    = var.sql_database_sku
  sql_entra_admin_login               = var.sql_entra_admin_login
  sql_entra_admin_object_id           = var.sql_entra_admin_object_id
  aks_oidc_issuer_url                 = module.aks_platform.oidc_issuer_url
  kubernetes_namespace                = var.aks_namespace_eshop
  workload_identity_name              = local.eshop_workload_identity
  key_vault_secret_names              = var.eshop_key_vault_secret_names
  existing_log_analytics_workspace_id = var.existing_log_analytics_workspace_id
  tags                                = local.tags

  depends_on = [module.aks_platform, module.kubernetes_workloads]
}

###############################################################################
# 4. corp-bu-supply Sub-Module
# Provisions supply's resource group, Key Vault, Azure SQL, and workload identity integration
###############################################################################

module "corp_bu_supply" {
  source = "./modules/corp-bu-supply"

  location                            = var.location
  resource_group_name                 = var.resource_group_bu_supply_name
  key_vault_name                      = local.supply_key_vault_name
  sql_server_name                     = local.supply_sql_server_name
  sql_database_name                   = local.supply_sql_database_name
  sql_admin_username                  = var.sql_admin_username
  sql_database_sku                    = var.sql_database_sku
  sql_entra_admin_login               = var.sql_entra_admin_login
  sql_entra_admin_object_id           = var.sql_entra_admin_object_id
  aks_oidc_issuer_url                 = module.aks_platform.oidc_issuer_url
  kubernetes_namespace                = var.aks_namespace_supply
  workload_identity_name              = local.supply_workload_identity
  key_vault_secret_names              = var.supply_key_vault_secret_names
  existing_log_analytics_workspace_id = var.existing_log_analytics_workspace_id
  tags                                = local.tags

  depends_on = [module.aks_platform, module.kubernetes_workloads]
}

###############################################################################
# 5. Kubernetes Workloads Sub-Module
# Deploys Argo CD via Helm and enforces Cilium baseline Network Policies
###############################################################################

module "kubernetes_workloads" {
  source = "./modules/kubernetes_workloads"

  environment                = var.environment
  aks_namespace_supply       = var.aks_namespace_supply
  aks_namespace_eshop        = var.aks_namespace_eshop
  argocd_helm_chart_version  = var.argocd_helm_chart_version
  argocd_namespace           = var.argocd_namespace
  argocd_server_service_type = var.argocd_server_service_type

  depends_on = [module.aks_platform]
}