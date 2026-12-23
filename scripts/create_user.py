"""Run by the pipeline: creates the table and a least-privilege user for the app."""
import os
import struct
import time
import uuid
import pyodbc

name = os.environ["IDENTITY_NAME"]
sid = "0x" + uuid.UUID(os.environ["IDENTITY_CLIENT_ID"]).bytes_le.hex()
raw = os.environ["SQL_TOKEN"].encode("utf-16-le")

for attempt in range(10):
    try:
        conn = pyodbc.connect(
            "Driver={ODBC Driver 18 for SQL Server};"
            f"Server=tcp:{os.environ['SQL_SERVER']},1433;Database=appdb;Encrypt=yes;",
            attrs_before={1256: struct.pack("<I", len(raw)) + raw},
            autocommit=True, timeout=60,
        )
        break
    except pyodbc.Error as error:
        # new firewall rules and admins can take a while to apply
        if attempt == 9:
            raise
        print(f"Retrying: {error}")
        time.sleep(30)
cur = conn.cursor()
cur.execute("""
IF OBJECT_ID('dbo.visits') IS NULL
CREATE TABLE dbo.visits (
    id INT IDENTITY PRIMARY KEY,
    message NVARCHAR(100) NOT NULL,
    created_at DATETIME2 DEFAULT SYSUTCDATETIME())
""")
# Recreate the user if the identity was recreated and its SID changed
cur.execute(f"""
IF EXISTS (SELECT 1 FROM sys.database_principals WHERE name = '{name}' AND sid <> {sid})
    DROP USER [{name}];
IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = '{name}')
    CREATE USER [{name}] WITH SID = {sid}, TYPE = E;
""")
cur.execute(f"GRANT SELECT, INSERT ON dbo.visits TO [{name}];")
print(f"User {name} can read and insert dbo.visits")
