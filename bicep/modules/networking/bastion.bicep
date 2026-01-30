// Azure Bastion Module
@description('The name of the Azure Bastion')
param bastionName string

@description('The location for the Bastion')
param location string

@description('Tags to apply to the Bastion')
param tags object = {}

@description('The resource ID of the Bastion subnet')
param bastionSubnetId string

@description('The SKU of the Bastion')
@allowed([
  'Basic'
  'Standard'
])
param bastionSku string = 'Standard'

// Public IP for Bastion
resource bastionPublicIp 'Microsoft.Network/publicIPAddresses@2024-01-01' = {
  name: '${bastionName}-pip'
  location: location
  tags: tags
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
    publicIPAddressVersion: 'IPv4'
  }
}

// Azure Bastion Host
resource bastion 'Microsoft.Network/bastionHosts@2024-01-01' = {
  name: bastionName
  location: location
  tags: tags
  sku: {
    name: bastionSku
  }
  properties: {
    ipConfigurations: [
      {
        name: 'ipConfig'
        properties: {
          subnet: {
            id: bastionSubnetId
          }
          publicIPAddress: {
            id: bastionPublicIp.id
          }
        }
      }
    ]
  }
}

@description('The resource ID of the Bastion')
output bastionId string = bastion.id

@description('The name of the Bastion')
output bastionName string = bastion.name

@description('The public IP address ID')
output publicIpId string = bastionPublicIp.id
