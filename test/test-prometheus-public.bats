#!/usr/bin/env bats
# Integration tests for Prometheus's public interface: read-only, through
# Caddy, under /prometheus/.
# Run with scripts/run-tests.sh, which starts the stack and runs Bats
# in a container on the Compose network.

load test_helper

PUBLIC_PROMETHEUS_URL="$BASE_URL/prometheus"

@test "GET of a query returns 200" {
  assert_status "$SUCCESS" "$PUBLIC_PROMETHEUS_URL/api/v1/query?query=up"
}

@test "POST of a query returns 200" {
  assert_status "$SUCCESS" "$PUBLIC_PROMETHEUS_URL/api/v1/query" \
    --post-data "query=up"
}

# Checks the page's title too, as Grafana also answers 200 on this host.
@test "the Prometheus UI loads" {
  assert_status "$SUCCESS" "$PUBLIC_PROMETHEUS_URL/query"
  wget --no-check-certificate -qO- "$PUBLIC_PROMETHEUS_URL/query" |
    grep -qF "<title>Prometheus"
}

# The UI fetches this to tell whether Prometheus has started.
@test "the readiness check that the UI needs returns 200" {
  assert_status "$SUCCESS" "$PUBLIC_PROMETHEUS_URL/-/ready"
}

@test "deleting series is forbidden" {
  assert_status "$FORBIDDEN" \
    "$PUBLIC_PROMETHEUS_URL/api/v1/admin/tsdb/delete_series" --post-data ""
}

@test "reloading the config is forbidden" {
  assert_status "$FORBIDDEN" "$PUBLIC_PROMETHEUS_URL/-/reload" --post-data ""
}

# Prometheus itself refuses a reload with 403, so the test above passes even
# if Caddy lets it through. It answers this one with 200, so only Caddy can
# refuse it.
@test "other management endpoints are forbidden" {
  assert_status "$FORBIDDEN" "$PUBLIC_PROMETHEUS_URL/-/healthy"
}

@test "remote write is forbidden" {
  assert_status "$FORBIDDEN" "$PUBLIC_PROMETHEUS_URL/api/v1/write" \
    --post-data ""
}

@test "OTLP write is forbidden" {
  assert_status "$FORBIDDEN" "$PUBLIC_PROMETHEUS_URL/api/v1/otlp/v1/metrics" \
    --post-data ""
}

# Loads 2 million samples, over --query.max-samples but far below its default
# of 50 million. The subquery makes its own samples, so the test doesn't depend
# on stored data. A query stopped by --query.timeout would get 503 instead.
@test "a huge query fails fast" {
  assert_status "$UNPROCESSABLE" "$PUBLIC_PROMETHEUS_URL/api/v1/query" \
    --post-data "query=count_over_time(vector(1)[2000000s:1s])"
}
