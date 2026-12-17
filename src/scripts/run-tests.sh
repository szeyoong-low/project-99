#!/usr/bin/env bash
set -euo pipefail

# Pre: must run from project root

# Recreate the containers so that they load the current config:
# Prometheus and Blackbox don't reload a changed file on their own.
docker compose up -d --force-recreate

# Bats runs in a container on the Compose network, so it reaches the
# stack by service name.
docker compose run --rm bats
