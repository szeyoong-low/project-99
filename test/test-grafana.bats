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

# Public interface smoke test, through Caddy

REFUSED="401 Unauthorized|$FORBIDDEN"
JSON_HEADER=(--header "Content-Type: application/json")

NAMESPACE=default
DASHBOARD_NAME=imperial-doc-services
DASHBOARDS="$BASE_URL/apis/dashboard.grafana.app/v2/namespaces/$NAMESPACE/dashboards"

@test "http redirects to https" {
  assert_status "$REDIRECT" "http://${SITE_DOMAIN:?}/"
  grep -qF "Location: $BASE_URL/" <<<"$output"
}

@test "anonymous GET of the Imperial DoC services dashboard returns 200" {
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
  assert_status "$REFUSED" "$BASE_URL/login" "${JSON_HEADER[@]}" \
    --post-data '{"user":"admin","password":"admin"}'
}

# Note: this test only works locally as the remote instance is given a different
# password.
@test "logging in as admin with the password from the secret file succeeds" {
  local password
  password=$(</run/secrets/grafana_admin_password)
  assert_status "$SUCCESS" "$BASE_URL/login" "${JSON_HEADER[@]}" \
    --post-data "{\"user\":\"admin\",\"password\":\"$password\"}"
}

@test "signing up is refused" {
  assert_status "$REFUSED" "$BASE_URL/api/user/signup" "${JSON_HEADER[@]}" \
    --post-data '{"email":"test@example.com"}'
}
