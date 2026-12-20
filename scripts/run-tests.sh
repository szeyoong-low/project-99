#!/usr/bin/env bash
set -euo pipefail

# Pre: must run from project root

# Recreate the containers so that they load the current config:
# Prometheus and Blackbox don't reload a changed file on their own.
docker compose up -d --force-recreate

./scripts/backfill-rules.sh

# Bats runs in a container on the Compose network, so it reaches the
# stack by service name.
docker compose run --rm bats

# Test Grafana dashboard exporting.
#
# Cannot be run as a bats test as the image does not have Docker.
# Runs after Bats, whose data source health check waits until Grafana is up,
# so the dashboards have been provisioned by now.

EXPORT_DIR=$(mktemp -d)
trap 'rm -rf "$EXPORT_DIR"' EXIT
./scripts/export-dashboards.sh "$EXPORT_DIR"
diff -r "$EXPORT_DIR" "./src/grafana/dashboards/"
