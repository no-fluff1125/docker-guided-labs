#!/usr/bin/env bash
# Creates an Azure Key Vault with one random secret, and lets your server read it.
# Run this in Azure Cloud Shell, not on the server:
#   RG=<resource group of the VM> VM=<name of the VM> bash create-vault.sh
set -euo pipefail
: "${RG:?Set RG to the resource group of your VM}"
: "${VM:?Set VM to the name of your VM}"
VAULT=${VAULT:-labs-$(date +%s)}   # the name must be unique in all of Azure

echo "1. Creating the vault $VAULT"
location=$(az vm show --resource-group "$RG" --name "$VM" --query location --output tsv)
az keyvault create --resource-group "$RG" --name "$VAULT" --location "$location" \
  --enable-rbac-authorization true --output none
vault_id=$(az keyvault show --name "$VAULT" --query id --output tsv)

echo "2. Letting you create secrets (being the owner of the vault isn't enough)"
me=$(az ad signed-in-user show --query id --output tsv)
az role assignment create --role "Key Vault Secrets Officer" --scope "$vault_id" \
  --assignee-object-id "$me" --assignee-principal-type User --output none

echo "3. Giving the VM an identity that may only read secrets"
az vm identity assign --resource-group "$RG" --name "$VM" --output none
vm_identity=$(az vm show --resource-group "$RG" --name "$VM" --query identity.principalId --output tsv)
az role assignment create --role "Key Vault Secrets User" --scope "$vault_id" \
  --assignee-object-id "$vm_identity" --assignee-principal-type ServicePrincipal --output none

echo "4. Storing a random password (new roles can take a few minutes, so this may try several times)"
for _ in $(seq 1 30); do
  if az keyvault secret set --vault-name "$VAULT" --name db-password \
    --value "$(openssl rand -base64 18)" --output none 2>/dev/null; then
    echo "Done. The address of your vault is https://$VAULT.vault.azure.net"
    exit 0
  fi
  sleep 10
done
echo "The secret couldn't be stored. Run this to see why:"
echo "az keyvault secret set --vault-name $VAULT --name db-password --value test"
exit 1
