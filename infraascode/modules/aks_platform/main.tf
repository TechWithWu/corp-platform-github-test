###############################################################################
# AKS Platform Sub-Module
# Provisions Resource Group rg_bu_shared, AVM ACR, AVM AKS (Cilium),
# AcrPull RBAC assignment, and Passwordless Service Connector to ACR
###############################################################################

# 1. Resource Group for AKS Platform
resource "azurerm_resource_group" "rg_bu_shared" {
  name     = var.resource_group_name
  location = var.location
  tags     = var.tags
}

# 2. Azure Container Registry (AVM Module)
module "container_registry" {
  source  = "Azure/avm-res-containerregistry-registry/azurerm"
  version = "~> 0.4.0"

  name                          = var.acr_name
  resource_group_name           = azurerm_resource_group.rg_bu_shared.name
  location                      = var.location
  sku                           = var.acr_sku
  zone_redundancy_enabled       = false
  admin_enabled                 = false # Enforces passwordless token & managed identity authentication
  public_network_access_enabled = true
  retention_policy_in_days      = var.acr_sku == "Premium" ? 30 : null
  tags                          = var.tags
}

# 3. AKS Cluster (AVM Module) with Azure CNI Overlay and Cilium
module "aks" {
  source  = "Azure/avm-res-containerservice-managedcluster/azurerm"
  version = "~> 0.3.0"

  name                = var.aks_cluster_name
  resource_group_name = azurerm_resource_group.rg_bu_shared.name
  location            = var.location
  kubernetes_version  = var.aks_kubernetes_version
  dns_prefix          = var.aks_dns_prefix

  managed_identities = {
    system_assigned = true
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
    min_count            = var.aks_system_node_min_count
    max_count            = var.aks_system_node_max_count
    auto_scaling_enabled = true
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

# Connect AKS managed Prometheus metrics to the existing Azure Monitor Workspace.
resource "azurerm_monitor_data_collection_endpoint" "aks_prometheus" {
  count = var.azure_monitor_workspace_id != null ? 1 : 0

  name                = substr("MSProm-${var.location}-${var.aks_cluster_name}", 0, 44)
  resource_group_name = azurerm_resource_group.rg_bu_shared.name
  location            = var.location
  kind                = "Linux"

  tags = var.tags
}

resource "azurerm_monitor_data_collection_rule" "aks_prometheus" {
  count = var.azure_monitor_workspace_id != null ? 1 : 0

  name                        = substr("MSProm-${var.location}-${var.aks_cluster_name}", 0, 64)
  resource_group_name         = azurerm_resource_group.rg_bu_shared.name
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

# 4. Role Assignment: Grant AKS Kubelet AcrPull permissions on ACR (Passwordless Image Pulls)
resource "azurerm_role_assignment" "aks_kubelet_acr_pull" {
  scope                = module.container_registry.resource_id
  role_definition_name = "AcrPull"
  principal_id         = try(module.aks.kubelet_identity[0].object_id, module.aks.resource.kubelet_identity[0].object_id, "")
}

# 5. Azure Service Connector: AKS to ACR in rg_bu_shared (Passwordless Target Connection)
resource "azapi_resource" "connector_aks_to_acr" {
  type      = "Microsoft.ServiceLinker/linkers@2022-11-01-preview"
  name      = "conn_aks_to_acr"
  parent_id = module.aks.resource_id

  body = {
    properties = {
      targetService = {
        type = "AzureResource"
        id   = module.container_registry.resource_id
      }
      authInfo = {
        authType = "systemAssignedIdentity"
      }
      clientType = "dotnet"
    }
  }
}
