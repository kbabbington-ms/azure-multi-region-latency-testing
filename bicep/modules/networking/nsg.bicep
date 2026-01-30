// Network Security Group Module
@description('The name of the Network Security Group')
param nsgName string

@description('The location for the NSG')
param location string

@description('Tags to apply to the NSG')
param tags object = {}

@description('Custom security rules to add to the NSG')
param securityRules array = []

resource nsg 'Microsoft.Network/networkSecurityGroups@2024-01-01' = {
  name: nsgName
  location: location
  tags: tags
  properties: {
    securityRules: securityRules
  }
}

@description('The resource ID of the NSG')
output nsgId string = nsg.id

@description('The name of the NSG')
output nsgName string = nsg.name
