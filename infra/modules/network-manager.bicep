@description('Primary Azure region')
param location string

@description('Resource tags')
param tags object

@description('Hub VNet resource ID')
param hubVnetId string

@description('Spoke Prod East VNet resource ID')
param spokeProdEastVnetId string

@description('Spoke Dev East VNet resource ID')
param spokeDevEastVnetId string

@description('Spoke Shared East VNet resource ID')
param spokeSharedEastVnetId string

@description('Spoke Shared West VNet resource ID')
param spokeSharedWestVnetId string

@description('Spoke Prod West VNet resource ID')
param spokeProdWestVnetId string

// Azure Virtual Network Manager
resource networkManager 'Microsoft.Network/networkManagers@2024-01-01' = {
  name: 'avnm-netmgr-demo'
  location: location
  tags: tags
  properties: {
    networkManagerScopes: {
      subscriptions: [
        subscription().id
      ]
    }
    networkManagerScopeAccesses: [
      'Connectivity'
      'SecurityAdmin'
    ]
  }
}

// Network Group — Production (Static membership)
resource ngProd 'Microsoft.Network/networkManagers/networkGroups@2024-01-01' = {
  parent: networkManager
  name: 'ng-prod'
  properties: {
    description: 'Production workload VNets (static membership)'
  }
}

// Static members for ng-prod
resource ngProdMemberEast 'Microsoft.Network/networkManagers/networkGroups/staticMembers@2024-01-01' = {
  parent: ngProd
  name: 'vnet-spoke-prod-eastus2'
  properties: {
    resourceId: spokeProdEastVnetId
  }
}

resource ngProdMemberWest 'Microsoft.Network/networkManagers/networkGroups/staticMembers@2024-01-01' = {
  parent: ngProd
  name: 'vnet-spoke-prod-westus3'
  properties: {
    resourceId: spokeProdWestVnetId
  }
}

// Network Group — Development (Static membership)
resource ngDev 'Microsoft.Network/networkManagers/networkGroups@2024-01-01' = {
  parent: networkManager
  name: 'ng-dev'
  properties: {
    description: 'Development workload VNets (static membership)'
  }
}

resource ngDevMemberEast 'Microsoft.Network/networkManagers/networkGroups/staticMembers@2024-01-01' = {
  parent: ngDev
  name: 'vnet-spoke-dev-eastus2'
  properties: {
    resourceId: spokeDevEastVnetId
  }
}

// Network Group — Shared Services (Dynamic membership via Azure Policy - simulated with static for Bicep)
// NOTE: True dynamic membership requires Azure Policy assignment (shown in demo guide)
// For deployment reliability, we use static members that mirror what the policy would select
resource ngShared 'Microsoft.Network/networkManagers/networkGroups@2024-01-01' = {
  parent: networkManager
  name: 'ng-shared-services'
  properties: {
    description: 'Shared services VNets (dynamic membership via tag: NetworkGroup=shared-services)'
  }
}

resource ngSharedMemberEast 'Microsoft.Network/networkManagers/networkGroups/staticMembers@2024-01-01' = {
  parent: ngShared
  name: 'vnet-spoke-shared-eastus2'
  properties: {
    resourceId: spokeSharedEastVnetId
  }
}

resource ngSharedMemberWest 'Microsoft.Network/networkManagers/networkGroups/staticMembers@2024-01-01' = {
  parent: ngShared
  name: 'vnet-spoke-shared-westus3'
  properties: {
    resourceId: spokeSharedWestVnetId
  }
}

// Connectivity Configuration — Hub-and-Spoke
resource ccHubSpoke 'Microsoft.Network/networkManagers/connectivityConfigurations@2024-01-01' = {
  parent: networkManager
  name: 'cc-hub-spoke'
  properties: {
    description: 'Hub-and-spoke connectivity for prod and dev workloads'
    connectivityTopology: 'HubAndSpoke'
    hubs: [
      {
        resourceId: hubVnetId
        resourceType: 'Microsoft.Network/virtualNetworks'
      }
    ]
    appliesToGroups: [
      {
        networkGroupId: ngProd.id
        groupConnectivity: 'None'
        useHubGateway: 'False'
        isGlobal: 'False'
      }
      {
        networkGroupId: ngDev.id
        groupConnectivity: 'None'
        useHubGateway: 'False'
        isGlobal: 'False'
      }
    ]
    isGlobal: 'True'
    deleteExistingPeering: 'True'
  }
}

