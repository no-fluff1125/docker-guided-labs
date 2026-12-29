#!/usr/bin/env bash
# Creates two new secrets, in a folder that only you can open.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p secrets; chmod 700 secrets
random() { head -c 18 /dev/urandom | base64 | tr -d '/+=\n'; }
printf 'pw-%s' "$(random)" > secrets/db_password.txt
printf 'tok-%s' "$(random)" > secrets/api_token.txt
chmod 600 secrets/*.txt
echo "Ready. The new secrets are in the folder 'secrets'."
