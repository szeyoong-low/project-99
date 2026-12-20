#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

# Pre: run from the project root, with a `.env` file in place.
# The stack need not be running: each check starts a one-off container.

# Globs expand on the host (the image has no shell), so match the host
# paths, then map them to where compose.yaml mounts them in the container.
rules=(src/prometheus/rules/*.yml)
tests=(test/prometheus/*.test.yml)

# With nullglob, a glob that matches nothing leaves an empty array.
(( ${#rules[@]} )) || { echo "error: no files match src/prometheus/rules/*.yml" >&2; exit 1; }
(( ${#tests[@]} )) || { echo "error: no files match test/prometheus/*.test.yml" >&2; exit 1; }

docker compose run --rm --no-deps \
    --entrypoint promtool prometheus \
    check config --lint-fatal \
    /etc/prometheus/prometheus.yml

docker compose run --rm --no-deps \
    blackbox --config.check \
    --config.file=/etc/blackbox_exporter/config.yml

docker compose run --rm --no-deps \
    --entrypoint promtool prometheus \
    check rules --lint-fatal \
    "${rules[@]/#src\/prometheus/\/etc\/prometheus}"

docker compose run --rm --no-deps \
    --entrypoint promtool prometheus \
    test rules \
    "${tests[@]/#test\/prometheus/\/test\/prometheus}"
