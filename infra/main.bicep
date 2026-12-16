targetScope = 'resourceGroup' // deployed to the app resource group, not the SQL one

param location string = resourceGroup().location
param identityName string = 'id-sql-reader'
param sqlResourceGroup string = 'azure-devops'
param sqlServerName string
param sqlDatabaseName string = 'appdb'

resource identity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: identityName
  location: location
}

module dbReader 'modules/sql-db-reader.bicep' = {
  name: 'sql-db-reader'
  scope: resourceGroup(sqlResourceGroup)
  params: {
    sqlServerName: sqlServerName
    sqlDatabaseName: sqlDatabaseName
    principalId: identity.properties.principalId
  }
}

output identityName string = identity.name
output identityClientId string = identity.properties.clientId
