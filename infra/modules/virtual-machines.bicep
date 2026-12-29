@description('Primary Azure region')
param location string

@description('Secondary Azure region')
param secondaryLocation string

@description('Resource tags')
param tags object

@description('VM admin username')
param adminUsername string

@description('VM admin SSH public key')
@secure()
param adminPublicKey string

@description('Subnet ID for prod east spoke')
param spokeProdEastSubnetId string

@description('Subnet ID for dev east spoke')
param spokeDevEastSubnetId string

@description('Subnet ID for shared east spoke')
param spokeSharedEastSubnetId string

@description('Subnet ID for shared west spoke')
param spokeSharedWestSubnetId string

@description('Subnet ID for prod west spoke')
param spokeProdWestSubnetId string

var vmSize = 'Standard_B2s'
var imageReference = {
  publisher: 'Canonical'
  offer: '0001-com-ubuntu-server-jammy'
  sku: '24_04-lts-gen2'
  version: 'latest'
}

var vmConfigs = [
  { name: 'vm-prod-eastus2', subnetId: spokeProdEastSubnetId, location: location }
  { name: 'vm-dev-eastus2', subnetId: spokeDevEastSubnetId, location: location }
  { name: 'vm-shared-eastus2', subnetId: spokeSharedEastSubnetId, location: location }
  { name: 'vm-shared-westus3', subnetId: spokeSharedWestSubnetId, location: secondaryLocation }
  { name: 'vm-prod-westus3', subnetId: spokeProdWestSubnetId, location: secondaryLocation }
]

resource nics 'Microsoft.Network/networkInterfaces@2024-01-01' = [
  for vm in vmConfigs: {
    name: 'nic-${vm.name}'
    location: vm.location
    tags: tags
    properties: {
      ipConfigurations: [
        {
          name: 'ipconfig1'
          properties: {
            subnet: {
              id: vm.subnetId
            }
            privateIPAllocationMethod: 'Dynamic'
          }
        }
      ]
    }
  }
]

resource virtualMachines 'Microsoft.Compute/virtualMachines@2024-03-01' = [
  for (vm, i) in vmConfigs: {
    name: vm.name
    location: vm.location
    tags: tags
    properties: {
      hardwareProfile: {
        vmSize: vmSize
      }
      osProfile: {
        computerName: take(replace(vm.name, '-', ''), 15)
        adminUsername: adminUsername
        linuxConfiguration: {
          disablePasswordAuthentication: true
          ssh: {
            publicKeys: [
              {
                path: '/home/${adminUsername}/.ssh/authorized_keys'
                keyData: adminPublicKey
              }
            ]
          }
        }
      }
      storageProfile: {
        imageReference: imageReference
        osDisk: {
          createOption: 'FromImage'
          managedDisk: {
            storageAccountType: 'Standard_LRS'
          }
        }
      }
      networkProfile: {
        networkInterfaces: [
          {
            id: nics[i].id
          }
        ]
      }
    }
  }
]

output vmNames array = [for vm in vmConfigs: vm.name]
