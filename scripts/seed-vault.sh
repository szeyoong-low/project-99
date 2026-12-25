#!/usr/bin/env bash
set -euo pipefail

# Pre: scripts/bootstrap-azure.sh has run, and you are still logged in to Azure
# Note: this script is idempotent. It skips a secret that already exists.
# To rotate one, run `az keyvault secret set` by hand, which adds a new version.

readonly KEYVAULT_NAME="kv-doc-status-bootstrap"
readonly DOCKERHUB_TOKEN_NAME="dockerhub-token"
readonly GRAFANA_PASSWORD_NAME="grafana-admin-password"

# An assignment, so a failed listing stops the script instead of looking empty
existing="$(az keyvault secret list --vault-name "$KEYVAULT_NAME" \
  --query "[].name" -o tsv)"

secret_exists() {
  grep -qxF "$1" <<< "$existing"
}

# No output, because `secret set` prints the value back
set_secret() {
  az keyvault secret set --vault-name "$KEYVAULT_NAME" \
    --name "$1" --value "$2" --output none
  echo "$1: set"
}

if secret_exists "$DOCKERHUB_TOKEN_NAME"; then
  echo "$DOCKERHUB_TOKEN_NAME: already exists, skipped"
else
  read -rsp "Docker Hub token (read-only, for the VM): " token
  echo
  set_secret "$DOCKERHUB_TOKEN_NAME" "${token:?must not be empty}"
fi

if secret_exists "$GRAFANA_PASSWORD_NAME"; then
  echo "$GRAFANA_PASSWORD_NAME: already exists, skipped"
else
  password="$(openssl rand -base64 32)"
  set_secret "$GRAFANA_PASSWORD_NAME" "$password"
fi
