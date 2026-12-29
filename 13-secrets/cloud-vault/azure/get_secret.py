"""Reads a secret from Azure Key Vault with the identity of the VM. There's no password anywhere."""
import json
import os
import sys
import urllib.error
import urllib.parse
import urllib.request

IDENTITY_URL = os.environ.get("IDENTITY_URL", "http://169.254.169.254/metadata/identity/oauth2/token")
VAULT_URL = os.environ["VAULT_URL"].rstrip("/")
SECRET_NAME = os.environ.get("SECRET_NAME", "db-password")


def get_json(url, headers):
    request = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(request, timeout=5) as response:
        return json.load(response)


# Request 1: ask the VM's identity service for a token that Key Vault accepts.
question = urllib.parse.urlencode({"api-version": "2018-02-01", "resource": "https://vault.azure.net"})
try:
    token = get_json(f"{IDENTITY_URL}?{question}", {"Metadata": "true"})["access_token"]
except OSError as error:
    sys.exit(f"no token from the VM's identity service: {error}")

# Request 2: show the token to Key Vault, and get the secret back.
try:
    answer = get_json(f"{VAULT_URL}/secrets/{SECRET_NAME}?api-version=7.4", {"Authorization": f"Bearer {token}"})
except urllib.error.HTTPError as error:
    sys.exit(f"Key Vault said no: {error.code} {error.reason}. Does the VM have the role Key Vault Secrets User?")
except OSError as error:
    sys.exit(f"couldn't reach Key Vault: {error}")

print(f"got the secret {SECRET_NAME}: {len(answer['value'])} characters (not shown here on purpose)")
