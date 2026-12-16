#!/usr/bin/env bash
# Creates the Azure SQL server and database. The GitHub app becomes the Entra admin,
# so the workflow can create database users. Run 01-setup-github-oidc.sh first.
set -euo pipefail
source "$(dirname "$0")/config.sh"

SUB_ID=$(az account show --query id -o tsv)
# Server names are globally unique; derive a stable one from the subscription ID.
SQL_SERVER="${SQL_SERVER:-sql-devops-${SUB_ID:0:8}}"
SP_OID=$(az ad sp list --display-name "$APP_NAME" --query "[0].id" -o tsv)
[[ -n "$SP_OID" ]] || { echo "Run 01-setup-github-oidc.sh first" >&2; exit 1; }

az group create -n "$SQL_RG" -l "$LOCATION" -o none

if ! az sql server show -g "$SQL_RG" -n "$SQL_SERVER" -o none 2>/dev/null; then
  az sql server create -g "$SQL_RG" -n "$SQL_SERVER" -l "$LOCATION" \
    --enable-ad-only-auth \
    --external-admin-principal-type Application \
    --external-admin-name "$APP_NAME" \
    --external-admin-sid "$SP_OID" \
    --minimal-tls-version 1.2 -o none
fi

az sql db show -g "$SQL_RG" -s "$SQL_SERVER" -n "$SQL_DB" -o none 2>/dev/null ||
  az sql db create -g "$SQL_RG" -s "$SQL_SERVER" -n "$SQL_DB" --service-objective Basic -o none

echo "Add GitHub repository variable: SQL_SERVER_NAME=$SQL_SERVER"
