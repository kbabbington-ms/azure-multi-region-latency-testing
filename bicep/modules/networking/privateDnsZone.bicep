// Private DNS Zone Module
@description('The name of the Private DNS Zone')
param privateDnsZoneName string

@description('Tags to apply to the Private DNS Zone')
param tags object = {}

@description('VNet IDs to link to this Private DNS Zone')
param vnetLinks array = []

resource privateDnsZone 'Microsoft.Network/privateDnsZones@2024-06-01' = {
  name: privateDnsZoneName
  location: 'global'
  tags: tags
}

resource vnetLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2024-06-01' = [for (vnetLink, i) in vnetLinks: {
  parent: privateDnsZone
  name: '${vnetLink.name}-link'
  location: 'global'
  tags: tags
  properties: {
    registrationEnabled: false
    virtualNetwork: {
      id: vnetLink.vnetId
    }
  }
}]

@description('The resource ID of the Private DNS Zone')
output privateDnsZoneId string = privateDnsZone.id

@description('The name of the Private DNS Zone')
output privateDnsZoneName string = privateDnsZone.name
