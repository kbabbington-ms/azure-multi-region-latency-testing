# Managed Disk Module

## Overview
This module deploys an Azure Managed Disk for use as a data disk attached to virtual machines.

## AVM Compliance
✅ Standard parameter naming  
✅ Comprehensive outputs  
✅ Encryption support  
✅ Tags parameter  
✅ Latest API version (2023-10-02)

## Parameters

| Parameter | Type | Default | Description |
|-----------|------|---------|-------------|
| diskName | string | - | Name of the managed disk |
| location | string | - | Azure region |
| diskSku | string | Premium_LRS | SKU: Premium_LRS, StandardSSD_LRS, Standard_LRS |
| diskSizeGB | int | 512 | Size in GB |
| createOption | string | Empty | Create option: Empty, Copy, FromImage |
| networkAccessPolicy | string | DenyAll | Network access policy |
| publicNetworkAccess | string | Disabled | Public network access |
| tags | object | {} | Resource tags |

## Outputs

| Output | Type | Description |
|--------|------|-------------|
| diskId | string | Resource ID of the disk |
| diskName | string | Name of the disk |
| diskSku | string | SKU of the disk |

## Example Usage

```bicep
module dataDisk 'modules/compute/managedDisk/main.bicep' = {
  name: 'deploy-data-disk'
  params: {
    diskName: 'disk-vm-data-001'
    location: 'uksouth'
    diskSku: 'Premium_LRS'
    diskSizeGB: 512
    tags: {
      environment: 'demo'
      workload: 'peering-demo'
    }
  }
}
```

## Security Features
- ✅ Public network access disabled by default
- ✅ Network access policy set to DenyAll
- ✅ Encryption at rest with platform keys
- ✅ Optional encryption at host (requires subscription feature)

## Version
1.0.0 - Initial release
