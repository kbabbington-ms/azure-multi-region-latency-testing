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
param bastionSku = 'Basic'  // Changed to Basic for cost optimization

// VM Configuration - UK West
param deployVMUkWest = true
param vmSizeUkWest = 'Standard_D4s_v5'  // 4 vCPU, 16GB RAM
param windowsOSVersionUkWest = '2025-datacenter-azure-edition'  // Windows Server 2025
param osDiskSkuUkWest = 'Premium_LRS'  // Premium SSD for OS
param osDiskSizeGBUkWest = 128
param deployDataDiskUkWest = true
param dataDiskSizeGBUkWest = 512  // 512GB data disk
param dataDiskSkuUkWest = 'Premium_LRS'  // Premium SSD for data

// VM Configuration - Sweden Central
param deployVMSweden = true
param vmSizeSweden = 'Standard_B2s'  // 2 vCPU, 4GB RAM
param windowsOSVersionSweden = '2022-datacenter-azure-edition'  // Windows Server 2022
param osDiskSkuSweden = 'StandardSSD_LRS'  // Standard SSD for OS
param osDiskSizeGBSweden = 128

// VM Admin Credentials (shared for both VMs)
param vmAdminUsername = 'azhubadmin'
// IMPORTANT: Replace this placeholder password with a secure password at deployment time
// Password must be 12-123 characters with uppercase, lowercase, number, and special character
param vmAdminPassword = 'ReplaceMe!P@ssw0rd123'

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
