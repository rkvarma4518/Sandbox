"""Small API on Azure SQL, signing in with a user-assigned managed identity (no passwords)."""
import os
from contextlib import contextmanager

import mssql_python
from flask import Flask, jsonify

app = Flask(__name__)

SAMPLE_ITEMS = [("Keyboard", 10), ("Mouse", 25), ("Monitor", 5)]


@contextmanager
def database():
    """Open a connection, commit on success, and always close it."""
    conn = mssql_python.connect(
        f"Server=tcp:{os.environ['SQL_SERVER']},1433;"
        f"Database={os.environ['SQL_DATABASE']};"
        "Authentication=ActiveDirectoryMSI;"
        f"UID={os.environ['AZURE_CLIENT_ID']};"  # selects the user-assigned identity
        "Encrypt=yes;"
    )
    try:
        yield conn.cursor()
        conn.commit()
    finally:
        conn.close()  # uncommitted work is rolled back


@app.get("/")
def health():
    return jsonify(status="ok")


@app.post("/setup")
def setup():
    """Create the table and insert the sample rows. Safe to call more than once."""
    with database() as cursor:
        cursor.execute("""
            IF OBJECT_ID(N'dbo.items', N'U') IS NULL
                CREATE TABLE dbo.items (
                    id       INT IDENTITY(1,1) PRIMARY KEY,
                    name     NVARCHAR(100) NOT NULL UNIQUE,
                    quantity INT NOT NULL
                )
        """)
        for name, quantity in SAMPLE_ITEMS:
            cursor.execute(
                """
                INSERT INTO dbo.items (name, quantity)
                SELECT ?, ?
                WHERE NOT EXISTS (
                    SELECT 1 FROM dbo.items WITH (UPDLOCK, HOLDLOCK) WHERE name = ?
                )
                """,
                (name, quantity, name),
            )
    return jsonify(status="ready")


@app.get("/items")
def items():
    with database() as cursor:
        cursor.execute("SELECT id, name, quantity FROM dbo.items ORDER BY id")
        rows = cursor.fetchall()
    return jsonify([{"id": r[0], "name": r[1], "quantity": r[2]} for r in rows])
