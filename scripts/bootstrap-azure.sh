#!/usr/bin/env bash
set -euo pipefail

# Pre: run from project root, with the Azure CLI installed
# Note: this script is idempotent

source ./.env

# Requests a token, so an expired session is caught too
if ! az account get-access-token --tenant "${AZURE_TENANT_ID:?}" --output none 2>/dev/null; then
  az login --tenant "$AZURE_TENANT_ID" --output none
fi
az account set --subscription "${AZURE_SUBSCRIPTION_ID:?}"
