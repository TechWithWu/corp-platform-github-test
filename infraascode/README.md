# Modular Azure & Kubernetes Infrastructure as Code (AVM)

This directory contains modular Terraform configuration organized into sub-modules under `modules/` leveraging official **Azure Verified Modules (AVM)** to provision secure, enterprise-grade cloud infrastructure spanning shared business platform services (`rg_bu_shared`), the eShop business unit (`rg_bu_eshop`), and the supply business unit (`rg_bu_supply`). Each business unit owns its Key Vault and AKS workload identity integration; Azure SQL resources are provisioned for eShop.

---

## Directory & Sub-Module Structure

```
infraascode/
├── main.tf                    # Root orchestration wiring the sub-modules
├── variables.tf               # Root input variables
├── outputs.tf                 # Root outputs aggregating sub-module outputs
├── locals.tf                  # Standardized naming conventions and tags
├── version.tf                 # Terraform & provider version constraints
├── provider.tf                # Configures azurerm and kubernetes
├── terraform.tfvars.example   # Example variables template
├── env/                       # Environment-specific tfvars and backend configs
│   ├── dev/
│   │   ├── backend.hcl
│   │   └── terraform.tfvars
│   └── prod/
│       ├── backend.hcl
│       └── terraform.tfvars
└── modules/                   # Reusable, self-contained sub-modules
    ├── network/               # VNet (AVM) and AKS node subnet
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── aks_platform/          # rg_bu_shared, AKS (AVM + Cilium), ACR (AVM), AcrPull access
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── corp-bu-eshop/         # eShop Key Vault/SQL and federated workload identity
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    ├── corp-bu-supply/        # Supply Key Vault and federated workload identity
    │   ├── main.tf
    │   ├── variables.tf
    │   └── outputs.tf
    └── kubernetes_workloads/  # Namespaces, Argo CD configuration, and Cilium baseline policies
        ├── main.tf
        ├── variables.tf
        └── outputs.tf
```

---

## Architecture Overview

```
rg_bu_shared:
  VNet/subnet_bu_shared -> AKS (Azure CNI Overlay + AKS-managed Cilium)
                           Argo CD and workload namespaces
  ACR <- AKS kubelet identity (AcrPull)

rg_bu_eshop:
  Key Vault and Azure SQL on public service endpoints
  AKS uses an eShop-scoped workload identity

rg_bu_supply:
  Key Vault and a supply-scoped workload identity in a separate resource group

Argo CD:
  One AppProject and Application per business unit
  Each Application watches that unit's repository under env/{environment}
```

---

## Pinned Providers & Official AVM Modules

| Component | Module / Provider Source | Pinned Version | Purpose |
|---|---|---|---|
| **Virtual Network** | `Azure/avm-res-network-virtualnetwork/azurerm` | `~> 0.8.0` | Provisions the AKS VNet and node subnet |
| **Container Registry** | `Azure/avm-res-containerregistry-registry/azurerm` | `~> 0.4.0` | Secure registry with `admin_enabled = false` |
| **AKS Cluster** | `Azure/avm-res-containerservice-managedcluster/azurerm` | `~> 0.3.0` | Managed Kubernetes with Cilium eBPF, Azure CNI Overlay, and Free control-plane tier |
| **Key Vault** | `Azure/avm-res-keyvault-vault/azurerm` | `~> 0.9.0` | Secret store with RBAC auth and public endpoint |
| **Azure Provider** | `hashicorp/azurerm` | `~> 4.35` | Core Azure resource lifecycle provider |
| **Kubernetes** | `hashicorp/kubernetes` | `~> 2.35` | Manages Kubernetes namespaces, Argo CD resources, and Cilium baseline policies |
| **Argo CD** | AKS cluster extension `Microsoft.ArgoCD` | Azure-managed | Installs and upgrades Argo CD on the AKS cluster |

---

## Key Capabilities & Security Controls

### 1. Identity & Access
- **ACR Image Pulls**: The AKS kubelet managed identity is granted the Azure built-in `AcrPull` role on the registry without static admin credentials. This role assignment is the supported ACR integration; Azure Service Connector does not support ACR as a target service.
- **Business-unit workload identity**: Each BU has its own user-assigned identity and OIDC federated credential. Key Vault access is granted with the `Key Vault Secrets User` data-plane role scoped to that BU's vault.
- **AKS access**: Local Kubernetes accounts are disabled. The configured Microsoft Entra admin group receives AKS administrator access, with Azure RBAC enabled for Kubernetes authorization. Terraform operators must authenticate through Azure CLI and `kubelogin`.

