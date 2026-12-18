param location string = resourceGroup().location
param nvaIlbIp string = '10.10.0.10'

resource vnetHub 'Microsoft.Network/virtualNetworks@2023-11-01' = {
  name: 'vnet-hub-hq'
  location: location
  properties: {
    addressSpace: { addressPrefixes: ['10.10.0.0/16'] }
    subnets: [
      { name: 'snet-nva', properties: { addressPrefix: '10.10.0.0/24' } }
      { name: 'snet-hq-core', properties: { addressPrefix: '10.10.10.0/24' } }
    ]
  }
}

resource rtSiteA 'Microsoft.Network/routeTables@2023-11-01' = {
  name: 'rt-sitea'
  location: location
  properties: {
    routes: [
      {
        name: 'to-sitec'
        properties: {
          addressPrefix: '192.168.0.0/16'
          nextHopType: 'VirtualAppliance'
          nextHopIpAddress: nvaIlbIp
        }
      }
    ]
  }
}

resource rtSiteC 'Microsoft.Network/routeTables@2023-11-01' = {
  name: 'rt-sitec'
  location: location
  properties: {
    routes: [
      {
        name: 'to-sitea'
        properties: {
          addressPrefix: '172.17.0.0/16'
          nextHopType: 'VirtualAppliance'
          nextHopIpAddress: nvaIlbIp
        }
      }
    ]
  }
}

resource nsgSiteB 'Microsoft.Network/networkSecurityGroups@2023-11-01' = {
  name: 'nsg-siteb'
  location: location
  properties: {
    securityRules: [
      {
        name: 'Deny-To-Internal'
        properties: {
          priority: 100
          direction: 'Outbound'
          access: 'Deny'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: 'VirtualNetwork'
          destinationPortRange: '*'
        }
      }
    ]
  }
}

resource ilbHubNva 'Microsoft.Network/loadBalancers@2023-11-01' = {
  name: 'ilb-hub-nva'
  location: location
  sku: { name: 'Standard' }
  properties: {
    frontendIPConfigurations: [
      {
        name: 'fe-ilb-nva'
        properties: {
          privateIPAddress: nvaIlbIp
          privateIPAllocationMethod: 'Static'
          subnet: { id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetHub.name, 'snet-nva') }
        }
      }
    ]
    backendAddressPools: [ { name: 'be-nva-pool' } ]
    probes: [
      {
        name: 'probe-ssh'
        properties: { protocol: 'Tcp', port: 22, intervalInSeconds: 15, numberOfProbes: 2 }
      }
    ]
    loadBalancingRules: [
      {
        name: 'rule-ha-ports'
        properties: {
          frontendIPConfiguration: { id: resourceId('Microsoft.Network/loadBalancers/frontendIPConfigurations', 'ilb-hub-nva', 'fe-ilb-nva') }
          backendAddressPool: { id: resourceId('Microsoft.Network/loadBalancers/backendAddressPools', 'ilb-hub-nva', 'be-nva-pool') }
          probe: { id: resourceId('Microsoft.Network/loadBalancers/probes', 'ilb-hub-nva', 'probe-ssh') }
          protocol: 'All'
          frontendPort: 0
          backendPort: 0
          enableFloatingIP: false
          idleTimeoutInMinutes: 4
        }
      }
    ]
  }
}
