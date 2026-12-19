#!/usr/bin/env bash
set -euo pipefail

# Pre: must be run from project root.

HOST_OUT_DIR="${1:-./src/grafana/dashboards/}"
CONTAINER_OUT_DIR=/tmp/out/

docker compose run --rm --no-deps \
    -v "$HOST_OUT_DIR:$CONTAINER_OUT_DIR" \
    -u "$(id -u):$(id -g)" \
    gcx resources pull dashboards \
    -o json -p "$CONTAINER_OUT_DIR"
