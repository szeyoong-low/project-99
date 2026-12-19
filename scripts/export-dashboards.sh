#!/usr/bin/env bash
set -euo pipefail

# Export every dashboard from the running Grafana into OUT_DIR, as the files
# that provisioning loads. Usage: export-dashboards.sh [out-dir]
#
# Pre: must be run from project root, with the stack up.

OUT_DIR="${1:-./src/grafana/dashboards}"

# gcx writes into a scratch folder first, so a failed export leaves OUT_DIR
# untouched.
HOST_STAGE=$(mktemp -d)
trap 'rm -rf "$HOST_STAGE"' EXIT
CONTAINER_STAGE=/tmp/out

# As the host user, so the files aren't owned by the image's user.
# --include-managed: provisioned dashboards are skipped without it.
docker compose run --rm --no-deps \
    -v "$HOST_STAGE:$CONTAINER_STAGE" \
    -u "$(id -u):$(id -g)" \
    gcx resources pull dashboards --include-managed \
    -o json -p "$CONTAINER_STAGE"

# gcx exits 0 even when it pulls nothing, so check for files ourselves.
# It writes them into a folder named after the resource's API group.
shopt -s nullglob
files=("$HOST_STAGE"/dashboards.v2.dashboard.grafana.app/*.json)
if ((${#files[@]} == 0)); then
    echo "export-dashboards: gcx exported no dashboards" >&2
    exit 1
fi

# Strip what the server owns: the provisioning annotations change on every
# file change, and labels and namespace aren't ours to set. -T passes the
# file through stdin and stdout, so no mounts or file ownership to manage.
# The shell creates each output file before jq runs, so they also go to the
# scratch folder: a failed jq must not leave an empty file in OUT_DIR.
mkdir "$HOST_STAGE/filtered"
for f in "${files[@]}"; do
    docker compose run --rm --no-deps -T jq \
        'del(.metadata.annotations, .metadata.labels, .metadata.namespace)' \
        <"$f" >"$HOST_STAGE/filtered/$(basename "$f")"
done

# Only now, with every file filtered, touch OUT_DIR.
mkdir -p "$OUT_DIR"
cp "$HOST_STAGE"/filtered/*.json "$OUT_DIR"/
