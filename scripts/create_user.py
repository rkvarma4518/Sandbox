"""Creates the managed identity's database user using the SQL admin login."""
import os
import uuid
import pyodbc

name = os.environ["IDENTITY_NAME"]
# A SQL login can't use FROM EXTERNAL PROVIDER, so set the SID from the client ID
sid = "0x" + uuid.UUID(os.environ["IDENTITY_CLIENT_ID"]).bytes_le.hex()
password = os.environ["SQL_PASSWORD"].replace("}", "}}")

conn = pyodbc.connect(
    "Driver={ODBC Driver 18 for SQL Server};"
    f"Server=tcp:{os.environ['SQL_SERVER']},1433;Database=appdb;"
    f"UID={os.environ['SQL_USER']};PWD={{{password}}};Encrypt=yes;",
    autocommit=True, timeout=60,
)
cur = conn.cursor()
cur.execute(f"""
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = '{name}')
    CREATE USER [{name}] WITH SID = {sid}, TYPE = E;
""")
for role in ("db_datareader", "db_datawriter", "db_ddladmin"):
    cur.execute(f"ALTER ROLE {role} ADD MEMBER [{name}];")
print(f"User {name} is ready")
