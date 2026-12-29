"""The whole application."""
import psycopg2
from flask import Flask, jsonify

app = Flask(__name__)


@app.get("/")
def index():
    return jsonify(status="ok", database_driver=psycopg2.__version__)
