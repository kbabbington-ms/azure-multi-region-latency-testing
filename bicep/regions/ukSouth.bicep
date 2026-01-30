// UK South Region Deployment
targetScope = 'subscription'

@description('The environment name')
param environment string

@description('The workload/project name')
param workloadName string

@description('Tags to apply to all resources')
param tags object

@description('The location for resources')
param location string = 'uksouth'

@description('The short region code')
param regionCode string = 'uks'

@description('VNet address prefix')
param vnetAddressPrefix string = '172.16.0.0/16'

@description('Workload subnet address prefix')
param workloadSubnetPrefix string = '172.16.0.0/24'

@description('Private endpoint subnet address prefix')
param privateEndpointSubnetPrefix string = '172.16.1.0/24'

@description('Storage account SKU')
param storageAccountSku string = 'Standard_LRS'

@description('The resource ID of the Private DNS Zone for blob storage')
param privateDnsZoneBlobId string

// Variables
var rgName = 'rg-${workloadName}-${environment}-${regionCode}-001'
var vnetName = 'vnet-${workloadName}-${environment}-${regionCode}-001'
var nsgWorkloadName = 'nsg-${workloadName}-${environment}-${regionCode}-workload-001'
var nsgPeName = 'nsg-${workloadName}-${environment}-${regionCode}-pe-001'
var storageAccountName = toLower(replace('st${workloadName}${environment}${regionCode}001', '-', ''))
var privateEndpointName = 'pe-${workloadName}-${environment}-${regionCode}-blob-001'

// Resource Group
resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: rgName
  location: location
  tags: tags
}

// NSG for Workload Subnet
module nsgWorkload '../modules/networking/nsg.bicep' = {
  scope: rg
  name: 'nsg-workload-${regionCode}'
  params: {
    nsgName: nsgWorkloadName
    location: location
    tags: tags
    securityRules: [
      {
        name: 'AllowVNetInbound'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          destinationAddressPrefix: 'VirtualNetwork'
          destinationPortRange: '*'
        }
      }
    ]
  }
}

// NSG for Private Endpoint Subnet
module nsgPe '../modules/networking/nsg.bicep' = {
  scope: rg
  name: 'nsg-pe-${regionCode}'
  params: {
    nsgName: nsgPeName
    location: location
    tags: tags
    securityRules: []
  }
}

// Virtual Network
module vnet '../modules/networking/vnet.bicep' = {
  scope: rg
  name: 'vnet-${regionCode}'
  params: {
    vnetName: vnetName
    location: location
    addressPrefix: vnetAddressPrefix
    tags: tags
    subnets: [
      {
        name: 'snet-workload'
        addressPrefix: workloadSubnetPrefix
        nsgId: nsgWorkload.outputs.nsgId
      }
      {
        name: 'snet-private-endpoints'
        addressPrefix: privateEndpointSubnetPrefix
        nsgId: nsgPe.outputs.nsgId
      }
    ]
  }
}

// Storage Account
module storage '../modules/storage/storageAccount.bicep' = {
  scope: rg
  name: 'storage-${regionCode}'
  params: {
    storageAccountName: storageAccountName
    location: location
    tags: tags
    skuName: storageAccountSku
    disablePublicNetworkAccess: true
  }
}

// Private Endpoint for Storage Account
module privateEndpoint '../modules/networking/privateEndpoint.bicep' = {
  scope: rg
  name: 'pe-${regionCode}'
  params: {
    privateEndpointName: privateEndpointName
    location: location
    tags: tags
    subnetId: vnet.outputs.subnets[1].id
    privateLinkServiceId: storage.outputs.storageAccountId
    groupIds: ['blob']
    privateDnsZoneId: privateDnsZoneBlobId
  }
}

// Outputs
output resourceGroupName string = rg.name
output resourceGroupId string = rg.id
output vnetId string = vnet.outputs.vnetId
output vnetName string = vnet.outputs.vnetName
output storageAccountId string = storage.outputs.storageAccountId
output storageAccountName string = storage.outputs.storageAccountName
