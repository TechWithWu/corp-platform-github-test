###############################################################################
# Root Terraform Orchestration
# Composes sub-modules under ./modules/ using official Azure Verified Modules (AVM)
###############################################################################

resource "random_id" "unique" {
  byte_length = 4
}

data "azuread_client_config" "current" {}

resource "azurerm_resource_group" "rg_bu_shared" {
  name     = var.resource_group_bu_shared_name
  location = var.location
  tags     = local.tags
}

resource "azuread_group" "aks_admin" {
  display_name     = "${var.organization}-aks-admins-${local.shared_environment_suffix}"
  description      = "AKS administrator group for ${var.aks_cluster_name}."
  security_enabled = true
  members          = [data.azuread_client_config.current.object_id]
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
# Provisions rg_bu_shared, AVM Container Registry, AKS, the shared Key Vault,
# and passwordless image-pull and Key Vault access
###############################################################################

module "aks_platform" {
  source = "./modules/aks_platform"

  location                             = var.location
  resource_group_name                  = var.resource_group_bu_shared_name
  resource_group_id                    = azurerm_resource_group.rg_bu_shared.id
  acr_name                             = local.acr_name
  key_vault_name                       = local.aks_key_vault_name
  acr_sku                              = var.acr_sku
  aks_cluster_name                     = var.aks_cluster_name
  argocd_namespace                     = local.argocd_namespace
  argocd_server_service_type           = var.argocd_server_service_type
  admin_group_object_id                = azuread_group.aks_admin.object_id
  aks_dns_prefix                       = local.aks_dns_prefix
  aks_kubernetes_version               = var.aks_kubernetes_version
  aks_subnet_id                        = module.network.subnet_bu_shared_id
  aks_system_node_count                = var.aks_system_node_count
  aks_system_node_auto_scaling_enabled = var.aks_system_node_auto_scaling_enabled
  aks_system_node_min_count            = var.aks_system_node_min_count
  aks_system_node_max_count            = var.aks_system_node_max_count
  aks_system_vm_size                   = var.aks_system_vm_size
  azure_monitor_workspace_id           = var.azure_monitor_workspace_id
  existing_log_analytics_workspace_id  = var.existing_log_analytics_workspace_id
  tags                                 = local.tags

  depends_on = [module.network, azurerm_resource_group.rg_bu_shared]
}

resource "azurerm_role_assignment" "aks_admin_cluster_user" {
  scope                = module.aks_platform.aks_cluster_id
  role_definition_name = "Azure Kubernetes Service Cluster User Role"
  principal_id         = azuread_group.aks_admin.object_id
  principal_type       = "Group"
}

resource "azurerm_role_assignment" "aks_admin_cluster_admin" {
  scope                = module.aks_platform.aks_cluster_id
  role_definition_name = "Azure Kubernetes Service RBAC Cluster Admin"
  principal_id         = azuread_group.aks_admin.object_id
  principal_type       = "Group"
}

resource "azuread_group" "namespace_access" {
  for_each = local.namespace_access_groups

  display_name     = "${each.value.namespace}-${each.value.team}-${local.shared_environment_suffix}"
  description      = "${title(each.value.team)} access group for the ${each.value.namespace} AKS namespace."
  security_enabled = true
}

resource "azurerm_role_assignment" "namespace_cluster_user" {
  for_each = local.namespace_access_groups

  scope                = module.aks_platform.aks_cluster_id
  role_definition_name = "Azure Kubernetes Service Cluster User Role"
  principal_id         = azuread_group.namespace_access[each.key].object_id
  principal_type       = "Group"
}

resource "azurerm_role_assignment" "namespace_access" {
  for_each = local.namespace_access_groups

  scope                = "${module.aks_platform.aks_cluster_id}/namespaces/${each.value.namespace}"
  role_definition_name = each.value.aks_role
  principal_id         = azuread_group.namespace_access[each.key].object_id
  principal_type       = "Group"

  depends_on = [module.kubernetes_workloads]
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
  environment                         = var.environment
  environment_suffix                  = local.shared_environment_suffix
  aks_oidc_issuer_url                 = module.aks_platform.oidc_issuer_url
  kubernetes_namespace                = var.business_units["eshop"].namespace
  current_context_user_object_id      = data.azuread_client_config.current.object_id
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
  current_context_user_object_id      = data.azuread_client_config.current.object_id
  existing_log_analytics_workspace_id = var.existing_log_analytics_workspace_id
  tags                                = local.tags

  depends_on = [module.aks_platform, module.kubernetes_workloads]
}

###############################################################################
# 5. Kubernetes Workloads Sub-Module
# Manages the configured Kubernetes namespaces
###############################################################################

module "kubernetes_workloads" {
  source = "./modules/kubernetes_workloads"

  environment           = var.environment
  kubernetes_namespaces = var.kubernetes_namespaces

  depends_on = [module.aks_platform]
}