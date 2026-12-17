# Azure SQL + user-assigned identity, deployed from GitHub with OIDC

| Resource | Resource group |
|---|---|
| SQL server and database | `azure-devops` |
| User-assigned identity | `demo` |

## Steps
Needs Azure CLI and GitHub CLI (both logged in), Owner on the subscription, and permission to register Entra apps.

1. `GITHUB_REPO=owner/repo ./scripts/01-setup-github-oidc.sh`
2. `./scripts/02-create-sql.sh`
3. `./scripts/03-create-registry.sh` (once, as Owner).
4. Add the printed values, including `ACR_NAME`, as GitHub **variables**.
5. Run the **Deploy SQL API** workflow manually. It builds the image, deploys the infrastructure and API, then creates the table and rows.

## API
Code is in `app/`, hosted on Azure Container Apps (scales to zero when idle). The registry (Basic) is billed while it exists.

| Request | What it does |
|---|---|
| `GET /` | Health check |
| `POST /setup` | Creates `dbo.items` and inserts sample rows (safe to repeat) |
| `GET /items` | Lists the rows |

The API has no authentication, so anyone with the URL can call it.

## Access granted
- **Bicep:** Azure `Contributor` role on the database (manage the resource in Azure, not its data).
- **Workflow:** `db_datareader`, `db_datawriter` and `db_ddladmin` inside the database (read, write, create/alter tables). This is T-SQL, which plain Bicep cannot run.

## Notes
- The GitHub app is the SQL Entra admin. For production, use an Entra group containing it and your DBAs.
- The server has Entra-only authentication (no SQL passwords).
- The identity is attached to the Container App and also pulls the image (`AcrPull`). A SQL firewall rule allows Azure services to reach the server.
- `AADSTS700213` at login means the federated subject does not match: copy the subject from the error and rerun step 1 with `SUBJECT='...'`.
- If you change names or resource groups in `scripts/config.sh`, change `env` in the workflow too.
