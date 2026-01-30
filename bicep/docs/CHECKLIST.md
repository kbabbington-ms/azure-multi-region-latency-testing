# Deployment Checklist

Use this checklist to ensure successful deployment.

## Pre-Deployment

### Environment Setup
- [ ] Azure CLI version 2.50.0 or later installed
- [ ] Bicep CLI installed and updated (`az bicep upgrade`)
- [ ] PowerShell 7+ or Windows PowerShell 5.1 available
- [ ] Git repository cloned or files downloaded

### Azure Authentication
- [ ] Logged into Azure (`az login`)
- [ ] Correct subscription selected (`az account show`)
- [ ] Contributor or Owner role confirmed
- [ ] Multi-factor authentication completed (if required)

### Resource Providers
- [ ] Microsoft.Network registered
- [ ] Microsoft.Storage registered
- [ ] Microsoft.Compute registered

Verify with:
```powershell
az provider show --namespace Microsoft.Network --query "registrationState"
az provider show --namespace Microsoft.Storage --query "registrationState"
az provider show --namespace Microsoft.Compute --query "registrationState"
```

### Quota Verification
- [ ] UK South region quota checked
- [ ] UK West region quota checked
- [ ] Sweden Central region quota checked
- [ ] VM quota available (2 vCPUs minimum)
  - [ ] Standard_B2s available (may have quota limits in shared subscriptions)
  - [ ] Standard_D2ads_v5 available (recommended alternative)
- [ ] Public IP quota available (1 for Bastion)
- [ ] EncryptionAtHost feature enabled (optional - check if needed)

Check with:
```powershell
az vm list-usage --location uksouth --output table
az vm list-usage --location ukwest --output table
az vm list-usage --location swedencentral --output table

# Check specific SKU availability
az vm list-skus --location swedencentral --size Standard_D --output table
az vm list-skus --location swedencentral --size Standard_B --output table

# Check EncryptionAtHost feature (optional)
az feature show --namespace Microsoft.Compute --name EncryptionAtHost
```

### Configuration Review
- [ ] VM admin password prepared (12+ chars, complexity requirements)
- [ ] Parameter file reviewed (parameters.demo.bicepparam)
- [ ] Naming convention confirmed
- [ ] Address spaces verified (no conflicts with existing networks)
- [ ] Tags customized (optional)

## Deployment

### Pre-Flight Validation
- [ ] Navigate to bicep directory (`cd c:\DevOps\AJG_Demo\bicep`)
- [ ] Bicep syntax validated (`az bicep build --file main.bicep`)
- [ ] What-if deployment executed successfully
- [ ] What-if output reviewed for unexpected changes

### Execution
- [ ] Deployment command prepared with secure password
- [ ] Deployment name includes timestamp for tracking
- [ ] Deployment initiated
- [ ] Deployment progress monitored

### Monitoring
- [ ] Initial deployment status checked (provisioningState)
- [ ] No errors in deployment operations
- [ ] All resource groups created
- [ ] DNS zone resource group created

## Post-Deployment

### Resource Validation
- [ ] 4 resource groups exist
  - [ ] rg-peering-demo-demo-uks-001
  - [ ] rg-peering-demo-demo-ukw-001
  - [ ] rg-peering-demo-demo-swe-001
  - [ ] rg-peering-demo-demo-dns-001

- [ ] 3 Virtual Networks created
  - [ ] UK South VNet (172.16.0.0/16)
  - [ ] UK West VNet (172.17.0.0/16)
  - [ ] Sweden Central VNet (172.18.0.0/16)

- [ ] 6 Subnets per VNet (except Sweden has 3)
  - [ ] Workload subnets (/24)
  - [ ] Private endpoint subnets (/24)
  - [ ] Bastion subnet (/27) in Sweden only

- [ ] 6 Network Security Groups
  - [ ] 2 per region (workload + PE)

- [ ] 4 Private DNS Zones
  - [ ] privatelink.blob.core.windows.net
  - [ ] privatelink.file.core.windows.net
  - [ ] privatelink.queue.core.windows.net
  - [ ] privatelink.table.core.windows.net

- [ ] VNet Links (12 total)
  - [ ] 4 zones × 3 VNets = 12 links

- [ ] 3 Storage Accounts
  - [ ] UK South storage
  - [ ] UK West storage
  - [ ] Sweden Central storage

- [ ] Storage Security Verified
  - [ ] Public network access disabled on all
  - [ ] Shared key access disabled on all
  - [ ] TLS 1.2 minimum enforced

- [ ] 3 Private Endpoints (blob)
  - [ ] UK South PE
  - [ ] UK West PE
  - [ ] Sweden Central PE

