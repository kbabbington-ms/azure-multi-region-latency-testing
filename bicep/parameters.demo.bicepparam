// Parameters file for demo environment
using './main.bicep'

// Environment Configuration
param environment = 'demo'
param workloadName = 'peering-demo'

// Region Deployment Flags
param deployUKSouth = true
param deployUKWest = true
param deploySwedenCentral = true

// Bastion Configuration
param deployBastion = true
param bastionSku = 'Standard'

// VM Configuration
param deployVM = true
param vmSize = 'Standard_B2s'  // Using commonly contended SKU to test feedback
param vmAdminUsername = 'azhubadmin'
// IMPORTANT: Replace this placeholder password with a secure password at deployment time
// Password must be 12-123 characters with uppercase, lowercase, number, and special character
param vmAdminPassword = 'ReplaceMe!P@ssw0rd123'

// Windows Configuration
param windowsOSVersion = '2022-datacenter-azure-edition'

// Storage Configuration
param storageAccountSku = 'Standard_LRS'

// Network Address Spaces
param ukSouthVNetPrefix = '172.16.0.0/16'
param ukWestVNetPrefix = '172.17.0.0/16'
param swedenCentralVNetPrefix = '172.18.0.0/16'

// Tags
param tags = {
  Environment: 'demo'
  Workload: 'peering-demo'
  ManagedBy: 'Bicep'
  Purpose: 'Multi-region latency testing'
  Owner: 'Infrastructure Team'
}
