// Virtual Network Module
@description('The name of the Virtual Network')
param vnetName string

@description('The location for the VNet')
param location string

@description('The address space for the VNet')
param addressPrefix string

@description('Tags to apply to the VNet')
param tags object = {}

@description('Subnets to create in the VNet')
param subnets array

resource vnet 'Microsoft.Network/virtualNetworks@2024-01-01' = {
  name: vnetName
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressPrefix
      ]
    }
    subnets: [for subnet in subnets: {
      name: subnet.name
      properties: {
        addressPrefix: subnet.addressPrefix
        networkSecurityGroup: contains(subnet, 'nsgId') && !empty(subnet.?nsgId ?? '') ? {
          id: subnet.nsgId
        } : null
        privateEndpointNetworkPolicies: subnet.name == 'AzureBastionSubnet' ? 'Disabled' : 'Enabled'
        delegations: contains(subnet, 'delegations') ? subnet.delegations : []
      }
    }]
  }
}

@description('The resource ID of the VNet')
output vnetId string = vnet.id

@description('The name of the VNet')
output vnetName string = vnet.name

@description('The subnets created in the VNet')
output subnets array = [for (subnet, i) in subnets: {
  name: vnet.properties.subnets[i].name
  id: vnet.properties.subnets[i].id
  addressPrefix: vnet.properties.subnets[i].properties.addressPrefix
}]
