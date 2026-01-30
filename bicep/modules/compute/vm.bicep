// Windows Virtual Machine Module (AVM Compliant)
@description('The name of the Virtual Machine')
param vmName string

@description('The location for the VM')
param location string

@description('Tags to apply to the VM')
param tags object = {}

@description('The size of the Virtual Machine')
param vmSize string = 'Standard_B2s'

@description('The resource ID of the subnet for the VM')
param subnetId string

@description('The admin username for the VM')
param adminUsername string

@description('The admin password for the VM')
@secure()
param adminPassword string

@description('The Windows Server version')
@allowed([
  '2019-Datacenter'
  '2022-Datacenter'
  '2022-datacenter-azure-edition'
  '2025-datacenter-azure-edition'
])
param windowsOSVersion string = '2022-datacenter-azure-edition'

@description('The time zone for the VM')
param timeZone string = 'GMT Standard Time'

@description('OS Disk SKU')
@allowed([
  'Premium_LRS'
  'StandardSSD_LRS'
  'Standard_LRS'
])
param osDiskSku string = 'StandardSSD_LRS'

@description('OS Disk size in GB')
param osDiskSizeGB int = 128

@description('Array of data disk IDs to attach to the VM')
param dataDisks array = []

// Network Interface for the VM
resource nic 'Microsoft.Network/networkInterfaces@2024-01-01' = {
  name: '${vmName}-nic'
  location: location
  tags: tags
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: subnetId
          }
          privateIPAllocationMethod: 'Dynamic'
        }
      }
    ]
  }
}

// Virtual Machine
resource vm 'Microsoft.Compute/virtualMachines@2024-07-01' = {
  name: vmName
  location: location
  tags: tags
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    osProfile: {
      computerName: vmName
      adminUsername: adminUsername
      adminPassword: adminPassword
      windowsConfiguration: {
        enableAutomaticUpdates: true
        patchSettings: {
          patchMode: 'AutomaticByPlatform'
          automaticByPlatformSettings: {
            rebootSetting: 'IfRequired'
          }
        }
        timeZone: timeZone
      }
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: windowsOSVersion
        version: 'latest'
      }
      osDisk: {
        name: '${vmName}-osdisk'
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: osDiskSku
        }
        diskSizeGB: osDiskSizeGB
        caching: 'ReadWrite'
        deleteOption: 'Delete'
      }
      dataDisks: [for (disk, i) in dataDisks: {
        lun: disk.lun
        name: '${vmName}-datadisk-${i}'
        createOption: 'Attach'
        managedDisk: {
          id: disk.id
        }
        caching: contains(disk, 'caching') ? disk.caching : 'ReadOnly'
        deleteOption: contains(disk, 'deleteOption') ? disk.deleteOption : 'Detach'
      }]
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic.id
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
      }
    }
    securityProfile: {
      securityType: 'TrustedLaunch'
      uefiSettings: {
        secureBootEnabled: true
        vTpmEnabled: true
      }
    }
  }
}

@description('The resource ID of the VM')
output vmId string = vm.id

@description('The name of the VM')
output vmName string = vm.name

@description('The resource ID of the NIC')
output nicId string = nic.id

@description('The private IP address of the VM')
output privateIpAddress string = nic.properties.ipConfigurations[0].properties.privateIPAddress
