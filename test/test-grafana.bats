#!/usr/bin/env bats
# Integration tests for grafana with its data source configured and public API.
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

# Public interface smoke test

SUCCESS="200 OK"
REFUSED="401 Unauthorized|403 Forbidden"
JSON_HEADER=(--header "Content-Type: application/json")
HTTP_VERSION="HTTP/1.1"

NAMESPACE=default
DASHBOARD_NAME=probes
DASHBOARDS="/apis/dashboard.grafana.app/v2/namespaces/$NAMESPACE/dashboards"

assert_status() {
  local expected=$1 endpoint=${2#/}
  shift 2
  run wget -S -O /dev/null "$@" "$GRAFANA_URL/$endpoint"
  grep -qE "$HTTP_VERSION ($expected)" <<<"$output" || {
    echo "expected: $expected"
    echo "got: $(grep -m1 "$HTTP_VERSION" <<<"$output" || echo "$output")"
    return 1
  }
}

@test "anonymous GET of the Probes dashboard returns 200" {
  assert_status "$SUCCESS" "$DASHBOARDS/$DASHBOARD_NAME"
}

@test "anonymous creation of a dashboard is refused" {
  assert_status "$REFUSED" "$DASHBOARDS" "${JSON_HEADER[@]}" \
    --post-data '{
      "apiVersion": "dashboard.grafana.app/v2",
      "kind": "Dashboard",
      "metadata": {"name": "test"},
      "spec": {"title": "test"}
    }'
}

@test "logging in as admin with the password admin fails" {
  assert_status "$REFUSED" /login "${JSON_HEADER[@]}" \
    --post-data '{"user":"admin","password":"admin"}'
}

@test "logging in as admin with the password from the secret file succeeds" {
  local password
  password=$(</run/secrets/grafana_admin_password)
  assert_status "$SUCCESS" /login "${JSON_HEADER[@]}" \
    --post-data "{\"user\":\"admin\",\"password\":\"$password\"}"
}

@test "signing up is refused" {
  assert_status "$REFUSED" /api/user/signup "${JSON_HEADER[@]}" \
    --post-data '{"email":"test@example.com"}'
}
