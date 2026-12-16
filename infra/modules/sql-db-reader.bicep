param sqlServerName string
param sqlDatabaseName string
param principalId string

// Built-in "Contributor" role: manage the database resource in Azure (does not grant SQL data access).
var contributorRoleId = 'b24988ac-6180-42a0-ab88-20f7382dd24c'
// var readerRoleId = 'acdd72a7-3385-48ef-bd42-f606fba81ae7'

resource server 'Microsoft.Sql/servers@2021-11-01' existing = {
  name: sqlServerName
}

resource database 'Microsoft.Sql/servers/databases@2021-11-01' existing = {
  parent: server
  name: sqlDatabaseName
}

resource contributor 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(database.id, principalId, contributorRoleId)
  scope: database
  properties: {
    principalId: principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', contributorRoleId)
  }
}
