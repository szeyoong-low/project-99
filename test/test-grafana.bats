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

# Grafana takes about 11 s to start, so the tests poll until it reports
# the data source as healthy.
data_source_healthy() {
  local data_source=$1
  wget -qO- "$GRAFANA_URL/api/datasources/uid/$data_source/health" |
    grep -q "\"status\":\"OK\""
}

@test "grafana connected to prometheus" {
  poll_until data_source_healthy prometheus
}
