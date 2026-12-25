#!/usr/bin/env bash
set -euo pipefail

# Pre: run from project root, with the Azure CLI installed
# Note: this script is idempotent

source ./.env

readonly BOOTSTRAP_RESOURCE_GROUP_NAME="rg-doc-status-bootstrap"
readonly PRODUCTION_RESOURCE_GROUP_NAME="rg-doc-status-production"
readonly STATE_STORAGE_ACCOUNT_NAME="stdocstatustofu"
readonly OPENTOFU_STORAGE_CONTAINER_NAME="opentofu"
readonly KEYVAULT_NAME="kv-doc-status-bootstrap"
readonly VM_IDENTITY_NAME="id-doc-status-vm"
readonly DEPLOY_IDENTITY_NAME="id-doc-status-deploy"
readonly DEPLOY_FEDERATED_CREDENTIAL="github-production"

readonly STATE_STORAGE_RETENTION_DAYS=30

# For OIDC. `gh api repos/szeyoong-low/project-99/actions/oidc/customization/sub`
readonly GITHUB_SUBJECT="repo:szeyoong-low@155276011/project-99@1496658933:environment:production"

# Usage: assign_role <User|ServicePrincipal> <principal ID> <role> <scope>
assign_role() {
  az role assignment create --assignee-principal-type "$1" \
    --assignee-object-id "$2" --role "$3" --scope "$4"
}

# Requests a token, so an expired session is caught too
if ! az account get-access-token --tenant "${AZURE_TENANT_ID:?}" --output none 2>/dev/null; then
  az login --tenant "${AZURE_TENANT_ID:?}" --output none
fi
az account set --subscription "${AZURE_SUBSCRIPTION_ID:?}"

# The last five are for infra/: the deploy identity can't register providers
for provider in Microsoft.Storage Microsoft.KeyVault Microsoft.ManagedIdentity \
    Microsoft.Compute Microsoft.Network Microsoft.DataProtection Microsoft.Consumption \
    Microsoft.Insights; do
  az provider register --namespace "$provider" --wait
done

az group create -n "$BOOTSTRAP_RESOURCE_GROUP_NAME" -l "${AZURE_REGION:?}"

# Made here so the deploy identity can be given a role on it
az group create -n "$PRODUCTION_RESOURCE_GROUP_NAME" -l "${AZURE_REGION:?}"

# No account keys, use Entra ID (ADR-0007)
az storage account create -n "$STATE_STORAGE_ACCOUNT_NAME" \
  -g "$BOOTSTRAP_RESOURCE_GROUP_NAME" --sku Standard_LRS \
  --allow-shared-key-access false --allow-blob-public-access false

az storage account blob-service-properties update \
  -n "$STATE_STORAGE_ACCOUNT_NAME" -g "$BOOTSTRAP_RESOURCE_GROUP_NAME" \
  --enable-versioning true \
  --enable-delete-retention true \
  --delete-retention-days "$STATE_STORAGE_RETENTION_DAYS" \
  --enable-container-delete-retention true \
  --container-delete-retention-days "$STATE_STORAGE_RETENTION_DAYS"

# Unlike `container`, container-rm needs no account key
az storage container-rm create -n "$OPENTOFU_STORAGE_CONTAINER_NAME" \
  --storage-account "$STATE_STORAGE_ACCOUNT_NAME" \
  -g "$BOOTSTRAP_RESOURCE_GROUP_NAME"

if [[ -z "$(az keyvault list -g "$BOOTSTRAP_RESOURCE_GROUP_NAME" \
    --query "[?name=='$KEYVAULT_NAME'].name" -o tsv)" ]]; then
  az keyvault create --name "$KEYVAULT_NAME" \
    --resource-group "$BOOTSTRAP_RESOURCE_GROUP_NAME" \
    --enable-rbac-authorization true
fi

az identity create -n "$VM_IDENTITY_NAME" -g "$BOOTSTRAP_RESOURCE_GROUP_NAME"

# A managed identity, as Imperial's tenant blocks app registrations
az identity create -n "$DEPLOY_IDENTITY_NAME" -g "$BOOTSTRAP_RESOURCE_GROUP_NAME"

# Only jobs in the repo's production environment can sign in as it
az identity federated-credential create -n "$DEPLOY_FEDERATED_CREDENTIAL" \
  --identity-name "$DEPLOY_IDENTITY_NAME" -g "$BOOTSTRAP_RESOURCE_GROUP_NAME" \
  --issuer https://token.actions.githubusercontent.com \
  --subject "$GITHUB_SUBJECT" \
  --audiences api://AzureADTokenExchange

user_id="$(az ad signed-in-user show --query id -o tsv)"

vm_id="$(az identity show -n "$VM_IDENTITY_NAME" \
  -g "$BOOTSTRAP_RESOURCE_GROUP_NAME" --query principalId -o tsv)"

deploy_id="$(az identity show -n "$DEPLOY_IDENTITY_NAME" \
  -g "$BOOTSTRAP_RESOURCE_GROUP_NAME" --query principalId -o tsv)"

subscription_scope="/subscriptions/${AZURE_SUBSCRIPTION_ID:?}"

bootstrap_scope="$subscription_scope/resourceGroups/$BOOTSTRAP_RESOURCE_GROUP_NAME"

production_scope="$subscription_scope/resourceGroups/$PRODUCTION_RESOURCE_GROUP_NAME"

state_scope="$(az storage container-rm show -n "$OPENTOFU_STORAGE_CONTAINER_NAME" \
  --storage-account "$STATE_STORAGE_ACCOUNT_NAME" \
  -g "$BOOTSTRAP_RESOURCE_GROUP_NAME" --query id -o tsv)"

vault_scope="$(az keyvault show -n "$KEYVAULT_NAME" \
  -g "$BOOTSTRAP_RESOURCE_GROUP_NAME" --query id -o tsv)"

vm_identity_scope="$(az identity show -n "$VM_IDENTITY_NAME" \
  -g "$BOOTSTRAP_RESOURCE_GROUP_NAME" --query id -o tsv)"

# You: run OpenTofu from a laptop, and seed the vault
assign_role User "$user_id" "Storage Blob Data Contributor" "$state_scope"
assign_role User "$user_id" "Key Vault Secrets Officer" "$vault_scope"

# The VM: read the secrets
assign_role ServicePrincipal "$vm_id" "Key Vault Secrets User" "$vault_scope"

# The pipeline: run OpenTofu, attach the VM's identity, and set the budget
assign_role ServicePrincipal "$deploy_id" "Storage Blob Data Contributor" "$state_scope"
assign_role ServicePrincipal "$deploy_id" "Contributor" "$production_scope"
assign_role ServicePrincipal "$deploy_id" "Reader" "$bootstrap_scope"
assign_role ServicePrincipal "$deploy_id" "Managed Identity Operator" "$vm_identity_scope"
assign_role ServicePrincipal "$deploy_id" "Cost Management Contributor" "$subscription_scope"
