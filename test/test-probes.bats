#!/usr/bin/env bats
# Integration tests for the probing stack.
# Run with src/scripts/run-tests.sh, which starts the stack and runs Bats
# in a container on the Compose network.

PROMETHEUS_URL=http://prometheus:9090
# The scrape interval is 1m, so the first scrape can take up to a minute.
TIMEOUT_SECONDS=90
POLL_INTERVAL_SECONDS=2

setup_file() {
  # Count only series with samples from this run, not those kept in the volume.
  SINCE=$(date +%s)
  DEADLINE=$((SINCE + TIMEOUT_SECONDS))
  export SINCE DEADLINE
}

# Polls Prometheus until a probe_success series exists for the Service,
# or the deadline passes. Checks that the series exists, not that it equals 1,
# so the test doesn't fail when a Service is down.
has_probe_series() {
  local service=$1
  until wget -qO- "$PROMETHEUS_URL/api/v1/series?match[]=probe_success&start=$SINCE" |
    grep -q "\"service\":\"$service\""; do
    (($(date +%s) < DEADLINE)) || return 1
    sleep "$POLL_INTERVAL_SECONDS"
  done
}

@test "gitlab has a probe_success series" {
  has_probe_series gitlab
}

@test "labts has a probe_success series" {
  has_probe_series labts
}

@test "scientia has a probe_success series" {
  has_probe_series scientia
}
