#!/usr/bin/env bats
# Integration tests for the probing stack.
# Run with scripts/run-tests.sh, which starts the stack and runs Bats
# in a container on the Compose network.

PROMETHEUS_URL=http://prometheus:9090
BLACKBOX_URL=http://blackbox:9115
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

# Probes the target with the real http_gitlab module and prints Blackbox's
# metrics. Prometheus's own endpoints serve as fixtures for failing Probes.
probe_with_gitlab_module() {
  wget -qO- "$BLACKBOX_URL/probe?module=http_gitlab&target=$1"
}

# Each failure test also asserts the cause, because probe_success 0 alone
# would also pass on a DNS error, a wrong module name or Blackbox being down.
@test "a redirect is Downtime, not followed" {
  run probe_with_gitlab_module "$PROMETHEUS_URL/"
  [ "$status" -eq 0 ]
  grep -qx 'probe_success 0' <<<"$output"
  grep -qx 'probe_http_status_code 302' <<<"$output"
}

@test "a 200 without the expected text is Downtime" {
  run probe_with_gitlab_module "$PROMETHEUS_URL/-/healthy"
  [ "$status" -eq 0 ]
  grep -qx 'probe_success 0' <<<"$output"
  grep -qx 'probe_failed_due_to_regex 1' <<<"$output"
}
