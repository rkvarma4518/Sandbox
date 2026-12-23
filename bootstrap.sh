#!/usr/bin/env bash
# Run once per resource group, as a subscription Owner:  ./setup/bootstrap.sh ORG/REPO
set -euo pipefail
REPO=${1:?usage: bootstrap.sh ORG/REPO}
RG=${RG:-sandbox}
LOCATION=${LOCATION:-centralindia}
SUB=$(az account show --query id -o tsv)
TENANT=$(az account show --query tenantId -o tsv)
ACR=acr$(echo -n "$SUB$RG" | shasum | cut -c1-12)

for p in Microsoft.Sql Microsoft.App Microsoft.ContainerRegistry Microsoft.ManagedIdentity Microsoft.OperationalInsights; do
  az provider register -n $p --wait
done
az group create -n $RG -l $LOCATION -o none

# Things that need a role assignment are made here, so the pipeline never needs that right
az identity create -g $RG -n id-app -o none
az acr create -g $RG -n $ACR --sku Basic -o none
az role assignment create --assignee-object-id $(az identity show -g $RG -n id-app --query principalId -o tsv) \
  --assignee-principal-type ServicePrincipal --role AcrPull \
  --scope $(az acr show -n $ACR --query id -o tsv) -o none

APP_ID=$(az ad app list --display-name gh-deploy --query "[0].appId" -o tsv)
[ -n "$APP_ID" ] || APP_ID=$(az ad app create --display-name gh-deploy --query appId -o tsv)
az ad sp show --id $APP_ID -o none 2>/dev/null || az ad sp create --id $APP_ID -o none
OBJECT_ID=$(az ad sp show --id $APP_ID --query id -o tsv)

# Remove the broad subscription roles from the earlier setup
for role in Contributor "Role Based Access Control Administrator"; do
  az role assignment delete --assignee $APP_ID --role "$role" --scope /subscriptions/$SUB 2>/dev/null || true
done
az role assignment create --assignee-object-id $OBJECT_ID --assignee-principal-type ServicePrincipal \
  --role Contributor --scope /subscriptions/$SUB/resourceGroups/$RG -o none

SUBJECT="repo:$REPO:environment:dev"
if [ -z "$(az ad app federated-credential list --id $APP_ID --query "[?subject=='$SUBJECT'].id" -o tsv)" ]; then
  az ad app federated-credential create --id $APP_ID --parameters \
    "{\"name\":\"gh-env-dev\",\"issuer\":\"https://token.actions.githubusercontent.com\",\"subject\":\"$SUBJECT\",\"audiences\":[\"api://AzureADTokenExchange\"]}" -o none
fi

echo "Set these GitHub variables:"
printf '%s=%s\n' AZURE_CLIENT_ID $APP_ID AZURE_TENANT_ID $TENANT AZURE_SUBSCRIPTION_ID $SUB AZURE_OBJECT_ID $OBJECT_ID
