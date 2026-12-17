#!/usr/bin/env bats
# Unit tests for the Prometheus config.
# Run with scripts/run-tests.sh, which starts the stack and runs Bats
# in a container on the Compose network.

PROMETHEUS_URL=http://prometheus:9090

@test "Prometheus config is correct" {
    run wget -qO- "$PROMETHEUS_URL/api/v1/status/flags"
    grep -qF '"config.file":"/etc/prometheus/prometheus.yml"' <<<"$output"
    grep -qF '"storage.tsdb.path":"/var/prometheus"' <<<"$output"
    grep -qF '"storage.tsdb.retention.time":"90d"' <<<"$output"
}
