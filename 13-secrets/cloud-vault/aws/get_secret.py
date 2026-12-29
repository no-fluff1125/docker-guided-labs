"""Reads a secret from AWS Secrets Manager with the role of the server. There's no password anywhere."""
import os
import sys

import boto3
from botocore.exceptions import BotoCoreError, ClientError

name = os.environ.get("SECRET_NAME", "docker-labs-db-password")
region = os.environ.get("AWS_REGION") or sys.exit("Please give the region, for example: -e AWS_REGION=eu-central-1")
try:
    # boto3 asks the server's identity service for the role by itself, and then shows it to Secrets Manager.
    secret = boto3.client("secretsmanager", region_name=region).get_secret_value(SecretId=name)["SecretString"]
except (BotoCoreError, ClientError) as error:
    sys.exit(f"couldn't get the secret: {error}")
print(f"got the secret {name}: {len(secret)} characters (not shown here on purpose)")
