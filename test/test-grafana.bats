#!/usr/bin/env bats
# Integration tests for grafana with its data source configured.
# Run with scripts/run-tests.sh, which starts the stack and runs Bats
# in a container on the Compose network.

load test_helper

TIMEOUT_SECONDS=90
POLL_INTERVAL_SECONDS=5

setup_file() {
  DEADLINE=$(($(date +%s) + TIMEOUT_SECONDS))
  export DEADLINE
}

data_source_healthy() {
  local data_source=$1
  until wget -qO- "$GRAFANA_URL/api/datasources/uid/$data_source/health" |
    grep -q "\"status\":\"OK\""; do
    (($(date +%s) < DEADLINE)) || return 1
    sleep "$POLL_INTERVAL_SECONDS"
  done
}

@test "grafana connected to prometheus" {
  data_source_healthy prometheus
}
