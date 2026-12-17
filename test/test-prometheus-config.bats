#!/usr/bin/env bats
# Integration test for the Prometheus storage flags.
# Run with scripts/run-tests.sh, which starts the stack and runs Bats
# in a container on the Compose network.

load test_helper

@test "Prometheus keeps 90 days of data on the volume" {
  run wget -qO- "$PROMETHEUS_URL/api/v1/status/flags"
  grep -qF '"storage.tsdb.path":"/var/prometheus"' <<<"$output"
  grep -qF '"storage.tsdb.retention.time":"90d"' <<<"$output"
}
