// Virtual Network Link Module (standalone)
@description('The name of the Private DNS Zone to link to')
param privateDnsZoneName string

@description('The resource ID of the VNet to link')
param vnetId string

@description('The name for this VNet link')
param linkName string

@description('Tags to apply to the VNet link')
param tags object = {}

resource privateDnsZone 'Microsoft.Network/privateDnsZones@2024-06-01' existing = {
  name: privateDnsZoneName
}

resource vnetLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2024-06-01' = {
  parent: privateDnsZone
  name: linkName
  location: 'global'
  tags: tags
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: vnetId
    }
  }
}

@description('The resource ID of the VNet link')
output vnetLinkId string = vnetLink.id

@description('The name of the VNet link')
output vnetLinkName string = vnetLink.name
