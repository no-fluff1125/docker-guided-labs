#!/usr/bin/env bash
# Removes everything that create-secret.sh made. Run it in AWS CloudShell:
#   INSTANCE=<instance ID> bash delete-secret.sh
set -uo pipefail
: "${INSTANCE:?Set INSTANCE to the ID of your server}"
NAME=docker-labs-db-password ROLE=docker-labs-server
id=$(aws ec2 describe-iam-instance-profile-associations --filters "Name=instance-id,Values=$INSTANCE" \
  --query "IamInstanceProfileAssociations[?ends_with(IamInstanceProfile.Arn, '/$ROLE')].AssociationId" --output text)
if [ -n "$id" ]; then aws ec2 disassociate-iam-instance-profile --association-id "$id" >/dev/null; fi
aws iam remove-role-from-instance-profile --instance-profile-name "$ROLE" --role-name "$ROLE"
aws iam delete-instance-profile --instance-profile-name "$ROLE"
aws iam delete-role-policy --role-name "$ROLE" --policy-name read-one-secret
aws iam delete-role --role-name "$ROLE"
aws ec2 modify-instance-metadata-options --instance-id "$INSTANCE" --http-tokens required --http-put-response-hop-limit 1 >/dev/null
aws secretsmanager delete-secret --secret-id "$NAME" --force-delete-without-recovery >/dev/null
echo "Done."
