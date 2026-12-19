# Shared settings for the Bats suites. Load with `load test_helper`.
# Hostnames are Compose service names: Bats runs on the Compose network.

PROMETHEUS_URL=http://prometheus:9090
GRAFANA_URL=http://grafana:3000

# Runs the given command until it succeeds, or fails once DEADLINE (epoch
# seconds) has passed. Waits POLL_INTERVAL_SECONDS between tries. Each suite
# sets both, as the stack's services take different times to become ready.
poll_until() {
  until "$@"; do
    (($(date +%s) < DEADLINE)) || return 1
    sleep "$POLL_INTERVAL_SECONDS"
  done
}
