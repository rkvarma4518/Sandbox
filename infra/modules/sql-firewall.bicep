param sqlServerName string

resource server 'Microsoft.Sql/servers@2021-11-01' existing = {
  name: sqlServerName
}

// 0.0.0.0 means "allow Azure services": any Azure resource can reach the server
// (sign-in is still required). Use a private endpoint for production.
resource allowAzure 'Microsoft.Sql/servers/firewallRules@2021-11-01' = {
  parent: server
  name: 'AllowAllWindowsAzureIps'
  properties: {
    startIpAddress: '0.0.0.0'
    endIpAddress: '0.0.0.0'
  }
}
