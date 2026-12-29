#!/usr/bin/env bash
# Stores one random password in AWS Secrets Manager, and lets your server read it.
# Run this in AWS CloudShell, not on the server:
#   INSTANCE=<instance ID, such as i-0123456789abcdef0> bash create-secret.sh
set -euo pipefail
: "${INSTANCE:?Set INSTANCE to the ID of your server. You find it in the EC2 console}"
NAME=docker-labs-db-password ROLE=docker-labs-server

echo "1. Storing a random password"
arn=$(aws secretsmanager create-secret --name "$NAME" --secret-string "$(openssl rand -base64 18)" --query ARN --output text)

echo "2. Creating a role that may read only this one secret"
aws iam create-role --role-name "$ROLE" --assume-role-policy-document \
  '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ec2.amazonaws.com"},"Action":"sts:AssumeRole"}]}' >/dev/null
aws iam put-role-policy --role-name "$ROLE" --policy-name read-one-secret --policy-document \
  "{\"Version\":\"2012-10-17\",\"Statement\":[{\"Effect\":\"Allow\",\"Action\":\"secretsmanager:GetSecretValue\",\"Resource\":\"$arn\"}]}"
aws iam create-instance-profile --instance-profile-name "$ROLE" >/dev/null
aws iam add-role-to-instance-profile --instance-profile-name "$ROLE" --role-name "$ROLE"

echo "3. Giving the role to your server"
sleep 15   # AWS needs a moment before a new role can be used
if ! aws ec2 associate-iam-instance-profile --instance-id "$INSTANCE" --iam-instance-profile Name="$ROLE" >/dev/null; then
  echo "Your server may already have a role. Then add the permission from step 2 to that role instead."; exit 1
fi

echo "4. Letting containers on the server ask for the role (hop limit 2)"
aws ec2 modify-instance-metadata-options --instance-id "$INSTANCE" --http-tokens required --http-put-response-hop-limit 2 >/dev/null
region=$(cut -d: -f4 <<<"$arn")
echo "Done. Your region is $region"
