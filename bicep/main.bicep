// Main Orchestration Template - Multi-Region Azure Infrastructure
targetScope = 'subscription'

// ===== Parameters =====

@description('The environment name (e.g., demo, dev, test, prod)')
param environment string = 'demo'

@description('The workload/project name')
param workloadName string = 'peering-demo'

@description('Deploy UK South region')
param deployUKSouth bool = true

@description('Deploy UK West region')
param deployUKWest bool = true

@description('Deploy Sweden Central region')
param deploySwedenCentral bool = true

@description('Deploy Azure Bastion')
param deployBastion bool = true

@description('Bastion SKU')
@allowed([
  'Basic'
  'Standard'
])
param bastionSku string = 'Basic'

// UK West VM Parameters
@description('Deploy Windows VM in UK West')
param deployVMUkWest bool = true

@description('UK West VM size')
param vmSizeUkWest string = 'Standard_D4s_v5'

@description('UK West Windows OS version')
@allowed([
  '2019-Datacenter'
  '2022-Datacenter'
  '2022-datacenter-azure-edition'
  '2025-datacenter-azure-edition'
])
param windowsOSVersionUkWest string = '2025-datacenter-azure-edition'

@description('UK West OS Disk SKU')
param osDiskSkuUkWest string = 'Premium_LRS'

@description('UK West OS Disk Size GB')
param osDiskSizeGBUkWest int = 128

@description('Deploy data disk for UK West VM')
param deployDataDiskUkWest bool = true

@description('UK West data disk size in GB')
param dataDiskSizeGBUkWest int = 512

@description('UK West data disk SKU')
param dataDiskSkuUkWest string = 'Premium_LRS'

// Sweden VM Parameters
@description('Deploy Windows VM in Sweden Central')
param deployVMSweden bool = true

@description('Sweden VM size')
param vmSizeSweden string = 'Standard_B2s'

@description('Sweden Windows OS version')
@allowed([
  '2019-Datacenter'
  '2022-Datacenter'
  '2022-datacenter-azure-edition'
])
param windowsOSVersionSweden string = '2022-datacenter-azure-edition'

@description('Sweden OS Disk SKU')
param osDiskSkuSweden string = 'StandardSSD_LRS'

@description('Sweden OS Disk Size GB')
param osDiskSizeGBSweden int = 128

// Shared VM Parameters
@description('VM admin username')
param vmAdminUsername string = 'azhubadmin'

@description('VM admin password')
@secure()
param vmAdminPassword string

@description('Storage account SKU')
@allowed([
  'Standard_LRS'
  'Standard_GRS'
  'Standard_RAGRS'
  'Standard_ZRS'
  'Premium_LRS'
])
param storageAccountSku string = 'Standard_LRS'

@description('UK South VNet address prefix')
param ukSouthVNetPrefix string = '172.16.0.0/16'

@description('UK West VNet address prefix')
param ukWestVNetPrefix string = '172.17.0.0/16'

@description('Sweden Central VNet address prefix')
param swedenCentralVNetPrefix string = '172.18.0.0/16'

@description('Tags to apply to all resources')
param tags object = {
  Environment: environment
  Workload: workloadName
  ManagedBy: 'Bicep'
  DeploymentDate: utcNow('yyyy-MM-dd')
}

// ===== Variables =====

var privateDnsZoneRgName = 'rg-${workloadName}-${environment}-dns-001'
var privateDnsZones = [
  'privatelink.blob.${az.environment().suffixes.storage}'
  'privatelink.file.${az.environment().suffixes.storage}'
  'privatelink.queue.${az.environment().suffixes.storage}'
  'privatelink.table.${az.environment().suffixes.storage}'
]

// ===== Resource Group for Shared Private DNS Zones =====

resource dnsRg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: privateDnsZoneRgName
  location: 'uksouth' // DNS zones are global, but RG needs a location
  tags: tags
}

// ===== Private DNS Zones =====

module privateDnsZone 'modules/networking/privateDnsZone.bicep' = [for zone in privateDnsZones: {
  scope: dnsRg
  name: 'dns-${replace(zone, '.', '-')}'
  params: {
    privateDnsZoneName: zone
    tags: tags
    vnetLinks: []
  }
}]

// ===== UK South Region Deployment =====

module ukSouth 'regions/ukSouth.bicep' = if (deployUKSouth) {
  name: 'deploy-uksouth'
  params: {
    environment: environment
    workloadName: workloadName
    tags: tags
    location: 'uksouth'
    regionCode: 'uks'
    vnetAddressPrefix: ukSouthVNetPrefix
    workloadSubnetPrefix: cidrSubnet(ukSouthVNetPrefix, 24, 0)
    privateEndpointSubnetPrefix: cidrSubnet(ukSouthVNetPrefix, 24, 1)
    storageAccountSku: storageAccountSku
    privateDnsZoneBlobId: resourceId(subscription().subscriptionId, dnsRg.name, 'Microsoft.Network/privateDnsZones', privateDnsZones[0])
  }
  dependsOn: [
    privateDnsZone
  ]
}

// ===== UK West Region Deployment =====