// Connectivity Configuration — Mesh (Global) for Shared Services
resource ccMeshShared 'Microsoft.Network/networkManagers/connectivityConfigurations@2024-01-01' = {
  parent: networkManager
  name: 'cc-mesh-shared'
  properties: {
    description: 'Global mesh connectivity for shared services across regions'
    connectivityTopology: 'Mesh'
    appliesToGroups: [
      {
        networkGroupId: ngShared.id
        groupConnectivity: 'DirectlyConnected'
        useHubGateway: 'False'
        isGlobal: 'True'
      }
    ]
    isGlobal: 'True'
    deleteExistingPeering: 'True'
  }
}

// Security Admin Configuration
resource securityConfig 'Microsoft.Network/networkManagers/securityAdminConfigurations@2024-01-01' = {
  parent: networkManager
  name: 'sa-deny-highrisk'
  properties: {
    description: 'Block high-risk ports from internet — overrides NSG allow rules'
    applyOnNetworkIntentPolicyBasedServices: [
      'None'
    ]
  }
}

// Security Admin Rule Collection
resource ruleCollection 'Microsoft.Network/networkManagers/securityAdminConfigurations/ruleCollections@2024-01-01' = {
  parent: securityConfig
  name: 'rc-deny-highrisk-inbound'
  properties: {
    description: 'Deny high-risk inbound ports from internet'
    appliesToGroups: [
      {
        networkGroupId: ngProd.id
      }
      {
        networkGroupId: ngDev.id
      }
      {
        networkGroupId: ngShared.id
      }
    ]
  }
}

// Security Admin Rule — Deny Telnet
resource ruleDenyTelnet 'Microsoft.Network/networkManagers/securityAdminConfigurations/ruleCollections/rules@2024-01-01' = {
  parent: ruleCollection
  name: 'DenyTelnetInbound'
  kind: 'Custom'
  properties: {
    priority: 100
    direction: 'Inbound'
    access: 'Deny'
    protocol: 'Tcp'
    sourcePortRanges: ['0-65535']
    destinationPortRanges: ['23']
    sources: [
      {
        addressPrefixType: 'ServiceTag'
        addressPrefix: 'Internet'
      }
    ]
    destinations: [
      {
        addressPrefixType: 'IPPrefix'
        addressPrefix: '*'
      }
    ]
    description: 'Block Telnet from Internet — cannot be overridden by NSG'
  }
}

// Security Admin Rule — Deny SMB
resource ruleDenySMB 'Microsoft.Network/networkManagers/securityAdminConfigurations/ruleCollections/rules@2024-01-01' = {
  parent: ruleCollection
  name: 'DenySMBInbound'
  kind: 'Custom'
  properties: {
    priority: 110
    direction: 'Inbound'
    access: 'Deny'
    protocol: 'Tcp'
    sourcePortRanges: ['0-65535']
    destinationPortRanges: ['445']
    sources: [
      {
        addressPrefixType: 'ServiceTag'
        addressPrefix: 'Internet'
      }
    ]
    destinations: [
      {
        addressPrefixType: 'IPPrefix'
        addressPrefix: '*'
      }
    ]
    description: 'Block SMB from Internet — cannot be overridden by NSG'
  }
}

// Security Admin Rule — Deny RDP from Internet
resource ruleDenyRDP 'Microsoft.Network/networkManagers/securityAdminConfigurations/ruleCollections/rules@2024-01-01' = {
  parent: ruleCollection
  name: 'DenyRDPFromInternet'
  kind: 'Custom'
  properties: {
    priority: 120
    direction: 'Inbound'
    access: 'Deny'
    protocol: 'Tcp'
    sourcePortRanges: ['0-65535']
    destinationPortRanges: ['3389']
    sources: [
      {
        addressPrefixType: 'ServiceTag'
        addressPrefix: 'Internet'
      }
    ]
    destinations: [
      {
        addressPrefixType: 'IPPrefix'
        addressPrefix: '*'
      }
    ]
    description: 'Block RDP from Internet — NSG has Allow rule but AVNM overrides it'
  }
}

output networkManagerName string = networkManager.name
output networkManagerId string = networkManager.id
output ngProdId string = ngProd.id
output ngDevId string = ngDev.id
output ngSharedId string = ngShared.id
output connectivityHubSpokeId string = ccHubSpoke.id
output connectivityMeshId string = ccMeshShared.id
output securityConfigId string = securityConfig.id
