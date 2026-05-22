@description('Primary Azure region')
param location string

@description('Secondary Azure region')
param secondaryLocation string

@description('Resource tags')
param tags object

@description('Environment name')
param environmentName string

// Hub VNet — eastus2
resource hubVnet 'Microsoft.Network/virtualNetworks@2024-01-01' = {
  name: 'vnet-hub-eastus2'
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: ['10.0.0.0/16']
    }
    subnets: [
      {
        name: 'AzureBastionSubnet'
        properties: {
          addressPrefix: '10.0.0.0/26'
        }
      }
      {
        name: 'snet-management'
        properties: {
          addressPrefix: '10.0.1.0/24'
        }
      }
      {
        name: 'snet-gateway'
        properties: {
          addressPrefix: '10.0.2.0/24'
        }
      }
    ]
  }
}

// Spoke VNet — Prod eastus2
resource spokeProdEast 'Microsoft.Network/virtualNetworks@2024-01-01' = {
  name: 'vnet-spoke-prod-eastus2'
  location: location
  tags: union(tags, { NetworkGroup: 'prod' })
  properties: {
    addressSpace: {
      addressPrefixes: ['10.1.0.0/16']
    }
    subnets: [
      {
        name: 'snet-workload'
        properties: {
          addressPrefix: '10.1.1.0/24'
          networkSecurityGroup: {
            id: nsgWorkloadEast.id
          }
        }
      }
    ]
  }
}

// Spoke VNet — Dev eastus2
resource spokeDevEast 'Microsoft.Network/virtualNetworks@2024-01-01' = {
  name: 'vnet-spoke-dev-eastus2'
  location: location
  tags: union(tags, { NetworkGroup: 'dev' })
  properties: {
    addressSpace: {
      addressPrefixes: ['10.2.0.0/16']
    }
    subnets: [
      {
        name: 'snet-workload'
        properties: {
          addressPrefix: '10.2.1.0/24'
          networkSecurityGroup: {
            id: nsgWorkloadEast.id
          }
        }
      }
    ]
  }
}

// Spoke VNet — Shared Services eastus2 (tagged for dynamic membership)
resource spokeSharedEast 'Microsoft.Network/virtualNetworks@2024-01-01' = {
  name: 'vnet-spoke-shared-eastus2'
  location: location
  tags: union(tags, { NetworkGroup: 'shared-services' })
  properties: {
    addressSpace: {
      addressPrefixes: ['10.3.0.0/16']
    }
    subnets: [
      {
        name: 'snet-workload'
        properties: {
          addressPrefix: '10.3.1.0/24'
          networkSecurityGroup: {
            id: nsgWorkloadEast.id
          }
        }
      }
    ]
  }
}

// Spoke VNet — Shared Services westus3 (tagged for dynamic membership)
resource spokeSharedWest 'Microsoft.Network/virtualNetworks@2024-01-01' = {
  name: 'vnet-spoke-shared-westus3'
  location: secondaryLocation
  tags: union(tags, { NetworkGroup: 'shared-services' })
  properties: {
    addressSpace: {
      addressPrefixes: ['10.4.0.0/16']
    }
    subnets: [
      {
        name: 'snet-workload'
        properties: {
          addressPrefix: '10.4.1.0/24'
          networkSecurityGroup: {
            id: nsgWorkloadWest.id
          }
        }
      }
    ]
  }
}

// Spoke VNet — Prod westus3
resource spokeProdWest 'Microsoft.Network/virtualNetworks@2024-01-01' = {
  name: 'vnet-spoke-prod-westus3'
  location: secondaryLocation
  tags: union(tags, { NetworkGroup: 'prod' })
  properties: {
    addressSpace: {
      addressPrefixes: ['10.5.0.0/16']
    }
    subnets: [
      {
        name: 'snet-workload'
        properties: {
          addressPrefix: '10.5.1.0/24'
          networkSecurityGroup: {
            id: nsgWorkloadWest.id
          }
        }
      }
    ]
  }
}

// NSG — Intentionally permissive to demonstrate AVNM security admin rule override
resource nsgWorkloadEast 'Microsoft.Network/networkSecurityGroups@2024-01-01' = {
  name: 'nsg-workload-eastus2'
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'AllowRDP'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389'
          description: 'Intentionally permissive — AVNM security admin rule will override'
        }
      }
      {
        name: 'AllowICMP'
        properties: {
          priority: 110
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Icmp'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
          description: 'Allow ICMP for connectivity testing between VNets'
        }
      }
      {
        name: 'AllowInternalAll'
        properties: {
          priority: 200
          direction: 'Inbound'
          access: 'Allow'
          protocol: '*'
          sourceAddressPrefix: '10.0.0.0/8'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
          description: 'Allow all internal RFC1918 traffic'
        }
      }
    ]
  }
}

resource nsgWorkloadWest 'Microsoft.Network/networkSecurityGroups@2024-01-01' = {
  name: 'nsg-workload-westus3'
  location: secondaryLocation
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'AllowRDP'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389'
          description: 'Intentionally permissive — AVNM security admin rule will override'
        }
      }
      {
        name: 'AllowICMP'
        properties: {
          priority: 110
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Icmp'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
      {
        name: 'AllowInternalAll'
        properties: {
          priority: 200
          direction: 'Inbound'
          access: 'Allow'
          protocol: '*'
          sourceAddressPrefix: '10.0.0.0/8'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
    ]
  }
}

output hubVnetId string = hubVnet.id
output hubVnetName string = hubVnet.name
output bastionSubnetId string = hubVnet.properties.subnets[0].id
output spokeProdEastVnetId string = spokeProdEast.id
output spokeDevEastVnetId string = spokeDevEast.id
output spokeSharedEastVnetId string = spokeSharedEast.id
output spokeSharedWestVnetId string = spokeSharedWest.id
output spokeProdWestVnetId string = spokeProdWest.id
output spokeProdEastSubnetId string = spokeProdEast.properties.subnets[0].id
output spokeDevEastSubnetId string = spokeDevEast.properties.subnets[0].id
output spokeSharedEastSubnetId string = spokeSharedEast.properties.subnets[0].id
output spokeSharedWestSubnetId string = spokeSharedWest.properties.subnets[0].id
output spokeProdWestSubnetId string = spokeProdWest.properties.subnets[0].id
