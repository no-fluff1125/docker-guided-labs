"""Connects to the database. The app and the migration job both use this."""
import os
from pathlib import Path

import psycopg2


def read_secret(name):
    """Reads the file named in <NAME>_FILE if that's set. Otherwise uses the variable <NAME>."""
    path = os.environ.get(f"{name}_FILE")
    return Path(path).read_text().strip() if path else os.environ[name]


def connect():
    connection = psycopg2.connect(
        host=os.environ["DB_HOST"],
        user=os.environ["DB_USER"],
        dbname=os.environ["DB_NAME"],
        password=read_secret("DB_PASSWORD"),
        connect_timeout=5,
    )
    connection.autocommit = True
    return connection
