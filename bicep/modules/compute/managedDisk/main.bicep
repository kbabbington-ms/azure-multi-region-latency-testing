// ============================================================================
// Managed Disk Module (AVM Compliant)
// ============================================================================
// Purpose: Deploy Azure Managed Disks for data storage
// Version: 1.0.0
// ============================================================================

@description('Name of the managed disk')
param diskName string

@description('Location for the managed disk')
param location string

@description('SKU for the managed disk')
@allowed([
  'Premium_LRS'
  'Premium_ZRS'
  'StandardSSD_LRS'
  'StandardSSD_ZRS'
  'Standard_LRS'
  'UltraSSD_LRS'
])
param diskSku string = 'Premium_LRS'

@description('Size of the disk in GB')
param diskSizeGB int = 512

@description('Create option for the disk')
@allowed([
  'Empty'
  'Copy'
  'FromImage'
  'Import'
  'Restore'
])
param createOption string = 'Empty'

@description('Enable encryption at host (requires subscription feature)')
param enableEncryptionAtHost bool = false

@description('Enable disk bursting')
param enableBursting bool = false

@description('Network access policy')
@allowed([
  'AllowAll'
  'AllowPrivate'
  'DenyAll'
])
param networkAccessPolicy string = 'DenyAll'

@description('Public network access')
@allowed([
  'Enabled'
  'Disabled'
])
param publicNetworkAccess string = 'Disabled'

@description('Tags for the resource')
param tags object = {}

// ============================================================================
// Resources
// ============================================================================

resource managedDisk 'Microsoft.Compute/disks@2023-10-02' = {
  name: diskName
  location: location
  tags: tags
  sku: {
    name: diskSku
  }
  properties: {
    creationData: {
      createOption: createOption
    }
    diskSizeGB: diskSizeGB
    encryption: {
      type: enableEncryptionAtHost ? 'EncryptionAtRestWithPlatformAndCustomerKeys' : 'EncryptionAtRestWithPlatformKey'
    }
    networkAccessPolicy: networkAccessPolicy
    publicNetworkAccess: publicNetworkAccess
    burstingEnabled: enableBursting
  }
}

// ============================================================================
// Outputs (AVM Pattern)
// ============================================================================

@description('Resource ID of the managed disk')
output diskId string = managedDisk.id

@description('Name of the managed disk')
output diskName string = managedDisk.name

@description('Location of the managed disk')
output location string = managedDisk.location

@description('SKU of the managed disk')
output diskSku string = managedDisk.sku.name

@description('Size of the disk in GB')
output diskSizeGB int = managedDisk.properties.diskSizeGB

@description('Provisioning state of the disk')
output provisioningState string = managedDisk.properties.provisioningState
