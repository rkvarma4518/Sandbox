import os
import struct

import pyodbc
from azure.identity import ManagedIdentityCredential
from flask import Flask, redirect, render_template_string, request

app = Flask(__name__)

SERVER = os.environ["SQL_SERVER"]
DATABASE = os.environ["SQL_DATABASE"]
CLIENT_ID = os.environ["AZURE_CLIENT_ID"]  # user-assigned managed identity

credential = ManagedIdentityCredential(client_id=CLIENT_ID)


def get_conn():
    token = credential.get_token("https://database.windows.net/.default").token
    raw = token.encode("utf-16-le")
    token_struct = struct.pack(f"<I{len(raw)}s", len(raw), raw)
    return pyodbc.connect(
        f"Driver={{ODBC Driver 18 for SQL Server}};Server=tcp:{SERVER},1433;"
        f"Database={DATABASE};Encrypt=yes;TrustServerCertificate=no;",
        attrs_before={1256: token_struct},  # SQL_COPT_SS_ACCESS_TOKEN
    )


PAGE = """
<h2>Notes (Azure SQL via Managed Identity)</h2>
<form method="post" action="/add">
  <input name="text" maxlength="400" required>
  <button>Add</button>
</form>
<ul>{% for r in rows %}<li>{{ r.Id }} - {{ r.Text }} ({{ r.CreatedAt }})</li>{% endfor %}</ul>
"""


@app.get("/")
def index():
    with get_conn() as c:
        rows = c.cursor().execute(
            "SELECT TOP 50 Id, Text, CreatedAt FROM dbo.Notes ORDER BY Id DESC"
        ).fetchall()
    return render_template_string(PAGE, rows=rows)


@app.post("/add")
def add():
    with get_conn() as c:
        c.cursor().execute("INSERT INTO dbo.Notes (Text) VALUES (?)", request.form["text"])
        c.commit()
    return redirect("/")
