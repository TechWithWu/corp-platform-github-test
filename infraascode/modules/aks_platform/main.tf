###############################################################################
# AKS Platform Sub-Module
# Provisions rg_bu_shared, AVM ACR, AKS, the shared Key Vault, and access roles
###############################################################################

# 1. Azure Container Registry (AVM Module)
module "container_registry" {
  source  = "Azure/avm-res-containerregistry-registry/azurerm"
  version = "~> 0.4.0"

  name                          = var.acr_name
  resource_group_name           = var.resource_group_name
  location                      = var.location
  sku                           = var.acr_sku
  zone_redundancy_enabled       = false
  admin_enabled                 = false # Enforces passwordless token & managed identity authentication
  public_network_access_enabled = true
  retention_policy_in_days      = var.acr_sku == "Premium" ? 30 : null
  tags                          = var.tags
}

# 2. AKS Cluster (AVM Module) with Azure CNI Overlay and Cilium
module "aks" {
  source  = "Azure/avm-res-containerservice-managedcluster/azurerm"
  version = "~> 0.3.0"

  name                = var.aks_cluster_name
  resource_group_name = var.resource_group_name
  location            = var.location
  kubernetes_version  = var.aks_kubernetes_version
  dns_prefix          = var.aks_dns_prefix

  managed_identities = {
    system_assigned = true
  }

  local_account_disabled = true

  azure_active_directory_role_based_access_control = {
    admin_group_object_ids = [var.admin_group_object_id]
    azure_rbac_enabled     = true
  }

  oidc_issuer_enabled       = true
  workload_identity_enabled = true
  key_vault_secrets_provider = {
    secret_rotation_enabled  = true
    secret_rotation_interval = "2m"
  }

  # Cilium data plane & network policy enforcement on Azure CNI Overlay
  network_profile = {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    network_data_plane  = "cilium"
    network_policy      = "cilium"
  }

  sku_tier = "Free"

  monitor_metrics = var.azure_monitor_workspace_id != null ? {
    annotations_allowed = ""
    labels_allowed      = ""
  } : null

  default_node_pool = {
    name                 = "systempool"
    vm_size              = var.aks_system_vm_size
    node_count           = var.aks_system_node_count
    min_count            = var.aks_system_node_auto_scaling_enabled ? var.aks_system_node_min_count : null
    max_count            = var.aks_system_node_auto_scaling_enabled ? var.aks_system_node_max_count : null
    auto_scaling_enabled = var.aks_system_node_auto_scaling_enabled
    os_disk_size_gb      = 128
    vnet_subnet_id       = var.aks_subnet_id
  }

  # Observability: Sends cluster diagnostics to the existing Log Analytics Workspace
  diagnostic_settings = var.existing_log_analytics_workspace_id != "" ? {
    aks_diagnostics = {
      name                  = "aks-diagnostics"
      workspace_resource_id = var.existing_log_analytics_workspace_id
    }
  } : {}

  tags = var.tags
}

data "azurerm_client_config" "current" {}

module "key_vault" {
  source  = "Azure/avm-res-keyvault-vault/azurerm"
  version = "~> 0.9.0"

  name                           = var.key_vault_name
  resource_group_name            = var.resource_group_name
  location                       = var.location
  tenant_id                      = data.azurerm_client_config.current.tenant_id
  sku_name                       = "standard"
  legacy_access_policies_enabled = false
  network_acls = {
    bypass         = "AzureServices"
    default_action = "Allow"
  }
  purge_protection_enabled   = false
  soft_delete_retention_days = 7
  tags                       = var.tags
}

resource "azurerm_role_assignment" "aks_key_vault_secrets_user" {
  scope                            = module.key_vault.resource_id
  role_definition_name             = "Key Vault Secrets User"
  principal_id                     = module.aks.key_vault_secrets_provider_object_id
  principal_type                   = "ServicePrincipal"
  skip_service_principal_aad_check = true
}

# Install and manage Argo CD through the AKS cluster extension.
resource "azurerm_kubernetes_cluster_extension" "argocd" {
  name              = "argocd-${var.aks_cluster_name}"
  cluster_id        = module.aks.resource_id
  extension_type    = "Microsoft.ArgoCD"
  release_train     = "Preview"
  release_namespace = var.argocd_namespace

  configuration_settings = {
    "server.service.type" = var.argocd_server_service_type
  }

  timeouts {
    create = "60m"
    update = "60m"
  }

  depends_on = [module.aks]
}

# Connect AKS managed Prometheus metrics to the existing Azure Monitor Workspace.
resource "azurerm_monitor_data_collection_endpoint" "aks_prometheus" {
  count = var.azure_monitor_workspace_id != null ? 1 : 0

  name                = substr("MSProm-${var.location}-${var.aks_cluster_name}", 0, 44)
  resource_group_name = var.resource_group_name
  location            = var.location
  kind                = "Linux"

  tags = var.tags
}

resource "azurerm_monitor_data_collection_rule" "aks_prometheus" {
  count = var.azure_monitor_workspace_id != null ? 1 : 0

  name                        = substr("MSProm-${var.location}-${var.aks_cluster_name}", 0, 64)
  resource_group_name         = var.resource_group_name
  location                    = var.location
  data_collection_endpoint_id = azurerm_monitor_data_collection_endpoint.aks_prometheus[0].id
  kind                        = "Linux"

  destinations {
    monitor_account {
      monitor_account_id = var.azure_monitor_workspace_id
      name               = "azure-monitor-workspace"
    }
  }

  data_flow {
    streams      = ["Microsoft-PrometheusMetrics"]
    destinations = ["azure-monitor-workspace"]
  }

  data_sources {
    prometheus_forwarder {
      name    = "prometheus-metrics"
      streams = ["Microsoft-PrometheusMetrics"]
    }
  }

  tags = var.tags
}

resource "azurerm_monitor_data_collection_rule_association" "aks_prometheus" {
  count = var.azure_monitor_workspace_id != null ? 1 : 0

  name                    = "prometheus-metrics"
  target_resource_id      = module.aks.resource_id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.aks_prometheus[0].id
}

# 3. Role Assignment: Grant AKS Kubelet AcrPull permissions on ACR (Passwordless Image Pulls)
resource "azurerm_role_assignment" "aks_kubelet_acr_pull" {
  scope                = module.container_registry.resource_id
  role_definition_name = "AcrPull"
  principal_id         = module.aks.kubelet_identity_id
}
