#!/usr/bin/env bash
set -euo pipefail

docker_run_onetime () {
    docker compose run --rm --no-deps "$@"
}
