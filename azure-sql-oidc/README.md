# Azure SQL + user-assigned identity, deployed from GitHub with OIDC

| Resource | Resource group |
|---|---|
| SQL server and database | `azure-devops` |
| User-assigned identity | `azure-devops-app` |

## Steps
Needs Azure CLI and GitHub CLI (both logged in), Owner on the subscription, and permission to register Entra apps.

1. `GITHUB_REPO=owner/repo ./scripts/01-setup-github-oidc.sh`
2. `./scripts/02-create-sql.sh`
3. Add the four printed values as GitHub repository **variables**.
4. Push to `main`, or run the workflow manually from `main`.

## Access granted
- **Bicep:** Azure `Reader` role on the database (see its settings in Azure, not its data).
- **Workflow:** `db_datareader` inside the database (SELECT on data). This is T-SQL, which plain Bicep cannot run.

## Notes
- The GitHub app is the SQL Entra admin. For production, use an Entra group containing it and your DBAs.
- The server has Entra-only authentication (no SQL passwords).
- To use the identity, attach it to a compute resource (App Service, VM, etc.). To reach the database from it, also allow its network path in the SQL firewall.
- `AADSTS700213` at login means the federated subject does not match: copy the subject from the error and rerun step 1 with `SUBJECT='...'`.
- If you change names or resource groups in `scripts/config.sh`, change `env` in the workflow too.