### 2. Network and Service Access
- The VNet and `subnet_bu_shared` are retained for AKS nodes; eShop resources use their public Azure service endpoints.
- Key Vault and eShop SQL use public endpoints without VNet access restrictions. The eShop SQL firewall permits all public IPv4 addresses; restrict this rule to trusted client ranges before production use.
- Cilium policies on AKS provide the workload-level namespace and port controls described below.

### 3. Observability (Existing Resources Only)
- No new Log Analytics or Azure Monitor workspaces are created.
- `existing_log_analytics_workspace_id` configures AKS diagnostics and Key Vault diagnostic settings.
- Set `azure_monitor_workspace_id` to an existing Azure Monitor Workspace ID to enable AKS managed Prometheus metrics and associate their data collection rule with that workspace; leave it `null` to disable managed Prometheus.

### 4. Cilium & Baseline Network Policies
- AKS installs and manages Cilium through `network_plugin = "azure"`, `network_plugin_mode = "overlay"`, `network_data_plane = "cilium"`, and `network_policy = "cilium"`. Do not deploy a second Cilium Helm release.
- CiliumNetworkPolicy resources manage the baseline rules:
  - Same-namespace ingress is allowed in the configured supply and eShop namespaces, with a kube-system-only metrics exception.
  - Application ingress is limited to same-namespace pods, with a kube-system metrics exception for eShop; neither BU has cross-namespace egress allowances, so they cannot communicate with each other.
  - `allow-coredns-egress`: Permits UDP/TCP port 53 traffic to `kube-system` CoreDNS.
  - `allow-observability-metrics`: Permits Prometheus / metric scraping from `kube-system`.
  - Each business unit's workload identity policy permits only labeled workload pods to reach Microsoft Entra ID and its own Key Vault over HTTPS. The eShop policy additionally permits SQL Server access.

### 5. Key Vault CSI and Workload Identity
- AKS enables the OIDC issuer, workload identity, and the Key Vault Secrets Store CSI add-on with secret rotation.
- Each business unit module creates a user-assigned managed identity, federated credential bound to its namespace's `workload-identity` service account, and a `Key Vault Secrets User` role assignment scoped only to that unit's vault.
- The eShop Key Vault stores `sql-connection-string-{environment}` with `Authentication=Active Directory Default`; it contains no SQL username or password. The eShop workload identity has read access to retrieve it. The Terraform execution identity must have Key Vault Secrets Officer access to create this secret.
- Terraform exposes the secret's name as `sql_connection_string_secret_name`; it does not expose the connection string value.
- eShop applications authenticate to Azure SQL using the federated identity to request a token for `https://database.windows.net/`. Create a contained database user, then grant only the needed database roles. Run against the eShop database as its Entra administrator:

  ```sql
  CREATE USER [<workload-identity-name>] FROM EXTERNAL PROVIDER
    WITH OBJECT_ID = '<workload-identity-principal-id>';
  ALTER ROLE db_datareader ADD MEMBER [<workload-identity-name>];
  ALTER ROLE db_datawriter ADD MEMBER [<workload-identity-name>];
  ```

- Terraform outputs `workload_identity_*_name`, `workload_identity_*_client_id`, `workload_identity_*_principal_id`, and service account names. eShop SQL server endpoints are also available for application and database setup. The SQL role statements are examples; adjust them to the application's least-privilege needs.

### 6. Environment-specific names
- Resource group, VNet, subnet, Key Vault, SQL, workload identity, and business-unit namespace names end in the environment (`dev` or `prod`). The shared platform and Argo CD namespaces use the environment tier suffix: `platform-nonprod` / `argocd-nonprod` outside production and `platform-prod` / `argocd-prod` in production.
- The AKS cluster and shared ACR instead use the shared suffix `nonprod` for dev and `prod` for prod. For example, dev uses `corp-bu-shared-nonprod`, while its Kubernetes namespaces are `corp-bu-supply-dev` and `corp-bu-eshop-dev`.
- Business-unit settings are grouped by key in `business_units` within each environment's tfvars. Each entry controls its namespace, Key Vault secrets, and Argo CD repository URL.

