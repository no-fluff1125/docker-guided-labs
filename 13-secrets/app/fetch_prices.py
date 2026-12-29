"""Stands in for a download from a partner. It only works with a token."""
import os
import sys
from pathlib import Path

build_secret = Path("/run/secrets/api_token")
token = build_secret.read_text().strip() if build_secret.exists() else os.environ.get("API_TOKEN", "")
if not token:
    sys.exit("error: no token. Use a build secret called api_token.")
Path("prices.json").write_text('{"coffee": 3.50}\n')
print("price list downloaded")
