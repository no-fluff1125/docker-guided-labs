"""A small service that checks its settings when it starts."""
import json
import os
import sys

url = os.environ.get("DATABASE_URL", "")
if not url.startswith("postgres://"):
    sys.exit(f"error: DATABASE_URL must start with postgres:// but it is {url}")
with open("/etc/app/config.json") as f:
    config = json.load(f)
print(f"app is up: {config['name']}, using {url}")
