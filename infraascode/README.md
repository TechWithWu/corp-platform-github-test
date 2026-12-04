# Modular Azure & Kubernetes Infrastructure as Code (AVM)

This directory contains modular Terraform configuration organized into sub-modules under `modules/` leveraging official **Azure Verified Modules (AVM)** to provision secure, enterprise-grade cloud infrastructure spanning shared business platform services (`rg_bu_shared`) and the eShop business unit (`rg_bu_eshop`).

---

## Directory & Sub-Module Structure

```
infraascode/
├── main.tf                    # Root orchestration wiring the sub-modules
├── variables.tf               # Root input variables
├── outputs.tf                 # Root outputs aggregating sub-module outputs
├── locals.tf                  # Standardized naming conventions and tags
├── version.tf                 # Terraform & provider version constraints
├── provider.tf                # Configures azurerm, azapi, kubernetes, helm
├── terraform.tfvars.example   # Example variables template
├── env/                       # Environment-specific tfvars and backend configs
│   ├── dev/
│   │   ├── backend.hcl
│   │   └── terraform.tfvars
│   └── prod/
│       ├── backend.hcl
│       └── terraform.tfvars
└── modules/                   # Reusable, self-contained sub-modules
    ├── network/               # VNet (AVM), subnets, and subnet_bu_eshop NSG
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── shared_platform/       # rg_bu_shared, AKS (AVM + Cilium), ACR (AVM), AcrPull RBAC
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── eshop/                 # rg_bu_eshop, Key Vault (AVM), Azure SQL, Private Endpoints, Connectors
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    └── kubernetes_workloads/  # Namespaces, Argo CD (Helm), and Cilium baseline policies
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

---

## Architecture Overview

```
                                      +-----------------------------------------------------+
                                      |            Virtual Network (10.100.0.0/16)          |
+-----------------------------------+ |                                                     |
|       rg_bu_shared                | | +-------------------------------------------------+ |
| (modules/shared_platform)         | | | subnet_bu_shared (10.100.0.0/22)                | |
| +-------------------------------+ | | | - AKS System Nodes (Azure CNI Overlay + Cilium) | |
| | AKS Cluster (AVM Managed)     |-+-+-+ - Argo CD (GitOps deployment)                   | |
| | - Kubelet Identity (AcrPull)  | | | +-------------------------------------------------+ |
| +---------------+---------------+ | |                                                     |
|                 | (AcrPull)       | |                                                     |
|                 v                 | |                                                     |
| +-------------------------------+ | |                                                     |
| | Azure Container Registry (AVM)| | |                                                     |
| | - Admin User: Disabled        | | |                                                     |
| +-------------------------------+ | |                                                     |
+-----------------------------------+ |                                                     |
                                      | +-------------------------------------------------+ |