### 7. Argo CD Projects and Applications
- Argo CD is installed and upgraded by the AKS cluster extension `Microsoft.ArgoCD`.
- Terraform manages AppProjects and Applications with the Kubernetes provider and Argo CD CRDs. Repository credentials are Kubernetes Secrets labeled for Argo CD and use the configured GitHub App credentials.
- Terraform creates a `platform-{environment}` namespace and a matching platform AppProject for the configured platform repository. The project is allowed to manage `CiliumClusterwideNetworkPolicy` cluster resources, but Terraform does not create a platform Application.
- Terraform creates a separate AppProject and Application for each business unit.
- Each project is limited to that unit's configured Git repository and environment namespace. Application paths are derived as `env/{environment}`, so dev and prod share a repository but deploy from different folders.
- Project-scoped repository credentials are stored in Kubernetes Secrets using the GitHub App ID, installation ID, and PEM private key. The private-key variable is sensitive and, like all Terraform-managed Secret data, is stored in Terraform state.
- Set each unit's actual repository URL in `business_units` in both environment tfvars. Applications are created without automated sync; enable sync in Argo CD only after reviewing the repository contents.
- Set `platform_argocd_repository_url` in both environment tfvars to the actual platform base repository URL; the committed `REPLACE_WITH_PLATFORM_REPOSITORY` value is only a placeholder.
- No public Argo CD endpoint is required. The GitHub workflow uses `kubelogin` only after AKS exists and Terraform needs to manage Kubernetes resources; it does not fetch or convert a kubeconfig.

### 8. Argo CD Installation
- Installed by the Azure-managed `Microsoft.ArgoCD` AKS cluster extension into the configured environment-specific namespace such as `argocd-dev` or `argocd-prod`.

### 9. Cost-optimized SKUs
- ACR uses **Basic**, the eShop Azure SQL Database uses **Basic** (2 GB limit), and Key Vault uses **Standard**.
- AKS uses the **Free** control-plane tier with **Standard_D2s_v6** system nodes.

---

## Deployment Instructions

### Prerequisites
1. Azure CLI authenticated (`az login`) or GitHub OIDC credentials configured.
2. An existing Azure Storage Account for Terraform remote state (configured in `env/{environment}/backend.hcl`).
3. An existing Log Analytics Workspace ID.
4. `kubelogin` installed locally, plus a Microsoft Entra AKS administrator group. Replace `REPLACE_WITH_AKS_ADMIN_GROUP_OBJECT_ID` in each environment's tfvars with its object ID. The GitHub Actions Azure identity must belong to this group or have an appropriate Azure Kubernetes Service RBAC role.
5. A Microsoft Entra DBA group, configured with `DBA_GROUP_NAME` and `DBA_GROUP_ID` in each environment's tfvars.
6. A Git repository for each business unit, configured under `business_units`; the repository must contain an `env/dev` and/or `env/prod` folder.
7. Configure the repository or `prod` GitHub Actions environment secrets `ARGOCD_GITHUB_APP_ID`, `ARGOCD_GITHUB_APP_INSTALLATION_ID`, and `ARGOCD_GITHUB_APP_PRIVATE_KEY`. The app installation must have read access to both private repositories.
8. Restrict access to Terraform's remote state: the GitHub App private key is stored in Terraform state as well as the Kubernetes repository Secrets. The workflow avoids uploading a plan artifact containing the key and creates the real plan only in the approved apply job.

### Step 1: Initialize Terraform
Navigate to the `infraascode` directory and initialize Terraform:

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

For a brand-new deployment, bootstrap AKS and install the Argo CD extension together in one Terraform apply. This step only uses the Azure provider and does not require `kubelogin` or an existing kubeconfig:

```bash
terraform apply -target=module.aks_platform -var-file="env/dev/terraform.tfvars"
```

That single apply creates the AKS cluster and the `Microsoft.ArgoCD` extension. Terraform's Kubernetes provider authenticates with `kubelogin`; its `kubernetes_manifest` resources need the Argo CD CRDs installed to discover their schemas during planning, so run a later full plan/apply for namespaces, projects, and applications. The GitHub workflow follows these two phases automatically; the second run is not needed to install Argo CD.

For an existing environment previously managed by the Helm release and Argo CD provider, treat this as a state migration: back up remote state, retire the old provider-managed resources while their provider configuration is still available, and remove the old Helm installation before creating the extension. Review the migration plan carefully; Argo CD may be interrupted during the handoff.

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
  --name $(terraform output -raw aks_cluster_name) \
  --overwrite-existing
kubelogin convert-kubeconfig -l azurecli

# Verify Cilium pods and Argo CD deployment
kubectl get pods -n kube-system -l k8s-app=cilium
kubectl get pods -n argocd
```
