# Azure Multi-Region Latency Testing Infrastructure

Infrastructure as Code (IaC) solution for deploying a multi-region Azure environment to test latency scenarios between global VNet peering and cross-region private endpoints.

## 🏗️ Architecture

- **3 Azure Regions**: UK South, UK West, Sweden Central
- **Virtual Networks**: One per region with unique address spaces (172.16/16, 172.17/16, 172.18/16)
- **Virtual Machine**: Sweden Central (configurable SKU)
- **3 Storage Accounts** with Private Endpoints
- **Azure Bastion** for secure VM access
- **Shared Private DNS** infrastructure across all regions

## 📋 Framework Compliance

✅ **Azure Cloud Adoption Framework (CAF)** - Naming conventions, resource organization  
✅ **Security Best Practices** - Zero public endpoints, private connectivity  
✅ **Modular Design** - Reusable Bicep modules  
✅ **Infrastructure as Code** - Complete automation, no manual steps

## 🚀 Quick Start

### Prerequisites
- Azure CLI 2.50.0 or later
- Bicep CLI 0.20+ (`az bicep install`)
- Azure subscription with Contributor/Owner role
- PowerShell 7+ or Windows PowerShell 5.1

### Deploy Infrastructure

```powershell
# Clone repository
git clone https://github.com/kbabbington-ms/azure-multi-region-latency-testing.git
cd azure-multi-region-latency-testing/bicep

# Login to Azure
az login

# Check VM SKU availability (optional but recommended)
.\Check-VMSkuAvailability.ps1

# Deploy infrastructure
az deployment sub create \
  --name peering-demo \
  --location uksouth \
  --template-file main.bicep \
  --parameters parameters.demo.bicepparam
```

### Expected Deployment Time
15-25 minutes for complete infrastructure deployment

## 📚 Documentation

- **[Main Documentation](bicep/docs/README.md)** - Complete deployment guide with architecture details
- **[Quick Start Guide](bicep/docs/QUICKSTART.md)** - Fast reference for common commands
- **[Deployment Checklist](bicep/docs/CHECKLIST.md)** - Pre and post-deployment validation
- **[Deployment Summary](bicep/docs/DEPLOYMENT_SUMMARY.md)** - Infrastructure inventory and resource details
- **[File Structure](bicep/docs/FILE_STRUCTURE.md)** - Repository organization

## 🔐 Security Features

- **Zero Public Endpoints** - All resources accessible via private connectivity only
- **Private Endpoints** - Storage accounts secured with VNet integration
- **Azure Bastion** - Secure RDP/SSH access without public IPs
- **Network Isolation** - NSGs with baseline security rules
- **Disk Encryption** - Trusted Launch VMs with Secure Boot and vTPM
- **TLS 1.2+** - Enforced encryption in transit

## 📦 Project Structure

```
azure-multi-region-latency-testing/
├── bicep/
│   ├── main.bicep                      # Main orchestration template
│   ├── parameters.demo.bicepparam      # Demo environment parameters
│   ├── Check-VMSkuAvailability.ps1     # VM SKU validation script
│   ├── modules/                        # Reusable Bicep modules
│   │   ├── networking/                 # VNets, NSGs, DNS, Bastion
│   │   ├── storage/                    # Storage accounts
│   │   └── compute/                    # Virtual machines
│   ├── regions/                        # Region-specific deployments
│   │   ├── ukSouth.bicep
│   │   ├── ukWest.bicep
│   │   └── swedenCentral.bicep
│   └── docs/                           # Comprehensive documentation
└── README.md                           # This file
```

## 🎯 Use Cases

1. **Latency Testing** - Compare network performance between VNet peering and private endpoints
2. **Multi-Region Deployment** - Test application behavior across geographic regions
3. **Private Endpoint Validation** - Verify secure storage access patterns
4. **Network Architecture** - Reference implementation for hub-spoke topology
5. **Bicep Learning** - Study modular IaC design patterns

## 💰 Cost Estimate

Approximate monthly costs for demo environment:
- Virtual Machine (Standard_B2s): ~$30-60/month
- Azure Bastion (Standard): ~$140/month
- Storage Accounts (3x Standard_LRS): ~$10-15/month
- Virtual Networks: Free (bandwidth charges apply)
- **Total: ~$180-215/month**

💡 **Cost Tip**: Delete resources when not in use with `az group delete` commands

## 🔧 Deployment Variations

### Different VM SKU
Update `parameters.demo.bicepparam` line 19:
```bicep
param vmSize = 'Standard_D2ads_v5'  // Or any available SKU
```

### Disable VM or Bastion
Update `parameters.demo.bicepparam`:
```bicep
param deployVM = false       // Skip VM deployment
param deployBastion = false  // Skip Bastion deployment
```

### Different Regions
Modify region deployment flags in `parameters.demo.bicepparam`:
```bicep
param deployUKSouth = true
param deployUKWest = true
param deploySwedenCentral = false  // Disable a region
```

## 🛠️ Troubleshooting

### VM SKU Not Available
```powershell
# Check available SKUs in target region
az vm list-skus --location swedencentral --size Standard_D --output table
```

### Quota Exceeded
Request quota increase via Azure Portal → Subscriptions → Usage + quotas

### Deployment Errors
```powershell
# View deployment details
az deployment sub show --name peering-demo

# Check specific operation failures
az deployment operation sub list --name peering-demo \
  --query "[?properties.provisioningState=='Failed']"
```

## 🧹 Cleanup

To delete all deployed resources:

```powershell
# Delete all resource groups
az group delete --name rg-peering-demo-demo-dns-001 --yes --no-wait
az group delete --name rg-peering-demo-demo-uks-001 --yes --no-wait
az group delete --name rg-peering-demo-demo-ukw-001 --yes --no-wait
az group delete --name rg-peering-demo-demo-swe-001 --yes --no-wait
```

⏱️ Deletion takes 5-10 minutes to complete

## 🔄 Known Issues & Solutions

### Issue: VNet Link Dependency Failures
**Solution**: Fixed with dedicated `vnetLink.bicep` module ensuring VNets exist before links are created

### Issue: Windows VM Name Too Long
**Solution**: VM names shortened to 15 characters (e.g., `vm-swe-001`)

### Issue: EncryptionAtHost Not Enabled
**Solution**: Removed from security profile; maintained Trusted Launch with Secure Boot and vTPM

See [README.md](bicep/docs/README.md) for detailed solutions

## 🤝 Contributing

Contributions welcome! Areas for enhancement:
- VNet peering implementation (currently prepared but not deployed)
- Additional testing scenarios and scripts
- Cost optimization recommendations
- Additional Azure regions

## 📄 License

MIT License - See LICENSE file for details

## 🔗 Resources

- [Azure Bicep Documentation](https://learn.microsoft.com/azure/azure-resource-manager/bicep/)
- [Azure Cloud Adoption Framework](https://learn.microsoft.com/azure/cloud-adoption-framework/)
- [Azure Private Link](https://learn.microsoft.com/azure/private-link/)
- [Azure Bastion](https://learn.microsoft.com/azure/bastion/)

---

**Created**: January 2026  
**Last Updated**: January 30, 2026  
**Status**: ✅ Tested and Validated
