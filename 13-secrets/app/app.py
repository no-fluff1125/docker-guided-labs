"""Connects to the database, says so, and stays up."""
import os
import time
from pathlib import Path

import psycopg2


def read_secret(name):
    """Reads the file named in <NAME>_FILE if that's set. Otherwise uses the variable <NAME>."""
    path = os.environ.get(f"{name}_FILE")
    return Path(path).read_text().strip() if path else os.environ[name]


db = psycopg2.connect(
    host="db", user="postgres", password=read_secret("DB_PASSWORD"), dbname="postgres", connect_timeout=5
)
print(f"connected to the database, running as user {os.getuid()}", flush=True)
while True:
    time.sleep(60)
