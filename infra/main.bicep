param location string = resourceGroup().location
param deployerObjectId string
param acrName string

var suffix = uniqueString(resourceGroup().id)

// created by setup/bootstrap.sh
resource identity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' existing = {
  name: 'id-app'
}

resource acr 'Microsoft.ContainerRegistry/registries@2023-07-01' existing = {
  name: acrName
}

resource sqlServer 'Microsoft.Sql/servers@2021-11-01' = {
  name: 'sql-${suffix}'
  location: location
  properties: {
    // no SQL password login; the pipeline is the only admin
    administrators: {
      administratorType: 'ActiveDirectory'
      principalType: 'Application'
      login: 'gh-deploy'
      sid: deployerObjectId
      tenantId: subscription().tenantId
      azureADOnlyAuthentication: true
    }
    minimalTlsVersion: '1.2'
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
output sqlServerName string = sqlServer.name
output sqlServerFqdn string = sqlServer.properties.fullyQualifiedDomainName
output identityName string = identity.name
output identityClientId string = identity.properties.clientId
