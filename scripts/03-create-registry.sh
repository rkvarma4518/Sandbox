#!/usr/bin/env bash
# Run once as Owner. Creates the container registry and lets the app identity pull from it.
# Done here because the GitHub app isn't allowed to assign the AcrPull role.
set -euo pipefail
source "$(dirname "$0")/config.sh"

SUB_ID=$(az account show --query id -o tsv)
ACR_NAME="${ACR_NAME:-acrsqlapi${SUB_ID:0:8}}"   # must be globally unique

az provider register -n Microsoft.App --wait
az provider register -n Microsoft.ContainerRegistry --wait

az group show -n "$APP_RG" -o none 2>/dev/null || az group create -n "$APP_RG" -l "$LOCATION" -o none
RG_LOCATION=$(az group show -n "$APP_RG" --query location -o tsv)

az acr show -g "$APP_RG" -n "$ACR_NAME" -o none 2>/dev/null ||
  az acr create -g "$APP_RG" -n "$ACR_NAME" --sku Basic -o none

# Same name as identityName in infra/main.bicep.
PRINCIPAL_ID=$(az identity create -g "$APP_RG" -n id-sql-reader -l "$RG_LOCATION" --query principalId -o tsv)

az role assignment create \
  --assignee-object-id "$PRINCIPAL_ID" --assignee-principal-type ServicePrincipal \
  --role AcrPull --scope "$(az acr show -n "$ACR_NAME" --query id -o tsv)" -o none

echo "Add GitHub variable: ACR_NAME=$ACR_NAME"
