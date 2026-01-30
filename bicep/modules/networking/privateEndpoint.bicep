// Private Endpoint Module
@description('The name of the Private Endpoint')
param privateEndpointName string

@description('The location for the Private Endpoint')
param location string

@description('Tags to apply to the Private Endpoint')
param tags object = {}

@description('The resource ID of the subnet for the Private Endpoint')
param subnetId string

@description('The resource ID of the service to connect to')
param privateLinkServiceId string

@description('The group IDs for the Private Endpoint')
param groupIds array

@description('The resource ID of the Private DNS Zone')
param privateDnsZoneId string

resource privateEndpoint 'Microsoft.Network/privateEndpoints@2024-01-01' = {
  name: privateEndpointName
  location: location
  tags: tags
  properties: {
    subnet: {
      id: subnetId
    }
    privateLinkServiceConnections: [
      {
        name: privateEndpointName
        properties: {
          privateLinkServiceId: privateLinkServiceId
          groupIds: groupIds
        }
      }
    ]
  }
}

resource privateDnsZoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2024-01-01' = {
  parent: privateEndpoint
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'config'
        properties: {
          privateDnsZoneId: privateDnsZoneId
        }
      }
    ]
  }
}

@description('The resource ID of the Private Endpoint')
output privateEndpointId string = privateEndpoint.id

@description('The name of the Private Endpoint')
output privateEndpointName string = privateEndpoint.name
