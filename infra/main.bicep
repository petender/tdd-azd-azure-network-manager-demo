targetScope = 'subscription'

@description('Primary Azure region')
param location string = 'eastus2'

@description('Secondary Azure region for cross-region demo')
param secondaryLocation string = 'westus3'

@description('Environment name from azd')
param environmentName string

@description('Principal ID of the deploying user')
param principalId string = ''

@description('VM admin username')
param vmAdminUsername string = 'azureadmin'

@description('VM admin password')
@secure()
param vmAdminPassword string

var projectName = 'netmgr-demo'
var tags = {
  Environment: environmentName
  ManagedBy: 'Bicep'
  Project: projectName
  SecurityControl: 'Ignore'
}
var rgName = 'rg-${projectName}-${environmentName}'

resource resourceGroup 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: rgName
  location: location
  tags: tags
}

module networkInfra 'modules/network-infra.bicep' = {
  name: 'network-infra-deploy'
  scope: resourceGroup
  params: {
    location: location
    secondaryLocation: secondaryLocation
    tags: tags
    environmentName: environmentName
  }
}

module networkManager 'modules/network-manager.bicep' = {
  name: 'network-manager-deploy'
  scope: resourceGroup
  params: {
    location: location
    tags: tags
    hubVnetId: networkInfra.outputs.hubVnetId
    spokeProdEastVnetId: networkInfra.outputs.spokeProdEastVnetId
    spokeDevEastVnetId: networkInfra.outputs.spokeDevEastVnetId
    spokeSharedEastVnetId: networkInfra.outputs.spokeSharedEastVnetId
    spokeSharedWestVnetId: networkInfra.outputs.spokeSharedWestVnetId
    spokeProdWestVnetId: networkInfra.outputs.spokeProdWestVnetId
  }
  dependsOn: [networkInfra]
}

module bastion 'modules/bastion.bicep' = {
  name: 'bastion-deploy'
  scope: resourceGroup
  params: {
    location: location
    tags: tags
    bastionSubnetId: networkInfra.outputs.bastionSubnetId
  }
}

module virtualMachines 'modules/virtual-machines.bicep' = {
  name: 'virtual-machines-deploy'
  scope: resourceGroup
  params: {
    location: location
    secondaryLocation: secondaryLocation
    tags: tags
    adminUsername: vmAdminUsername
    adminPassword: vmAdminPassword
    spokeProdEastSubnetId: networkInfra.outputs.spokeProdEastSubnetId
    spokeDevEastSubnetId: networkInfra.outputs.spokeDevEastSubnetId
    spokeSharedEastSubnetId: networkInfra.outputs.spokeSharedEastSubnetId
    spokeSharedWestSubnetId: networkInfra.outputs.spokeSharedWestSubnetId
    spokeProdWestSubnetId: networkInfra.outputs.spokeProdWestSubnetId
  }
}

module monitoring 'modules/monitoring.bicep' = {
  name: 'monitoring-deploy'
  scope: resourceGroup
  params: {
    location: location
    tags: tags
    environmentName: environmentName
  }
}

output RESOURCE_GROUP_NAME string = resourceGroup.name
output NETWORK_MANAGER_NAME string = networkManager.outputs.networkManagerName
output HUB_VNET_NAME string = networkInfra.outputs.hubVnetName
output BASTION_NAME string = bastion.outputs.bastionName
