###############################################################################
# Root Terraform Orchestration
# Composes sub-modules under ./modules/ using official Azure Verified Modules (AVM)
###############################################################################

resource "random_id" "unique" {
  byte_length = 4
}


resource "azurerm_resource_group" "rg_bu_shared" {
  name     = var.resource_group_bu_shared_name
  location = var.location
  tags     = local.tags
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
  subnet_name               = local.subnet_shared_name
  address_space             = var.vnet_address_space
  subnet_bu_shared_prefixes = var.subnet_bu_shared_prefixes
  tags                      = local.tags

  depends_on = [azurerm_resource_group.rg_bu_shared]
}

###############################################################################
# 2. AKS Platform Sub-Module
# Provisions rg_bu_shared, AVM Container Registry, AVM AKS (Azure CNI + Cilium),
# and AcrPull RBAC assignment for passwordless image pulls
###############################################################################

module "aks_platform" {
  source = "./modules/aks_platform"

  location                            = var.location
  resource_group_name                 = var.resource_group_bu_shared_name
  resource_group_id                   = azurerm_resource_group.rg_bu_shared.id
  acr_name                            = local.acr_name
  acr_sku                             = var.acr_sku
  aks_cluster_name                    = var.aks_cluster_name
  aks_admin_group_object_id           = var.aks_admin_group_object_id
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

  depends_on = [module.network, azurerm_resource_group.rg_bu_shared]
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
  sql_database_sku                    = var.sql_database_sku
  DBA_GROUP_NAME                      = var.DBA_GROUP_NAME
  DBA_GROUP_ID                        = var.DBA_GROUP_ID
  environment                         = var.environment
  aks_oidc_issuer_url                 = module.aks_platform.oidc_issuer_url
  kubernetes_namespace                = var.business_units["eshop"].namespace
  existing_log_analytics_workspace_id = var.existing_log_analytics_workspace_id
  tags                                = local.tags

  depends_on = [module.aks_platform, module.kubernetes_workloads]
}

###############################################################################
# 4. corp-bu-supply Sub-Module
# Provisions supply's resource group, Key Vault, and workload identity integration
###############################################################################

module "corp_bu_supply" {
  source = "./modules/corp-bu-supply"

  location                            = var.location
  resource_group_name                 = var.resource_group_bu_supply_name
  key_vault_name                      = local.supply_key_vault_name
  environment                         = var.environment
  aks_oidc_issuer_url                 = module.aks_platform.oidc_issuer_url
  kubernetes_namespace                = var.business_units["supply"].namespace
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

  environment                       = var.environment
  business_units                    = var.business_units
  argocd_helm_chart_version         = var.argocd_helm_chart_version
  argocd_namespace                  = var.argocd_namespace
  argocd_server_service_type        = var.argocd_server_service_type
  platform_argocd_repository_url    = var.platform_argocd_repository_url
  argocd_github_app_id              = var.argocd_github_app_id
  argocd_github_app_installation_id = var.argocd_github_app_installation_id
  argocd_github_app_private_key     = var.argocd_github_app_private_key

  providers = {
    argocd     = argocd
    helm       = helm
    kubernetes = kubernetes
  }

  depends_on = [module.aks_platform]
}