- [ ] Azure Bastion (Sweden)
  - [ ] Bastion host created
  - [ ] Public IP assigned
  - [ ] Standard SKU confirmed

- [ ] Windows VM (Sweden)
  - [ ] VM created
  - [ ] Running state
  - [ ] No public IP assigned
  - [ ] Network interface attached
  - [ ] Trusted Launch enabled

### Connectivity Testing
- [ ] Access VM via Azure Bastion successful
- [ ] VM credentials working
- [ ] RDP session established

### DNS Resolution Testing (from VM)
- [ ] UK South storage resolves to private IP
- [ ] UK West storage resolves to private IP
- [ ] Sweden storage resolves to private IP

Test with:
```powershell
nslookup stpeeringdemodemouksw001.blob.core.windows.net
nslookup stpeeringdemodemoukww001.blob.core.windows.net
nslookup stpeeringdemodeswew001.blob.core.windows.net
```

### Network Connectivity Testing (from VM)
- [ ] Can connect to UK South storage on port 443
- [ ] Can connect to UK West storage on port 443
- [ ] Can connect to Sweden storage on port 443

Test with:
```powershell
Test-NetConnection stpeeringdemodemouksw001.blob.core.windows.net -Port 443
Test-NetConnection stpeeringdemodemoukww001.blob.core.windows.net -Port 443
Test-NetConnection stpeeringdemodeswew001.blob.core.windows.net -Port 443
```

### Output Verification
- [ ] Deployment outputs retrieved
- [ ] Resource group names captured
- [ ] VNet IDs captured
- [ ] Storage account names captured
- [ ] VM name and private IP captured
- [ ] Bastion name captured

## Documentation

- [ ] Deployment timestamp recorded
- [ ] Deployment name saved for future reference
- [ ] Resource group names documented
- [ ] VM credentials stored securely (password manager)
- [ ] Any customizations documented
- [ ] Testing results recorded

## Cost Management

- [ ] Azure Cost Management reviewed
- [ ] Budget alerts configured (optional)
- [ ] Estimated monthly cost calculated
- [ ] Auto-shutdown configured for VM (optional)

## Security Review

- [ ] No public IPs on resources (except Bastion)
- [ ] NSG rules reviewed
- [ ] Storage account firewall verified
- [ ] Private endpoints functional
- [ ] VM encryption verified
- [ ] Secure Boot enabled on VM
- [ ] vTPM enabled on VM

## Operational Readiness

- [ ] Access method to VM confirmed (Bastion)
- [ ] Monitoring plan in place (optional)
- [ ] Backup strategy considered (optional)
- [ ] Disaster recovery plan considered (optional)

## Issues Encountered

Document any issues and resolutions:

| Issue | Resolution | Date | Reference |
|-------|-----------|------|-----------|
| VNet link dependency failures | Created dedicated vnetLink.bicep module with explicit dependsOn | Jan 30, 2026 | See README.md - Known Issues |
| Standard_B2s quota exceeded | Changed to Standard_D2ads_v5 SKU | Jan 30, 2026 | parameters.demo.bicepparam line 19 |
| EncryptionAtHost not enabled | Removed from VM security profile | Jan 30, 2026 | modules/compute/vm.bicep |
| Windows VM name > 15 chars | Shortened to vm-${regionCode}-001 | Jan 30, 2026 | regions/swedenCentral.bicep line 67 |

## Tested Configurations

**Successfully Tested**:
- ✅ Multi-region deployment (UK South, UK West, Sweden Central)
- ✅ Private DNS zones with VNet links (dependency fix implemented)
- ✅ Azure Bastion deployment
- ✅ Windows VM deployment (vm-swe-001)
- ✅ Private endpoints for storage accounts
- ✅ NSG and subnet configurations

**Current Parameter Settings**:
- VM SKU: Standard_B2s (testing quota feedback)
- Alternative tested: Standard_D2ads_v5 (recommended for production)
- Deployment scope: Subscription-level
- Total resources: 42

## Sign-Off

- **Deployed By**: _________________________
- **Date**: _________________________
- **Deployment Name**: _________________________
- **Subscription ID**: _________________________
- **Sign-Off**: _________________________

## Next Steps

- [ ] Run latency tests
- [ ] Plan VNet peering phase
- [ ] Configure monitoring (if required)
- [ ] Consider switching to Standard_D2ads_v5 for production environments
- [ ] Document test results
- [ ] Share access with team members (if required)

---

**Notes**:
- Save this checklist for each deployment
- Update with environment-specific information
- Use for production readiness reviews
