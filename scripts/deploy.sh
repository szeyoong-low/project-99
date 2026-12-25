#!/usr/bin/env bash
set -euo pipefail

# Pre: run from up-to-date repo root as root user through Azure Run Command

KEYVAULT_NAME="kv-doc-status-bootstrap"
DOCKERHUB_TOKEN_NAME="dockerhub-token"
GRAFANA_PASSWORD_NAME="grafana-admin-password"
GRAFANA_UID=65532

get_secret () {
    az keyvault secret show --vault-name "$KEYVAULT_NAME" --name "$1" \
        --query value --output tsv
}

# As the VM's managed identity, which can read the vault but has no role on
# the subscription. It's the VM's only identity, so there's no need to name it.
az login --identity --allow-no-subscriptions --output none

cp .env.production .env
source .env

install -m 400 -o "$GRAFANA_UID" /dev/null "$GRAFANA_ADMIN_PASSWORD_FILE"
get_secret "$GRAFANA_PASSWORD_NAME" > "$GRAFANA_ADMIN_PASSWORD_FILE"

get_secret "$DOCKERHUB_TOKEN_NAME" |
    docker login dhi.io -u "$DOCKERHUB_USERNAME" --password-stdin
docker compose up -d
# Make sure new config is picked up
docker compose restart caddy blackbox grafana
# Make prometheus reload config at runtime to pick up changes
# https://prometheus.io/docs/prometheus/latest/configuration/configuration/
docker compose kill -s SIGHUP prometheus

./scripts/backfill-rules.sh

# logs to the host, and prints a short verdict.
echo "done"
