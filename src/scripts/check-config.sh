#!/usr/bin/env bash
set -euo pipefail

# Pre: must run `docker compose up -d` from project root

docker compose run --rm --no-deps \
    --entrypoint promtool prometheus \
    check config --lint-fatal \
    /etc/prometheus/prometheus.yml

docker compose run --rm --no-deps \
    blackbox --config.check \
    --config.file=/etc/blackbox_exporter/config.yml