module ukWest 'regions/ukWest.bicep' = if (deployUKWest) {
  name: 'deploy-ukwest'
  params: {
    environment: environment
    workloadName: workloadName
    tags: tags
    location: 'ukwest'
    regionCode: 'ukw'
    vnetAddressPrefix: ukWestVNetPrefix
    workloadSubnetPrefix: cidrSubnet(ukWestVNetPrefix, 24, 0)
    privateEndpointSubnetPrefix: cidrSubnet(ukWestVNetPrefix, 24, 1)
    bastionSubnetPrefix: cidrSubnet(ukWestVNetPrefix, 27, 64)  // 172.17.2.0/27
    storageAccountSku: storageAccountSku
    privateDnsZoneBlobId: resourceId(subscription().subscriptionId, dnsRg.name, 'Microsoft.Network/privateDnsZones', privateDnsZones[0])
    // Bastion
    deployBastion: deployBastion
    bastionSku: bastionSku
    // VM
    deployVM: deployVMUkWest
    vmSize: vmSizeUkWest
    vmAdminUsername: vmAdminUsername
    vmAdminPassword: vmAdminPassword
    windowsOSVersion: windowsOSVersionUkWest
    osDiskSku: osDiskSkuUkWest
    osDiskSizeGB: osDiskSizeGBUkWest
    // Data Disk
    deployDataDisk: deployDataDiskUkWest
    dataDiskSizeGB: dataDiskSizeGBUkWest
    dataDiskSku: dataDiskSkuUkWest
  }
  dependsOn: [
    privateDnsZone
  ]
}

// ===== Sweden Central Region Deployment =====

module swedenCentral 'regions/swedenCentral.bicep' = if (deploySwedenCentral) {
  name: 'deploy-swedencentral'
  params: {
    environment: environment
    workloadName: workloadName
    tags: tags
    location: 'swedencentral'
    regionCode: 'swe'
    vnetAddressPrefix: swedenCentralVNetPrefix
    workloadSubnetPrefix: cidrSubnet(swedenCentralVNetPrefix, 24, 0)
    privateEndpointSubnetPrefix: cidrSubnet(swedenCentralVNetPrefix, 24, 1)
    bastionSubnetPrefix: cidrSubnet(swedenCentralVNetPrefix, 27, 64)
    storageAccountSku: storageAccountSku
    deployBastion: deployBastion
    bastionSku: bastionSku
    deployVM: deployVMSweden
    vmSize: vmSizeSweden
    vmAdminUsername: vmAdminUsername
    vmAdminPassword: vmAdminPassword
    windowsOSVersion: windowsOSVersionSweden
    osDiskSku: osDiskSkuSweden
    osDiskSizeGB: osDiskSizeGBSweden
    privateDnsZoneBlobId: resourceId(subscription().subscriptionId, dnsRg.name, 'Microsoft.Network/privateDnsZones', privateDnsZones[0])
  }
  dependsOn: [
    privateDnsZone
  ]
}

// ===== VNet Links for Private DNS Zones =====
// These are created AFTER regional deployments to ensure VNets exist first

// UK South VNet Links - one link per DNS zone
module ukSouthVNetLinks 'modules/networking/vnetLink.bicep' = [for (zone, i) in privateDnsZones: if (deployUKSouth) {
  scope: dnsRg
  name: 'dns-link-uks-${i}'
  params: {
    privateDnsZoneName: zone
    vnetId: ukSouth.outputs.vnetId
    linkName: 'uks-vnet-link'
    tags: tags
  }
  dependsOn: [
    privateDnsZone[i]
    ukSouth
  ]
}]

// UK West VNet Links - one link per DNS zone
module ukWestVNetLinks 'modules/networking/vnetLink.bicep' = [for (zone, i) in privateDnsZones: if (deployUKWest) {
  scope: dnsRg
  name: 'dns-link-ukw-${i}'
  params: {
    privateDnsZoneName: zone
    vnetId: ukWest.outputs.vnetId
    linkName: 'ukw-vnet-link'
    tags: tags
  }
  dependsOn: [
    privateDnsZone[i]
    ukWest
  ]
}]

// Sweden Central VNet Links - one link per DNS zone
module swedenVNetLinks 'modules/networking/vnetLink.bicep' = [for (zone, i) in privateDnsZones: if (deploySwedenCentral) {
  scope: dnsRg
  name: 'dns-link-swe-${i}'
  params: {
    privateDnsZoneName: zone
    vnetId: swedenCentral.outputs.vnetId
    linkName: 'swe-vnet-link'
    tags: tags
  }
  dependsOn: [
    privateDnsZone[i]
    swedenCentral
  ]
}]

// ===== Outputs =====

output privateDnsZoneResourceGroup string = dnsRg.name

output ukSouthResourceGroup string = deployUKSouth ? ukSouth.outputs.resourceGroupName : ''
output ukSouthVNetId string = deployUKSouth ? ukSouth.outputs.vnetId : ''
output ukSouthStorageAccount string = deployUKSouth ? ukSouth.outputs.storageAccountName : ''

output ukWestResourceGroup string = deployUKWest ? ukWest.outputs.resourceGroupName : ''
output ukWestVNetId string = deployUKWest ? ukWest.outputs.vnetId : ''
output ukWestStorageAccount string = deployUKWest ? ukWest.outputs.storageAccountName : ''

output swedenCentralResourceGroup string = deploySwedenCentral ? swedenCentral.outputs.resourceGroupName : ''
output swedenCentralVNetId string = deploySwedenCentral ? swedenCentral.outputs.vnetId : ''
output swedenCentralStorageAccount string = deploySwedenCentral ? swedenCentral.outputs.storageAccountName : ''
output swedenCentralVMName string = deploySwedenCentral ? swedenCentral.outputs.vmName : ''
output swedenCentralVMPrivateIP string = deploySwedenCentral ? swedenCentral.outputs.vmPrivateIp : ''
output swedenCentralBastionName string = deploySwedenCentral ? swedenCentral.outputs.bastionName : ''
