###############################################################################
# Root Terraform Orchestration
# Composes sub-modules under ./modules/ using official Azure Verified Modules (AVM)
###############################################################################

resource "random_id" "unique" {
  byte_length = 4
}

###############################################################################
# 1. Network Sub-Module
# Provisions NSG with access restrictions and VNet with subnets using AVM
###############################################################################

module "network" {
  source = "./modules/network"

  location                    = var.location
  resource_group_name         = var.resource_group_bu_shared_name
  vnet_name                   = local.vnet_name
  address_space               = var.vnet_address_space
  subnet_bu_shared_prefixes   = var.subnet_bu_shared_prefixes
  subnet_bu_eshop_prefixes    = var.subnet_bu_eshop_prefixes
  subnet_bu_eshop_pe_prefixes = var.subnet_bu_eshop_pe_prefixes
  nsg_name                    = local.nsg_eshop_name
  tags                        = local.tags
}

###############################################################################
# 2. Shared Platform Sub-Module
# Provisions rg_bu_shared, AVM Container Registry, AVM AKS (Azure CNI + Cilium),
# AcrPull RBAC assignment, and Passwordless Service Connector to ACR
###############################################################################

module "shared_platform" {
  source = "./modules/shared_platform"

  location                            = var.location
  resource_group_name                 = var.resource_group_bu_shared_name
  acr_name                            = local.acr_name
  acr_sku                             = var.acr_sku
  aks_cluster_name                    = local.aks_cluster_name
  aks_dns_prefix                      = local.aks_dns_prefix
  aks_kubernetes_version              = var.aks_kubernetes_version
  aks_subnet_id                       = module.network.subnet_bu_shared_id
  aks_system_node_count               = var.aks_system_node_count
  aks_system_node_min_count           = var.aks_system_node_min_count
  aks_system_node_max_count           = var.aks_system_node_max_count
  aks_system_vm_size                  = var.aks_system_vm_size
  existing_log_analytics_workspace_id = var.existing_log_analytics_workspace_id
  tags                                = local.tags

  depends_on = [module.network]
}

###############################################################################
# 3. eShop Business Unit Sub-Module
# Provisions rg_bu_eshop, AVM Key Vault, Azure SQL, Private Endpoints,
# Private DNS, and Passwordless Service Connectors
###############################################################################

module "eshop" {
  source = "./modules/eshop"

  location                            = var.location
  resource_group_name                 = var.resource_group_bu_eshop_name
  vnet_id                             = module.network.vnet_id
  subnet_shared_id                    = module.network.subnet_bu_shared_id
  subnet_pe_id                        = module.network.subnet_bu_eshop_pe_id
  key_vault_name                      = local.key_vault_name
  sql_server_name                     = local.sql_server_name
  sql_database_name                   = local.sql_database_name
  sql_admin_username                  = var.sql_admin_username
  sql_database_sku                    = var.sql_database_sku
  sql_entra_admin_login               = var.sql_entra_admin_login
  sql_entra_admin_object_id           = var.sql_entra_admin_object_id
  aks_cluster_id                      = module.shared_platform.aks_cluster_id
  aks_identity_principal_id           = module.shared_platform.aks_kubelet_identity_object_id
  existing_log_analytics_workspace_id = var.existing_log_analytics_workspace_id
  tags                                = local.tags

  depends_on = [module.shared_platform]
}

###############################################################################
# 4. Kubernetes Workloads Sub-Module
# Deploys Argo CD via Helm and enforces Cilium baseline Network Policies
###############################################################################

module "kubernetes_workloads" {
  source = "./modules/kubernetes_workloads"

  environment                = var.environment
  argocd_helm_chart_version  = var.argocd_helm_chart_version
  argocd_namespace           = var.argocd_namespace
  argocd_server_service_type = var.argocd_server_service_type

  depends_on = [module.shared_platform]
}