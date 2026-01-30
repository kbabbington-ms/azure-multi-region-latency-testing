# Multi-Region Azure Infrastructure - Peering Demo

This repository contains Azure Bicep Infrastructure as Code (IaC) for deploying a multi-region network infrastructure designed to test latency scenarios comparing global VNet peering vs. cross-region private endpoints.

## 📋 Table of Contents

- [Architecture Overview](#architecture-overview)
- [Prerequisites](#prerequisites)
- [Infrastructure Components](#infrastructure-components)
- [Naming Convention](#naming-convention)
- [Directory Structure](#directory-structure)
- [Deployment Guide](#deployment-guide)
- [Post-Deployment Validation](#post-deployment-validation)
- [Testing Latency Scenarios](#testing-latency-scenarios)
- [Future Enhancements](#future-enhancements)
- [Cleanup](#cleanup)
- [Troubleshooting](#troubleshooting)
- [Known Issues & Solutions](#known-issues--solutions)
- [Deployment Lessons Learned](#deployment-lessons-learned)

---

## 🏗️ Architecture Overview

This infrastructure deploys resources across **three Azure regions**:

- **UK South** (`uksouth`)
- **UK West** (`ukwest`)
- **Sweden Central** (`swedencentral`)

### Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                     Subscription-Level Deployment                    │
├─────────────────────────────────────────────────────────────────────┤
│                                                                       │
│  ┌──────────────────────────────────────────────────────────────┐  │
│  │           Shared Private DNS Zones (UK South RG)              │  │
│  │  • privatelink.blob.core.windows.net                          │  │
│  │  • privatelink.file.core.windows.net                          │  │
│  │  • privatelink.queue.core.windows.net                         │  │
│  │  • privatelink.table.core.windows.net                         │  │
│  │  Linked to all 3 VNets                                        │  │
│  └──────────────────────────────────────────────────────────────┘  │
│                                                                       │
│  ┌─────────────┐      ┌─────────────┐      ┌──────────────────┐   │
│  │  UK South   │      │  UK West    │      │ Sweden Central   │   │
│  │  172.16/16  │      │  172.17/16  │      │  172.18/16       │   │
│  ├─────────────┤      ├─────────────┤      ├──────────────────┤   │
│  │ • VNet      │      │ • VNet      │      │ • VNet           │   │
│  │ • NSGs      │      │ • NSGs      │      │ • NSGs           │   │
│  │ • Subnets:  │      │ • Subnets:  │      │ • Subnets:       │   │
│  │   - Workload│      │   - Workload│      │   - Workload     │   │
│  │   - PE      │      │   - PE      │      │   - PE           │   │
│  │ • Storage   │      │ • Storage   │      │   - Bastion      │   │
│  │ • PE->Blob  │      │ • PE->Blob  │      │ • Storage        │   │
│  └─────────────┘      └─────────────┘      │ • PE->Blob       │   │
│                                             │ • Bastion        │   │
│                                             │ • Windows VM     │   │
│                                             └──────────────────┘   │
└─────────────────────────────────────────────────────────────────────┘
```

### Network Design

| Region           | Address Space  | Workload Subnet | PE Subnet      | Bastion Subnet |
|------------------|----------------|-----------------|----------------|----------------|
| UK South         | 172.16.0.0/16  | 172.16.0.0/24   | 172.16.1.0/24  | N/A            |
| UK West          | 172.17.0.0/16  | 172.17.0.0/24   | 172.17.1.0/24  | N/A            |
| Sweden Central   | 172.18.0.0/16  | 172.18.0.0/24   | 172.18.1.0/24  | 172.18.2.0/27  |

---

## ✅ Prerequisites

### Required Tools

1. **Azure CLI** (v2.50.0 or later)
   ```powershell
   az --version
   ```
   Install: https://learn.microsoft.com/en-us/cli/azure/install-azure-cli

2. **Bicep CLI** (integrated with Azure CLI v2.20.0+)
   ```powershell
   az bicep version
   ```
   Update: `az bicep upgrade`

3. **PowerShell** 7+ (recommended) or Windows PowerShell 5.1

### Azure Permissions

- **Contributor** or **Owner** role at the **Subscription** level
- Permissions to create resource groups and resources
- Ability to register resource providers

### Azure Subscription

- Ensure your subscription is registered for required resource providers:
  ```powershell
  az provider register --namespace Microsoft.Network
  az provider register --namespace Microsoft.Storage
  az provider register --namespace Microsoft.Compute
  ```

### Quota Verification

Verify you have sufficient quota in each region:
- Standard_B2s VM cores (Sweden Central): 2 vCPUs
- Storage accounts: 3 (one per region)
- Virtual networks: 3
- Public IP addresses: 1 (for Bastion in Sweden Central)

Check quota:
```powershell
az vm list-usage --location swedencentral --output table
```

---

## 📦 Infrastructure Components

### Phase 1: Networking Foundation

#### 1. Virtual Networks (3)
- **UK South**: `vnet-peering-demo-demo-uks-001`
- **UK West**: `vnet-peering-demo-demo-ukw-001`
- **Sweden Central**: `vnet-peering-demo-demo-swe-001`

Each VNet includes:
- Workload subnet (`/24`) with NSG
- Private endpoint subnet (`/24`) with NSG
- Bastion subnet (`/27`) - Sweden Central only

#### 2. Network Security Groups (6)
- Baseline security rules
- VNet-to-VNet traffic allowed
- Configured per subnet

#### 3. Private DNS Zones (4)
- `privatelink.blob.core.windows.net`
- `privatelink.file.core.windows.net`
- `privatelink.queue.core.windows.net`
- `privatelink.table.core.windows.net`
- Linked to all 3 VNets for name resolution

#### 4. Azure Bastion (1)
- **Location**: Sweden Central only
- **SKU**: Standard
- **Purpose**: Secure RDP access to Windows VM

### Phase 2: Storage & Compute

#### 5. Storage Accounts (3)
- **SKU**: Standard_LRS
- **Security**:
  - Public network access disabled
  - Shared key access disabled (Entra ID only)
  - TLS 1.2 minimum
  - Private endpoint for blob storage
- **Names**:
  - `stpeeringdemodemouksw001` (UK South)
  - `stpeeringdemodemoukww001` (UK West)
  - `stpeeringdemodeswew001` (Sweden Central)

#### 6. Private Endpoints (3)
- One blob private endpoint per storage account
- Integrated with Private DNS zones
- Located in dedicated PE subnets

#### 7. Windows Virtual Machine (1)
- **Location**: Sweden Central
- **Size**: Standard_B2s (2 vCPU, 4 GB RAM)
- **OS**: Windows Server 2022 Datacenter Azure Edition
- **Authentication**: Password-based (`azhubadmin`)
- **Security Features**:
  - Trusted Launch enabled
  - Secure Boot and vTPM enabled
  - Encryption at host enabled
  - No public IP (Bastion access only)
  - Automatic Windows Updates enabled

---

## 🏷️ Naming Convention

All resources follow **Microsoft Cloud Adoption Framework (CAF)** naming standards:

**Pattern**: `<resource-type>-<workload>-<environment>-<region>-<instance>`

| Resource Type       | Abbreviation | Example                                      |
|---------------------|--------------|----------------------------------------------|
| Resource Group      | `rg`         | `rg-peering-demo-demo-uks-001`               |
| Virtual Network     | `vnet`       | `vnet-peering-demo-demo-uks-001`             |
| Subnet              | `snet`       | `snet-workload`, `snet-private-endpoints`    |
| NSG                 | `nsg`        | `nsg-peering-demo-demo-uks-workload-001`     |
| Storage Account     | `st`         | `stpeeringdemodemouksw001` (no hyphens)      |
| Private Endpoint    | `pe`         | `pe-peering-demo-demo-uks-blob-001`          |
| Virtual Machine     | `vm`         | `vm-peering-demo-demo-swe-001`               |
| Azure Bastion       | `bas`        | `bas-peering-demo-demo-swe-001`              |
| Network Interface   | `nic`        | `vm-peering-demo-demo-swe-001-nic`           |

---

## 📁 Directory Structure

```
bicep/
├── main.bicep                          # Main orchestration template
├── parameters.demo.bicepparam          # Demo environment parameters
├── modules/
│   ├── networking/
│   │   ├── vnet.bicep                 # Virtual Network module
│   │   ├── nsg.bicep                  # Network Security Group module
│   │   ├── privateEndpoint.bicep      # Private Endpoint module
│   │   ├── privateDnsZone.bicep       # Private DNS Zone module
│   │   └── bastion.bicep              # Azure Bastion module
│   ├── storage/
│   │   └── storageAccount.bicep       # Storage Account module
│   └── compute/
│       └── vm.bicep                   # Virtual Machine module
└── regions/
    ├── ukSouth.bicep                  # UK South region orchestration
    ├── ukWest.bicep                   # UK West region orchestration
    └── swedenCentral.bicep            # Sweden Central region orchestration
```

---

## 🚀 Deployment Guide

### Step 1: Clone or Prepare Repository

Ensure you're in the correct directory:
```powershell
cd c:\DevOps\AJG_Demo\bicep
```

### Step 2: Login to Azure

```powershell
az login
```

### Step 3: Set Target Subscription

```powershell
# List subscriptions
az account list --output table

# Set active subscription
az account set --subscription "Your-Subscription-Name-or-ID"

# Verify
az account show
```

### Step 4: Validate the Deployment

**Option A: Using Bicep parameters file (Recommended)**

```powershell
az deployment sub create `
  --location uksouth `
  --template-file main.bicep `
  --parameters parameters.demo.bicepparam `
  --parameters vmAdminPassword='YourSecurePassword123!' `
  --what-if
```

**Option B: Using inline parameters**

```powershell
az deployment sub create `
  --location uksouth `
  --template-file main.bicep `
  --parameters environment=demo `
  --parameters workloadName=peering-demo `
  --parameters vmAdminPassword='YourSecurePassword123!' `
  --what-if
```

> **Note**: Review the `what-if` output to verify resources that will be created.

### Step 5: Deploy the Infrastructure

Remove `--what-if` to execute the deployment:

```powershell
az deployment sub create `
  --name "peering-demo-$(Get-Date -Format 'yyyyMMdd-HHmmss')" `
  --location uksouth `
  --template-file main.bicep `
  --parameters parameters.demo.bicepparam `
  --parameters vmAdminPassword='YourSecurePassword123!'
```

**Deployment Time**: Approximately 15-25 minutes

### Step 6: Monitor Deployment

```powershell
# Watch deployment status
az deployment sub show `
  --name peering-demo-TIMESTAMP `
  --query properties.provisioningState

# View detailed deployment operations
az deployment sub operation list `
  --name peering-demo-TIMESTAMP `
  --output table
```

### Step 7: Retrieve Outputs

```powershell
az deployment sub show `
  --name peering-demo-TIMESTAMP `
  --query properties.outputs
```

**Expected Outputs**:
- Resource group names for each region
- VNet IDs
- Storage account names
- VM name and private IP
- Bastion name

---

## ✔️ Post-Deployment Validation

### 1. Verify Resource Groups

```powershell
az group list --query "[?contains(name, 'peering-demo')]" --output table
```

Expected resource groups:
- `rg-peering-demo-demo-uks-001` (UK South)
- `rg-peering-demo-demo-ukw-001` (UK West)
- `rg-peering-demo-demo-swe-001` (Sweden Central)
- `rg-peering-demo-demo-dns-001` (Private DNS Zones)

### 2. Verify Virtual Networks

```powershell
az network vnet list --output table
```

### 3. Verify Storage Accounts

```powershell
az storage account list --query "[?contains(name, 'peeringdemo')]" --output table
```

Verify:
- Public network access is disabled
- Private endpoints are connected

### 4. Verify Private DNS Zones

```powershell
az network private-dns zone list --resource-group rg-peering-demo-demo-dns-001 --output table
```

Verify VNet links:
```powershell
az network private-dns link vnet list `
  --resource-group rg-peering-demo-demo-dns-001 `
  --zone-name privatelink.blob.core.windows.net `
  --output table
```

### 5. Verify Azure Bastion

```powershell
az network bastion list --output table
```

### 6. Verify Virtual Machine

```powershell
az vm list --resource-group rg-peering-demo-demo-swe-001 --output table
```

Check VM status:
```powershell
az vm get-instance-view `
  --resource-group rg-peering-demo-demo-swe-001 `
  --name vm-peering-demo-demo-swe-001 `
  --query instanceView.statuses[1]
```

---

## 🧪 Testing Latency Scenarios

### Access the Windows VM via Bastion

1. Navigate to Azure Portal
2. Go to the Sweden Central resource group: `rg-peering-demo-demo-swe-001`
3. Select the VM: `vm-peering-demo-demo-swe-001`
4. Click **Connect** → **Bastion**
5. Enter credentials:
   - **Username**: `azhubadmin`
   - **Password**: (password you specified during deployment)

### Test 1: Private Endpoint Connectivity

From the VM, test connectivity to storage accounts via private endpoints:

```powershell
# Test DNS resolution (should resolve to private IP)
nslookup stpeeringdemodemouksw001.blob.core.windows.net
nslookup stpeeringdemodemoukww001.blob.core.windows.net
nslookup stpeeringdemodeswew001.blob.core.windows.net

# Test network connectivity
Test-NetConnection stpeeringdemodemouksw001.blob.core.windows.net -Port 443
Test-NetConnection stpeeringdemodemoukww001.blob.core.windows.net -Port 443
Test-NetConnection stpeeringdemodeswew001.blob.core.windows.net -Port 443
```

### Test 2: Latency Measurement

Measure latency to each storage account:

```powershell
# Install PSPing (optional, for more detailed metrics)
# Download from: https://learn.microsoft.com/en-us/sysinternals/downloads/psping

# Basic latency test with Test-Connection
Test-Connection stpeeringdemodemouksw001.blob.core.windows.net -Count 10
Test-Connection stpeeringdemodemoukww001.blob.core.windows.net -Count 10
Test-Connection stpeeringdemodeswew001.blob.core.windows.net -Count 10

# Using PSPing for TCP latency (after download)
.\psping.exe stpeeringdemodemouksw001.blob.core.windows.net:443 -n 100
.\psping.exe stpeeringdemodemoukww001.blob.core.windows.net:443 -n 100
.\psping.exe stpeeringdemodeswew001.blob.core.windows.net:443 -n 100
```

### Test 3: Data Transfer Speed

```powershell
# Install Azure Storage Explorer or use Azure PowerShell module
Install-Module -Name Az.Storage -Force

# Upload/download test files to measure throughput
# (Requires proper RBAC role assignment to storage accounts)
```

---

## 🔮 Future Enhancements

### Phase 3: VNet Peering (Not Yet Implemented)

To compare latency with global VNet peering:

1. **Create VNet Peering Connections**:
   - UK South ↔ UK West
   - UK South ↔ Sweden Central
   - UK West ↔ Sweden Central

2. **Update NSG Rules** to allow cross-VNet traffic

3. **Deploy Test Resources** in each region's workload subnet

4. **Run Comparative Tests**:
   - Private Endpoint latency
   - VNet Peering latency
   - Internet egress costs
   - Bandwidth throughput

### Additional Enhancements

- **Azure Monitor**: Add Log Analytics workspace for centralized logging
- **Network Watcher**: Enable Connection Monitor for latency tracking
- **Azure Policy**: Enforce compliance and tagging
- **Key Vault**: Store VM credentials securely
- **Application Insights**: Monitor application performance
- **Automation**: Create PowerShell/CLI scripts for automated testing

---

## 🧹 Cleanup

### Option 1: Delete Individual Resource Groups

```powershell
# Delete all resource groups created by this deployment
$resourceGroups = @(
  'rg-peering-demo-demo-uks-001',
  'rg-peering-demo-demo-ukw-001',
  'rg-peering-demo-demo-swe-001',
  'rg-peering-demo-demo-dns-001'
)

foreach ($rg in $resourceGroups) {
  az group delete --name $rg --yes --no-wait
}
```

### Option 2: Delete with Confirmation

```powershell
az group list --query "[?contains(name, 'peering-demo')].[name]" --output tsv | ForEach-Object {
  az group delete --name $_ --yes
}
```

### Verify Cleanup

```powershell
az group list --query "[?contains(name, 'peering-demo')]" --output table
```

> **Warning**: Resource deletion is **irreversible**. Ensure you have backed up any important data.

---

## 🔧 Troubleshooting

### Issue: Deployment Fails with "QuotaExceeded"

**Solution**: Request quota increase or choose a different region
```powershell
az vm list-usage --location swedencentral --output table
```

### Issue: "Invalid Template" Error

**Solution**: Validate Bicep syntax
```powershell
az bicep build --file main.bicep
```

### Issue: VM Password Complexity Error

**Solution**: Ensure password meets Azure requirements:
- 12-123 characters
- Contains uppercase, lowercase, number, and special character
- Example: `P@ssw0rd123!Secure`

### Issue: Private Endpoint DNS Not Resolving

**Solution**: Verify Private DNS Zone VNet links
```powershell
az network private-dns link vnet list `
  --resource-group rg-peering-demo-demo-dns-001 `
  --zone-name privatelink.blob.core.windows.net
```

### Issue: Cannot Connect to VM via Bastion

**Solution**: 
1. Verify Bastion deployment status
2. Check VM is running
3. Verify subnet configuration (AzureBastionSubnet must be `/27` or larger)
4. Check NSG rules on Bastion subnet

### Issue: Storage Account Access Denied

**Solution**: Assign proper RBAC roles
```powershell
# Assign Storage Blob Data Contributor role to yourself
az role assignment create `
  --role "Storage Blob Data Contributor" `
  --assignee your-user@domain.com `
  --scope /subscriptions/SUB-ID/resourceGroups/rg-peering-demo-demo-uks-001/providers/Microsoft.Storage/storageAccounts/stpeeringdemodemouksw001
```

### Enable Diagnostic Logging

```powershell
# For storage accounts
az monitor diagnostic-settings create `
  --name storage-diagnostics `
  --resource /subscriptions/SUB-ID/resourceGroups/RG-NAME/providers/Microsoft.Storage/storageAccounts/STORAGE-NAME `
  --logs '[{"category": "StorageRead", "enabled": true}, {"category": "StorageWrite", "enabled": true}]'
```

---

## 📚 Additional Resources

- [Azure Bicep Documentation](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/)
- [Azure Naming Conventions (CAF)](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/azure-best-practices/resource-naming)
- [Azure Private Endpoints](https://learn.microsoft.com/en-us/azure/private-link/private-endpoint-overview)
- [Azure Bastion](https://learn.microsoft.com/en-us/azure/bastion/bastion-overview)
- [VNet Peering](https://learn.microsoft.com/en-us/azure/virtual-network/virtual-network-peering-overview)
- [Network Security Best Practices](https://learn.microsoft.com/en-us/azure/security/fundamentals/network-best-practices)

---

## � Known Issues & Solutions

### VNet Link Dependency Failures

**Issue**: Private DNS Zone VNet links attempted to deploy before VNets were created, causing deployment failures.

**Solution**: Created dedicated `vnetLink.bicep` module with explicit `dependsOn` declarations ensuring VNets are fully deployed before links are created.

**Files Modified**:
- Created: `modules/networking/vnetLink.bicep`
- Updated: `main.bicep` (lines 187-228) - replaced privateDnsZone module calls with vnetLink module calls

### VM SKU Availability

**Issue**: Standard_B2s VM SKU commonly encounters quota limitations or regional unavailability.

**Error Messages**:
- "Operation could not be completed as it results in exceeding approved quota"
- "The requested VM size Standard_B2s is not available in the current region"

**Solutions**:
1. Check SKU availability: `az vm list-skus --location swedencentral --size Standard_D --output table`
2. Use alternative D-series SKUs: Standard_D2ads_v5, Standard_D2s_v3
3. Update `parameters.demo.bicepparam` line 19 with chosen SKU

**Current Configuration**: Standard_B2s (set for testing SKU contention feedback)

### Subscription Feature Limitations

**Issue**: `'Microsoft.Compute/EncryptionAtHost' feature is not enabled for this subscription`

**Solution**: Removed `encryptionAtHost: true` from VM security profile while maintaining Trusted Launch, Secure Boot, and vTPM features.

**File Modified**: `modules/compute/vm.bicep` (line ~108 removed)

### Windows Computer Name Length

**Issue**: Windows VM computer names cannot exceed 15 characters.

**Error**: "Windows computer name cannot be more than 15 characters long"

**Solution**: Shortened VM naming convention from `vm-${workloadName}-${environment}-${regionCode}-001` to `vm-${regionCode}-001`

**File Modified**: `regions/swedenCentral.bicep` line 67

**Example**: `vm-swe-001` (10 characters) instead of `vm-peering-demo-demo-swe-001` (29 characters)

---

## 📖 Deployment Lessons Learned

### Dependency Management

**Lesson**: Bicep module reuse for resource updates can create unexpected dependency conflicts.

**Best Practice**: Create dedicated modules for specific operations (e.g., vnetLink.bicep for linking existing DNS zones to VNets) rather than reusing creation modules.

### Resource Deletion Timing

**Lesson**: Complex resources (VMs with Bastion, NICs, disks) take 5-10+ minutes to fully delete.

**Best Practice**: 
- Use `--no-wait` flag for deletions: `az group delete --name <rg> --yes --no-wait`
- Wait 3-5 minutes before checking deletion status
- Verify with: `az group exists --name <rg>`

### VM Sizing Strategy

**Lesson**: B-series VMs are low-cost but commonly hit quota limits in shared subscriptions.

**Best Practice**:
- Use D-series (Standard_D2ads_v5) for production or shared environments
- Use B-series (Standard_B2s) for personal dev environments with confirmed quota
- Always check SKU availability before deployment: `az vm list-skus --location <region>`

### Deployment Monitoring

**Lesson**: Subscription-level deployments take 15-25 minutes for full completion.

**Best Practice**:
- Use `--no-wait` flag to start deployment asynchronously
- Monitor with: `az deployment sub show --name <deployment-name>`
- Check specific failures: `az deployment operation sub list --name <deployment-name> --query "[?properties.provisioningState=='Failed']"`

### Private DNS Zone VNet Links

**Lesson**: VNet links must be created AFTER both the DNS zone AND the VNet exist.

**Best Practice**:
- Use explicit `dependsOn` arrays in Bicep
- Separate VNet link deployment into dedicated module calls
- Verify link creation: `az network private-dns link vnet list --resource-group <dns-rg> --zone-name <zone>`

---

## 📝 Notes

- **Security**: This deployment follows Azure security best practices including:
  - Disabled public network access for storage
  - Private endpoints for PaaS services
  - Entra ID authentication (shared key disabled)
  - TLS 1.2 minimum
  - Trusted Launch for VMs (Secure Boot + vTPM)
  - Network isolation via NSGs

- **Cost Management**: Estimate monthly costs using [Azure Pricing Calculator](https://azure.microsoft.com/en-us/pricing/calculator/)
  - Bastion Standard: ~$140/month
  - VM Standard_B2s: ~$30-40/month (Standard_D2ads_v5: ~$70-80/month)
  - Storage Accounts (LRS): Minimal (pay per usage)
  - VNets: Free (bandwidth charges apply)

- **Modularity**: All modules are reusable and parameterized for easy extension to additional regions or environments

- **Testing Status**: Infrastructure successfully deployed with 42 resources across 4 resource groups. All dependency issues resolved and validated.

---

## 🤝 Contributing

This infrastructure is designed for demonstration and testing purposes. Contributions and suggestions are welcome!

---

## 📄 License

This project is licensed under the MIT License.

---

**Deployment Date**: January 2026  
**Last Tested**: January 30, 2026  
**Maintained By**: Infrastructure Team  
**Contact**: [Your contact information]