+-----------------------------------+ | | subnet_bu_eshop (10.100.16.0/24)                | |
|       rg_bu_eshop                 | | | - NSG: Inbound allowed ONLY from shared subnet  | |
| (modules/eshop)                   | | +-------------------------------------------------+ |
| +-------------------------------+ | |                                                     |
| | Azure Key Vault (AVM)         | | | +-------------------------------------------------+ |
| | - Default Action: Deny        | | | | subnet_bu_eshop_pe (10.100.17.0/24)             | |
| | - VNet ACL: subnet_bu_shared  | | | | - Private Endpoint: Key Vault (vault)           | |
| +-------------------------------+ | | | - Private Endpoint: Azure SQL (sqlServer)       | |
|                                   | | +-------------------------------------------------+ |
| +-------------------------------+ | +-----------------------------------------------------+
| | Azure SQL Server & Database   |
| | - Public Access: Disabled     |
| | - Entra ID Passwordless Admin |
| +-------------------------------+
|
| - Passwordless Service Connectors link AKS compute to Key Vault, Azure SQL DB, and ACR
+-----------------------------------+
```

---

## Pinned Providers & Official AVM Modules

| Component | Module / Provider Source | Pinned Version | Purpose |
|---|---|---|---|
| **Virtual Network** | `Azure/avm-res-network-virtualnetwork/azurerm` | `~> 0.8.0` | Orchestrates VNet, subnets, service endpoints, and NSG links |
| **Container Registry** | `Azure/avm-res-containerregistry-registry/azurerm` | `~> 0.4.0` | Secure registry with `admin_enabled = false` |
| **AKS Cluster** | `Azure/avm-res-containerservice-managedcluster/azurerm` | `~> 0.3.0` | Managed Kubernetes with Cilium eBPF and Azure CNI Overlay |
| **Key Vault** | `Azure/avm-res-keyvault-vault/azurerm` | `~> 0.9.0` | Secret store with default network deny and RBAC auth |
| **Azure Provider** | `hashicorp/azurerm` | `~> 4.35` | Core Azure resource lifecycle provider |
| **AzAPI Provider** | `Azure/azapi` | `~> 2.12` | Manages Azure Service Connector (Microsoft.ServiceLinker) |
| **Kubernetes / Helm** | `hashicorp/kubernetes` & `hashicorp/helm` | `~> 2.35` & `~> 2.17` | Deploys Argo CD Helm chart & Cilium baseline policies |

---

## Key Capabilities & Security Controls

### 1. Passwordless Identity & Service Connector
- **ACR Image Pulls**: The AKS kubelet managed identity is granted the Azure built-in `AcrPull` role on the registry without static admin credentials.
- **Service Connector**: Azure Service Connector (`azapi_resource` under `Microsoft.ServiceLinker/linkers`) connects the AKS compute workload to Azure Key Vault, Azure SQL, and ACR using `systemAssignedIdentity` authentication.
- **Role Assignments**: Managed identity is assigned `Key Vault Secrets User` and `SQL DB Contributor` roles.

### 2. Network Isolation & Microsegmentation
- **Virtual Network Rules**: Key Vault and Azure SQL Server explicitly whitelist traffic from `subnet_bu_shared`.
- **NSG on `subnet_bu_eshop`**:
  - `Allow-SQL-From-SharedSubnet` (priority 100): Port 1433 TCP from `10.100.0.0/22`.
  - `Allow-HTTPS-From-SharedSubnet` (priority 110): Port 443 TCP from `10.100.0.0/22`.
  - `Deny-All-Other-Inbound` (priority 1000): Default deny for any other inbound source.
- **Private Endpoints**: Both Key Vault and Azure SQL are accessible via dedicated private endpoints in `subnet_bu_eshop_pe` accompanied by private DNS zone links (`privatelink.vaultcore.azure.net` and `privatelink.database.windows.net`).

### 3. Observability (Existing Resources Only)
- No new Log Analytics Workspace or Azure Monitor infrastructure is created.
- Existing workspace IDs are injected through `existing_log_analytics_workspace_id` and wired into AKS cluster and Key Vault diagnostic settings.

### 4. Cilium & Baseline Kubernetes Policies
- AKS is initialized with `network_plugin = "azure"`, `network_plugin_mode = "overlay"`, `network_data_plane = "cilium"`, and `network_policy = "cilium"`.
- Baseline policies enforced:
  - `default-deny-cross-namespace-ingress`: Blocks unapproved cross-namespace pod traffic in `bu-eshop` and `bu-shared`.
  - `allow-coredns-egress`: Permits UDP/TCP port 53 traffic to `kube-system` CoreDNS.
  - `allow-observability-metrics`: Permits Prometheus / metric scraping from `kube-system`.
  - `allow-traffic-from-bu-shared`: Permits authorized shared platform services to query eShop workloads on ports 8080/443.

### 5. Argo CD Installation
- Installed via official Helm chart (`https://argoproj.github.io/argo-helm`) into dedicated namespace `argocd`.

---

## Deployment Instructions

### Prerequisites
1. Azure CLI authenticated (`az login`) or GitHub OIDC credentials configured.
2. An existing Azure Storage Account for Terraform remote state (configured in `env/{environment}/backend.hcl`).
3. An existing Log Analytics Workspace ID.

### Step 1: Initialize Terraform
Navigate to the `infraascode` directory and initialize the backend and required provider plugins:

```bash
cd infraascode

# For Dev environment:
terraform init -backend-config="env/dev/backend.hcl"

# For Prod environment:
# terraform init -backend-config="env/prod/backend.hcl"
```

### Step 2: Validate Configuration
Check syntax and formatting:

```bash
terraform fmt -check -recursive
terraform validate
```

### Step 3: Generate Execution Plan
Run `terraform plan` specifying the target environment's variable file:

```bash
# Preview changes for Dev:
terraform plan -var-file="env/dev/terraform.tfvars" -out=tfplan

# Preview changes for Prod:
# terraform plan -var-file="env/prod/terraform.tfvars" -out=tfplan
```

### Step 4: Apply Infrastructure
Review the plan output and apply:

```bash
terraform apply tfplan
```

### Step 5: Verify Outputs & Connect to AKS
Inspect provisioned endpoints and retrieve kubeconfig:

```bash
# View ACR login server and cluster details
terraform output acr_login_server
terraform output aks_cluster_name

# Retrieve AKS credentials
az aks get-credentials \
  --resource-group $(terraform output -raw resource_group_bu_shared_name) \
  --name $(terraform output -raw aks_cluster_name)

# Verify Cilium pods and Argo CD deployment
kubectl get pods -n kube-system -l k8s-app=cilium
kubectl get pods -n argocd
```
