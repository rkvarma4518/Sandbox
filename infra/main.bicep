targetScope = 'resourceGroup' // deployed to the app resource group, not the SQL one

param location string = resourceGroup().location
param identityName string = 'id-sql-reader'
// param sqlResourceGroup string = 'azure-devops'
param sqlServerName string
param sqlDatabaseName string = 'appdb'
param containerAppName string = 'ca-sql-api'
param acrName string // created by scripts/03-create-registry.sh
param image string

resource identity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: identityName
  location: location
}

// module dbReader 'modules/sql-db-reader.bicep' = {
//   name: 'sql-db-reader'
//   scope: resourceGroup(sqlResourceGroup)
//   params: {
//     sqlServerName: sqlServerName
//     sqlDatabaseName: sqlDatabaseName
//     principalId: identity.properties.principalId
//   }
// }

// module sqlFirewall 'modules/sql-firewall.bicep' = {
//   name: 'sql-firewall'
//   scope: resourceGroup(sqlResourceGroup)
//   params: {
//     sqlServerName: sqlServerName
//   }
// }

resource registry 'Microsoft.ContainerRegistry/registries@2023-07-01' existing = {
  name: acrName
}

resource environment_ 'Microsoft.App/managedEnvironments@2024-03-01' = {
  name: 'cae-sql-app'
  location: location
  properties: {}
}

resource containerApp 'Microsoft.App/containerApps@2024-03-01' = {
  name: containerAppName
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${identity.id}': {}
    }
  }
  properties: {
    managedEnvironmentId: environment_.id
    configuration: {
      ingress: {
        external: true
        targetPort: 8000
        allowInsecure: false
      }
      registries: [
        { server: registry.properties.loginServer, identity: identity.id } // no registry password
      ]
    }
    template: {
      containers: [
        {
          name: 'api'
          image: image
          resources: { cpu: json('0.25'), memory: '0.5Gi' }
          env: [
            { name: 'SQL_SERVER', value: '${sqlServerName}${environment().suffixes.sqlServerHostname}' }
            { name: 'SQL_DATABASE', value: sqlDatabaseName }
            { name: 'AZURE_CLIENT_ID', value: identity.properties.clientId }
          ]
        }
      ]
      scale: { minReplicas: 0, maxReplicas: 2 } // scales to zero when idle
    }
  }
}

output appUrl string = 'https://${containerApp.properties.configuration.ingress.fqdn}'
output identityName string = identity.name
output identityClientId string = identity.properties.clientId
