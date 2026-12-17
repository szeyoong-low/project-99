#!/usr/bin/env bash
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Pre: must first authenticate to container registry via `docker login dhi.io`

PROMETHEUS_IMG=dhi.io/prometheus:3.17.0@sha256:187fe25def08739cb51d06fe48de208d757d2d70f8b12a49abe72be2a1a05e38
BLACKBOX_IMG=dhi.io/blackbox-exporter:0.30.0@sha256:de9c85456deb9eacbad258e61e20d7b40cdb60fdb889d8784cf91bc94b5fec3a

docker run --rm --network none \
    --mount type=bind,src="$SRC/prometheus",dst=/etc/prometheus,readonly \
    --entrypoint promtool "$PROMETHEUS_IMG" \
    check config --lint-fatal \
    /etc/prometheus/prometheus.yml

docker run --rm --network none \
    --mount type=bind,src="$SRC/blackbox",dst=/etc/blackbox_exporter,readonly \
    "$BLACKBOX_IMG" --config.check \
    --config.file=/etc/blackbox_exporter/config.yml
