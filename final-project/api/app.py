"""The Team Notes API."""
import json
import os
from pathlib import Path

from flask import Flask, jsonify, request, send_file

from database import connect

db = connect()
with db.cursor() as cur:
    cur.execute("CREATE TABLE IF NOT EXISTS notes (id serial PRIMARY KEY, body text NOT NULL)")
    cur.execute("SELECT count(*) FROM notes")
    if cur.fetchone()[0] == 0:
        cur.execute("INSERT INTO notes (body) VALUES ('Order new chairs'), ('Finish the Docker labs'), ('Call Dana')")

app = Flask(__name__)
searches = []  # for the statistics page


def all_notes():
    with db.cursor() as cur:
        cur.execute("SELECT body FROM notes ORDER BY id")
        return [row[0] for row in cur.fetchall()]


@app.get("/api/notes")
def notes():
    return jsonify(all_notes())


@app.get("/api/search")
def search():
    text = request.args.get("q", "")
    found = [note for note in all_notes() if text.lower() in note.lower()]
    page = f"<h1>Results for {text}</h1>" + "".join(f"<p>{note}</p>" for note in found)
    page = page.ljust(250_000)  # the real page has a lot of styling
    searches.append({"text": text, "page": page})
    return jsonify(found=found, page_size=len(page))


@app.get("/api/stats")
def stats():
    return jsonify(searches=len(searches))


@app.post("/api/export")
def export():
    file = Path("/data/notes.json")
    file.write_text(json.dumps(all_notes()))
    return jsonify(exported=str(file))


@app.get("/api/info")
def info():
    return jsonify(environment=os.environ.get("APP_ENV", "unknown"))


@app.get("/api/help")
def help_text():
    return Path("/app/help/help.txt").read_text(), {"Content-Type": "text/plain; charset=utf-8"}


@app.get("/api/sample")
def sample():
    return send_file("/downloads/sample-notes.tar.gz", mimetype="application/gzip", as_attachment=True)
