# Project Log

A small link shortener (Python) on a platform built by hand on Azure:
Bicep, Terraform, Ansible on Rocky Linux, kubeadm, Azure DevOps + Argo CD (GitOps), monitoring, backups, and AKS for comparison.

Status: ⬜ not started · 🟡 in progress · ✅ done

## Steps

| # | Step | Status |
|---|---|---|
| 0 | Repo: git, GitHub, .gitignore, gitleaks | ✅ |
| 1 | **Azure account & governance** | ✅ |
| 1.1 | Free account → Pay-As-You-Go, MFA, budget alert, Advisor | ✅ |
| 1.2 | Management group, resource groups, tags | ✅ |
| 1.3 | Azure Policy: allowed regions, VM sizes, required tags | ✅ |
| 1.4 | Azure DevOps org + free-agents request | ✅ |
| 2 | **Entra ID & RBAC** | ✅ |
| 2.1 | Users, groups, properties, 1 guest user | ✅ |
| 2.2 | Roles at different scopes, check access | ✅ |
| 3 | **App** | ✅ |
| 3.1 | Python API + PostgreSQL + OpenTelemetry | ✅ |
| 3.2 | Docker image: multi-stage, small, non-root | ✅ |
| 4 | **Terraform state storage (Bicep)** | ✅ |
| 4.1 | Storage account by hand, then Bicep | ✅ |
| 4.2 | Protect it: redundancy, versioning, soft delete, firewall, lock | ✅ |
| 4.3 | Export as ARM / convert to Bicep | ✅ |
| 5 | **Terraform: network + VMs** | ✅ |
| 5.1 | VNet, subnets, NSGs + ASGs, public IPs | ✅ |
| 5.2 | 3 Rocky VMs: sizes, disks, zones, encryption at host | ✅ |
| 5.3 | SSH only from my IP; try free Bastion | ✅ |
| 6 | **Ansible + Linux** | ✅ |
| 6.1 | Users, SSH hardening, firewall, updates | ✅ |
| 6.2 | Kernel settings + container runtime | ✅ |
| 7 | **Azure Monitor for VMs** | ✅ |
| 8 | **kubeadm cluster**: 1 control plane + 2 workers, Calico | ✅ |
| 9 | **Traffic in**: Load Balancer → Gateway API → cert-manager → Azure DNS | ✅ |
| 10 | **Secrets**: Managed Identity → Key Vault → External Secrets | ✅ |
| 11 | **Kubernetes basics**: storage, HPA, dev + prod | ⬜ |
| 12 | **CI**: Azure DevOps: test, build, Trivy, push to ACR | ⬜ |
| 13 | **CD**: Helm + Argo CD | ⬜ |
| 14 | **App monitoring**: metrics, logs, traces, 1 SLO | ⬜ |
| 15 | **Backups** | ⬜ |
| 15.1 | Velero → Blob | ⬜ |
| 15.2 | Azure Backup + restore test | ⬜ |
| 15.3 | Site Recovery: test failover | ⬜ |
| 16 | **Operations**: load test, break 3 things, postmortems | ⬜ |
| 17 | **Same image, 4 Azure ways** | ⬜ |
| 17.1 | Container Instances | ⬜ |
| 17.2 | Container Apps | ⬜ |
| 17.3 | App Service | ⬜ |
| 17.4 | AKS + Helm + Argo CD | ⬜ |
| 17.5 | Self-built vs managed (half page) | ⬜ |
| 18 | **Finish**: README, diagram, delete everything | ⬜ |

## Diary

<!-- New entries at the bottom:
### YYYY-MM-DD: Step X.Y
- Did:
- Problem:
- Fix:
-->

### 2026-12-20: Planning
- Did: agreed the plan, steps and files.

### 2026-12-21: Step 0
- Did: git init, first commit, public GitHub repo with gh (azure-platform), gitleaks scan + pre-commit hook.

### 2026-12-21: Step 1.1
- Did: Azure account → Pay-As-You-Go, MFA, €10 budget (alerts 50/100% actual, 100% forecast), Advisor, az CLI login.

### 2026-12-22: Step 1.2
- Did: management group `mg-platform` with the subscription inside, resource group `rg-tfstate` (Sweden Central), tags `project` and `env`.

### 2026-12-22: Step 1.3
- Did: 3 Azure Policies on `mg-platform`: allowed region (Sweden Central), required `project` tag on resource groups, allowed VM sizes (small B-series). Region and tag rules tested: Azure denied both.

### 2026-12-22: Step 1.4
- Did: Azure DevOps organization and project, free Microsoft-hosted agent confirmed with a test pipeline.

