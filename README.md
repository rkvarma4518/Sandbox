# Python + Azure SQL with managed identity

## 1. Create the identity GitHub uses to deploy (once)
Run in Azure Cloud Shell. Replace ORG/REPO.

    APP_ID=$(az ad app create --display-name gh-deploy --query appId -o tsv)
    az ad sp create --id $APP_ID
    SUB=$(az account show --query id -o tsv)
    az role assignment create --assignee $APP_ID --role Contributor --scope /subscriptions/$SUB
    az role assignment create --assignee $APP_ID --role "Role Based Access Control Administrator" --scope /subscriptions/$SUB
    az ad app federated-credential create --id $APP_ID --parameters '{
      "name":"main","issuer":"https://token.actions.githubusercontent.com",
      "subject":"repo:ORG/REPO:ref:refs/heads/main",
      "audiences":["api://AzureADTokenExchange"]}'

## 2. Add GitHub repository secrets
- AZURE_CLIENT_ID: the APP_ID above
- AZURE_TENANT_ID: `az account show --query tenantId -o tsv`
- AZURE_SUBSCRIPTION_ID: the SUB above
- SQL_ADMIN_PASSWORD: a strong password you choose

## 3. Push to main
The workflow prints the app URL. Each visit inserts a row and shows the last 10.

The SQL admin login is `sqladminuser`. The app itself uses no password.
The app URL is public, so this is a demo only.

## Clean up
    az group delete -n rg-mi-sql-demo
