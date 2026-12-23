import os
import struct
import pyodbc
from azure.identity import ManagedIdentityCredential
from flask import Flask, jsonify

app = Flask(__name__)
credential = ManagedIdentityCredential(client_id=os.environ["AZURE_CLIENT_ID"])


def connect():
    token = credential.get_token("https://database.windows.net/.default").token
    raw = token.encode("utf-16-le")
    return pyodbc.connect(
        "Driver={ODBC Driver 18 for SQL Server};"
        f"Server=tcp:{os.environ['SQL_SERVER']},1433;"
        f"Database={os.environ['SQL_DATABASE']};Encrypt=yes;",
        # 1256 = SQL_COPT_SS_ACCESS_TOKEN
        attrs_before={1256: struct.pack("<I", len(raw)) + raw},
        timeout=60,
    )


@app.get("/")
def index():
    conn = connect()
    try:
        cur = conn.cursor()
        cur.execute("""
            IF OBJECT_ID('dbo.visits') IS NULL
            CREATE TABLE dbo.visits (
                id INT IDENTITY PRIMARY KEY,
                message NVARCHAR(100) NOT NULL,
                created_at DATETIME2 DEFAULT SYSUTCDATETIME())
        """)
        cur.execute("INSERT INTO dbo.visits (message) VALUES (?)",
                    "Hello from managed identity")
        conn.commit()
        cur.execute("SELECT TOP 10 id, message, created_at FROM dbo.visits ORDER BY id DESC")
        return jsonify([
            {"id": r.id, "message": r.message, "created_at": r.created_at.isoformat()}
            for r in cur.fetchall()
        ])
    finally:
        conn.close()
