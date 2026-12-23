param location string = resourceGroup().location
param environmentId string
param identityId string
param identityClientId string
param acrServer string
param image string
param sqlServer string

resource app 'Microsoft.App/containerApps@2024-03-01' = {
  name: 'ca-mi-sql'
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: { '${identityId}': {} }
  }
  properties: {
    managedEnvironmentId: environmentId
    configuration: {
      ingress: { external: true, targetPort: 8000 }
      registries: [ { server: acrServer, identity: identityId } ]
    }
    template: {
      containers: [
        {
          name: 'app'
          image: image
          resources: { cpu: json('0.25'), memory: '0.5Gi' }
          env: [
            { name: 'SQL_SERVER', value: sqlServer }
            { name: 'SQL_DATABASE', value: 'appdb' }
            { name: 'AZURE_CLIENT_ID', value: identityClientId }
          ]
        }
      ]
      scale: { minReplicas: 0, maxReplicas: 1 }
    }
  }
}

output url string = 'https://${app.properties.configuration.ingress.fqdn}'
