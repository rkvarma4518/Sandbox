# Container App + Azure SQL with managed identity

The pipeline deploys the resources. It is not the SQL admin and does not set up
database access. An Entra admin does that once, after the first deployment.

## Before deploying
- A federated identity for the GitHub `dev` environment, with Contributor and
  User Access Administrator on the `sandbox` resource group
- An Entra group for SQL admins
- GitHub variables: AZURE_CLIENT_ID, AZURE_TENANT_ID, AZURE_SUBSCRIPTION_ID,
  SQL_ADMIN_OBJECT_ID (the group's object ID), SQL_ADMIN_NAME (the group's name)

## Deploy
Push to main, or run the `deploy` workflow. The app page shows an error until
the next step is done.

## Give the app database access (once)
Ask a member of the SQL admin group to open the `appdb` database in the Azure
portal, go to Query editor (allow their IP if asked) and run
`scripts/create_user.sql`. Then refresh the app page.

If `id-app` is deleted and recreated, run `DROP USER [id-app];` and then the
script again.

## Note
Contributor lets the pipeline identity change the SQL admin. Use a narrower
role if that must be blocked.
