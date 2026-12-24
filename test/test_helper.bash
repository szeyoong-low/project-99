# Shared settings for the Bats suites. Load with `load test_helper`.
# Hostnames are Compose service names: Bats runs on the Compose network.

PROMETHEUS_URL=http://prometheus:9090
GRAFANA_URL=http://grafana:3000

# The public interface: Caddy, by its network alias. Caddy issues its own
# certificate for a *.localhost address, and picks the site by hostname, so
# http://caddy wouldn't work.
BASE_URL="https://${LOCAL_DOMAIN:?}"

# Runs the given command until it succeeds, or fails once DEADLINE (epoch
# seconds) has passed. Waits POLL_INTERVAL_SECONDS between tries. Each suite
# sets both, as the stack's services take different times to become ready.
poll_until() {
  until "$@"; do
    (($(date +%s) < DEADLINE)) || return 1
    sleep "$POLL_INTERVAL_SECONDS"
  done
}

# HTTP statuses, as patterns for assert_status.
SUCCESS="200 OK"
REDIRECT="308 Permanent Redirect"
FORBIDDEN="403 Forbidden"
UNPROCESSABLE="422 Unprocessable Entity"
HTTP_VERSION="HTTP/1.1"

# Checks the status of the first response from a URL, before any redirect.
# Extra arguments go to wget, and --post-data makes it a POST. Leaves the
# response headers in $output.
assert_status() {
  local expected=$1 url=$2 first
  shift 2
  # Nothing trusts Caddy's own certificate authority. BusyBox wget has this
  # flag, though its --help doesn't list it.
  run wget --no-check-certificate -S -O /dev/null "$@" "$url"
  first=$(grep -m1 "$HTTP_VERSION" <<<"$output") || first=$output
  grep -qE "$HTTP_VERSION ($expected)" <<<"$first" || {
    echo "expected: $expected"
    echo "got: $first"
    return 1
  }
}
