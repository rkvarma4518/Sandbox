# Container App + Azure SQL with managed identity

## Setup (once per resource group, as subscription Owner)
    az login
    ./setup/bootstrap.sh ORG/REPO

Add the four printed values as GitHub variables (Settings > Secrets and variables > Actions).
Then run the `deploy` workflow. No passwords, portal steps or SQL scripts.

## Permissions
| Who | Rights |
|---|---|
| App identity (`id-app`) | AcrPull on the registry; SELECT and INSERT on dbo.visits |
| Pipeline (`gh-deploy`) | Contributor on the resource group; Entra admin of this SQL server |

The pipeline needs SQL admin to create the table and the app user.

## Recreate
Delete the resource group, run bootstrap.sh again, then run the workflow.
