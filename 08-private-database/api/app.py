"""A small notes API. It connects to the database as soon as it starts, and crashes if it can't."""
import os

import psycopg2
from flask import Flask, jsonify

db = psycopg2.connect(
    host=os.environ.get("DB_HOST", "localhost"),
    user="postgres",
    password=os.environ["DB_PASSWORD"],
    dbname="postgres",
    connect_timeout=5,
)
db.autocommit = True
with db.cursor() as cur:
    cur.execute("CREATE TABLE IF NOT EXISTS notes (id serial PRIMARY KEY, body text NOT NULL)")
    cur.execute("SELECT count(*) FROM notes")
    if cur.fetchone()[0] == 0:
        cur.execute("INSERT INTO notes (body) VALUES ('buy milk'), ('learn Docker networks')")

app = Flask(__name__)


@app.get("/notes")
def notes():
    with db.cursor() as cur:
        cur.execute("SELECT body FROM notes ORDER BY id")
        return jsonify([row[0] for row in cur.fetchall()])


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)
