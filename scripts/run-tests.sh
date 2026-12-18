#!/usr/bin/env bash
set -euo pipefail

# Pre: must run from project root

# Recreate the containers so that they load the current config:
# Prometheus and Blackbox don't reload a changed file on their own.
docker compose up -d --force-recreate

# Bats runs in a container on the Compose network, so it reaches the
# stack by service name.
docker compose run --rm bats

# Test Grafana dashboard exporting.
#
# Cannot be run as a bats test as the image does not have Docker.
# Runs at the end so that the dashboard has been provisioned during Grafana's
# integration test.

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT
./scripts/export-dashboard.sh "$TMP"
diff -r "$TMP" "./src/grafana/dashboards/"
