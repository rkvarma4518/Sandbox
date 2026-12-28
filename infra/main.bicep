param location string = resourceGroup().location
// @description('Object ID of the Entra group that administers SQL')
// param sqlAdminObjectId string
// @description('Name of that Entra group')
// param sqlAdminName string

param sqlLogin string
@secure()
param sqlPassword string

var suffix = uniqueString(resourceGroup().id)

resource identity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: 'id-app'
  location: location
}

resource acr 'Microsoft.ContainerRegistry/registries@2023-07-01' = {
  name: 'acr${suffix}'
  location: location
  sku: { name: 'Basic' }
  properties: { adminUserEnabled: false }
}

resource acrPull 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(acr.id, identity.id, 'acrpull')
  scope: acr
  properties: {
    principalId: identity.properties.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '7f951dda-4ed3-4680-a7ca-43fe172d538d')
  }
}

// resource sqlServer 'Microsoft.Sql/servers@2021-11-01' = {
//   name: 'sqlmi-${suffix}'
//   location: location
//   properties: {
//     minimalTlsVersion: '1.2'
//     administrators: {
//       administratorType: 'ActiveDirectory'
//       principalType: 'Group'
//       login: sqlAdminName
//       sid: sqlAdminObjectId
//       tenantId: subscription().tenantId
//       azureADOnlyAuthentication: true
//     }
//   }
// }

resource sqlServer 'Microsoft.Sql/servers@2021-11-01' = {
  name: 'sqlmi-${suffix}'
  location: location
  properties: {
    minimalTlsVersion: '1.2'
    administratorLogin: sqlLogin
    administratorLoginPassword: sqlPassword
  }
}

resource db 'Microsoft.Sql/servers/databases@2021-11-01' = {
  parent: sqlServer
  name: 'appdb'
  location: location
  sku: { name: 'Basic', tier: 'Basic' }
}

resource allowAzure 'Microsoft.Sql/servers/firewallRules@2021-11-01' = {
  parent: sqlServer
  name: 'AllowAzureServices'
  properties: { startIpAddress: '0.0.0.0', endIpAddress: '0.0.0.0' }
}

resource env 'Microsoft.App/managedEnvironments@2024-03-01' = {
  name: 'cae-${suffix}'
  location: location
  properties: {}
}

output acrName string = acr.name
output acrServer string = acr.properties.loginServer
output environmentId string = env.id
output identityId string = identity.id
output identityClientId string = identity.properties.clientId
output sqlServerFqdn string = sqlServer.properties.fullyQualifiedDomainName