### 2026-12-23: Step 2.1
- Did: test user, security group `grp-dev` with the user as member, 1 guest user invited.

### 2026-12-23: Step 2.2
- Did: Reader for `grp-dev` on `rg-tfstate`, Cost Management Reader on the subscription, inheritance confirmed with Check access.

### 2026-12-23: Step 3.1
- Did: link shortener API (FastAPI + PostgreSQL), 4 tests passing, OpenTelemetry traces for the API and the database.

### 2026-12-23: Step 3.2
- Did: multi-stage, non-root Docker image. App and PostgreSQL run locally in containers, tested with the database stopped.

### 2026-12-23: Step 4.1
- Did: storage account and `tfstate` container for Terraform state, first in the Portal, then as Bicep (`what-if`, then deploy).

### 2026-12-24: Step 4.2
- Did: protected the state storage with versioning, 7-day soft delete, a firewall (only my IP) and a Delete lock, all in Bicep. Lock tested: Azure refused the delete. Redundancy stays LRS (cheapest).

### 2026-12-24: Step 4.3
- Did: exported the resource group as an ARM template, converted it to Bicep, and previewed a change to an ARM template with `what-if`.

### 2026-12-24: Step 5.1
- Did: VNet, subnet, NSG, ASG and public IP by hand, then the network in Terraform with its state in Azure Storage (Entra ID login, no keys). SSH and the Kubernetes API open only to my IP.
- Problem: `terraform init` failed with 403, although I am Owner.
- Fix: Owner does not include data access. Added the Storage Blob Data Contributor role.

### 2026-12-25: Step 5.2
- Did: 1 test VM by hand, then 3 Rocky Linux 9 VMs in Terraform: one per availability zone, encryption at host, SSH key login only.
- Problem: the CPU quota for the planned VM size (Bsv2) was 0, and the automatic increase was refused.
- Fix: compared the sizes by quota, zones and price, and moved to Standard_D2as_v6. Added it to the allowed-sizes policy.
- Problem: SSH timed out the next day.
- Fix: my public IP had changed. Updated the storage firewall (Bicep) and the NSG rule (Terraform).

### 2026-12-25: Step 5.3
- Did: checked the effective security rules on the VMs. SSH is open only to my IP, and the Kubernetes API rule applies only to the control VM (ASG). Connected once through Azure Bastion (Developer) from the browser, then deleted it.

### 2026-12-26: Step 6.1
- Did: first Ansible playbook for the 3 Rocky VMs: updates, admin user `ops` with SSH key and sudo, root login over SSH blocked. Tried `firewalld` by hand, then turned it off because it can conflict with Calico. The NSG stays the firewall.

### 2026-12-26: Step 6.2
- Did: prepared the 3 VMs for Kubernetes, by hand on one VM, then with an Ansible playbook on all 3: IP forwarding on, swap checked (off), containerd installed with CRI on and systemd as the cgroup manager.

### 2026-12-28: Step 7
- Did: Azure Monitor for the VMs: CPU metrics, an alert with email (tested with real CPU load), Linux logs from the control VM in Log Analytics, searched with KQL. Checked with Network Watcher that the NSG blocks SSH from unknown IPs.
- Problem: creating the action group and Network Watcher failed.
- Fix: my own Azure Policies blocked them (region and required tag). Used the Global region and created the resource group with the tag.

### 2026-12-29: Step 8
- Did: Kubernetes 1.37 cluster with kubeadm: 1 control plane and 2 workers, Calico network (VXLAN, because Azure blocks IP-in-IP). Tested with 2 nginx pods, one on each worker: network between nodes works, and a deleted pod was replaced automatically. Join tokens deleted.
- Problem: Terraform wanted to remove the VM identity that the Azure Monitor agent needs (drift).
- Fix: added the identity to the Terraform code.

### 2026-12-30: Step 9
- Did: opened the cluster to the internet with HTTPS. Azure Load Balancer (first in the Portal, then in Terraform), Gateway API with Envoy (installed by Calico), and a free Let's Encrypt certificate from cert-manager. HTTP visitors are redirected to HTTPS.
- Name: free Azure DNS label on the public IP, no domain bought.

### 2027-01-01: Step 10
- Did: the database password is now in Azure Key Vault, not in Git. The workers read it with their Managed Identity, and External Secrets copies it into Kubernetes. Tested: a deleted secret was created again automatically.
- Network: the Key Vault accepts only my subnet (service endpoint) and my IP. Also tested a private endpoint, then deleted it to save cost.
