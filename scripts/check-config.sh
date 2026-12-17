#!/usr/bin/env bash
set -euo pipefail

# Pre: run from the project root, with a `.env` file in place.
# The stack need not be running: each check starts a one-off container.

docker compose run --rm --no-deps \
    --entrypoint promtool prometheus \
    check config --lint-fatal \
    /etc/prometheus/prometheus.yml

docker compose run --rm --no-deps \
    blackbox --config.check \
    --config.file=/etc/blackbox_exporter/config.yml
