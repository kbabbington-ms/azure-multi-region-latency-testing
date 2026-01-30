# Quick Start Guide

This is a quick reference for deploying the multi-region infrastructure.

## Prerequisites Checklist

- [ ] Azure CLI installed (`az --version`)
- [ ] Bicep CLI installed (`az bicep version`)
- [ ] Logged into Azure (`az login`)
- [ ] Subscription selected (`az account set --subscription "name"`)
- [ ] Contributor/Owner permissions on subscription
- [ ] Resource providers registered (Network, Storage, Compute)

## Deployment Commands

### 1. Navigate to bicep directory
```powershell
cd c:\DevOps\AJG_Demo\bicep
```

### 2. Validate deployment (what-if)
```powershell
az deployment sub create `
  --location uksouth `
  --template-file main.bicep `
  --parameters parameters.demo.bicepparam `
  --parameters vmAdminPassword='YourSecureP@ssw0rd123!' `
  --what-if
```

### 3. Deploy infrastructure
```powershell
az deployment sub create `
  --name "peering-demo-$(Get-Date -Format 'yyyyMMdd-HHmmss')" `
  --location uksouth `
  --template-file main.bicep `
  --parameters parameters.demo.bicepparam `
  --parameters vmAdminPassword='YourSecureP@ssw0rd123!'
```

### 4. Monitor deployment
```powershell
# Replace TIMESTAMP with your deployment name timestamp
az deployment sub show --name peering-demo-TIMESTAMP --query properties.provisioningState
```

### 5. Get outputs
```powershell
az deployment sub show --name peering-demo-TIMESTAMP --query properties.outputs
```

## Quick Validation

```powershell
# List all created resource groups
az group list --query "[?contains(name, 'peering-demo')]" --output table

# List all VNets
az network vnet list --output table

# List storage accounts
az storage account list --query "[?contains(name, 'peeringdemo')]" --output table

# Check VM status
az vm list --resource-group rg-peering-demo-demo-swe-001 --output table
```

## Access VM via Bastion

1. Open Azure Portal
2. Navigate to `rg-peering-demo-demo-swe-001` resource group
3. Select VM `vm-peering-demo-demo-swe-001`
4. Click **Connect** → **Bastion**
5. Enter credentials:
   - Username: `azhubadmin`
   - Password: (your deployment password)

## Quick Cleanup

```powershell
# Delete all resource groups
$rgs = @(
  'rg-peering-demo-demo-uks-001',
  'rg-peering-demo-demo-ukw-001',
  'rg-peering-demo-demo-swe-001',
  'rg-peering-demo-demo-dns-001'
)

foreach ($rg in $rgs) {
  az group delete --name $rg --yes --no-wait
}
```

## Estimated Deployment Time

- **Total**: 15-25 minutes
- **Phase 1** (Networking): 5-8 minutes
- **Phase 2** (Bastion): 5-10 minutes
- **Phase 3** (Storage/VM): 5-7 minutes

## Common Issues

| Issue | Solution |
|-------|----------|
| Quota exceeded | Request quota increase or change region |
| Invalid template | Run `az bicep build --file main.bicep` |
| Password complexity | Use 12+ chars with upper, lower, number, special |
| DNS not resolving | Check Private DNS Zone VNet links |

## Next Steps

After deployment:
1. Verify all resources in Azure Portal
2. Test VM connectivity via Bastion
3. Run latency tests (see README.md)
4. Plan VNet peering implementation

For detailed information, see [README.md](README.md)
