# Azure SQL + Container App (managed identity) demo

Setup:
1. Create an Entra app registration with a GitHub OIDC federated credential for this repo (main branch). Give it Owner on resource group `rg-sqldemo` (or Contributor + User Access Administrator).
2. Add GitHub secrets: AZURE_CLIENT_ID, AZURE_TENANT_ID, AZURE_SUBSCRIPTION_ID, SQL_ADMIN_PASSWORD (8+ chars, 3 of 4 types, avoid ' and $).
3. Push to main. Open the appUrl printed in the last workflow step.

The managed identity is NOT a SQL/Entra admin. It only gets db_datareader and db_datawriter on the database.
Static login for checking: sqladminuser + the SQL_ADMIN_PASSWORD secret.
