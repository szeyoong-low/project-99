#!/usr/bin/env bash
set -euo pipefail
shopt -s nullglob

# Pre: run from the project root, with a `.env` file in place.
# The stack need not be running: each check starts a one-off container.

# Globs expand on the host (the image has no shell), so match the host
# paths, then map them to where compose.yaml mounts them in the container.
rules=(src/prometheus/rules/*.yml)
tests=(test/prometheus/*.test.yml)

# With nullglob, a glob that matches nothing leaves an empty array.
(( ${#rules[@]} )) || { echo "error: no files match src/prometheus/rules/*.yml" >&2; exit 1; }
(( ${#tests[@]} )) || { echo "error: no files match test/prometheus/*.test.yml" >&2; exit 1; }

# No @ modifier in a rule: the backfill evaluates rules as range queries,
# where @ end() is the end of each block, not the evaluation time.
# A @ after a # is in a comment, so it's allowed.
if grep -nE '^[^#]*@' "${rules[@]}" >&2; then
    echo "error: a rule uses the @ modifier (see the comment in london-day.yml)" >&2
    exit 1
fi

production_config=$(docker compose --env-file .env.production config --format json)

assert_production() {
    local message=$1 filter=$2
    docker compose run --rm -T --no-deps jq -e "$filter" \
        <<<"$production_config" >/dev/null ||
        { echo "error: in production, $message" >&2; exit 1; }
}

assert_production "only Caddy may publish ports, 80 and 443" '
    [.services | to_entries[] | .key as $s | .value.ports[]? | "\($s):\(.published)"]
    | sort == ["caddy:443", "caddy:80"]'

assert_production "data must be strict bind mounts on the data disk" '
    [.services[].volumes[]? | select(.source | startswith("/data/"))]
    | (map(.source) | sort) == ["/data/caddy", "/data/prometheus"]
      and all(.bind.create_host_path == false)'

assert_production "Blackbox must use config.yml, not the dev config" '
    .services.blackbox.command == ["--config.file=/etc/blackbox_exporter/config.yml"]'

docker compose run --rm --no-deps \
    caddy validate --config /etc/caddy/Caddyfile

docker compose run --rm --no-deps \
    --entrypoint promtool prometheus \
    check config --lint-fatal \
    /etc/prometheus/prometheus.yml

docker compose run --rm --no-deps \
    blackbox --config.check \
    --config.file=/etc/blackbox_exporter/config.yml

docker compose run --rm --no-deps \
    blackbox --config.check \
    --config.file=/etc/blackbox_exporter/config.dev.yml

# Blackbox can't expand environment variables in its config, so there are two
# files. They must be identical apart from the User-Agent.
diff -u \
    <(sed 's/User-Agent: doc-status$/User-Agent: doc-status-dev-X/' src/blackbox/config.yml) \
    <(sed -E 's/(User-Agent: doc-status-dev-).+$/\1X/' src/blackbox/config.dev.yml) >&2 ||
    { echo "error: the Blackbox configs may only differ in their User-Agent" >&2; exit 1; }

docker compose run --rm --no-deps \
    --entrypoint promtool prometheus \
    check rules --lint-fatal \
    "${rules[@]/#src\/prometheus/\/etc\/prometheus}"

docker compose run --rm --no-deps \
    --entrypoint promtool prometheus \
    test rules \
    "${tests[@]/#test\/prometheus/\/test\/prometheus}"

# Each run is a new container, but .terraform/ stays in infra/ between runs.
# Runs as the host user, so that they own .terraform/.
# --build, because `run` alone never rebuilds after a Dockerfile change.
tofu() {
    docker compose run --rm --build --user "$(id -u):$(id -g)" tofu "$@"
}

tofu fmt -check -diff -recursive
# Validating needs the providers but not the state, so no credentials.
tofu init -backend=false -input=false -lockfile=readonly
tofu validate
