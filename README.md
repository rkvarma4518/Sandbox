# Container App + Azure SQL with managed identity

Push to main (or run the `deploy` workflow). No scripts or portal steps.

Needs what you already have:
- A federated identity for the GitHub `dev` environment, with Contributor and
  User Access Administrator on the `sandbox` resource group
- GitHub variables: AZURE_CLIENT_ID, AZURE_TENANT_ID, AZURE_SUBSCRIPTION_ID
