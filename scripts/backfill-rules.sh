#!/usr/bin/env bash
set -euo pipefail

# Backfill the recording rules from the raw data that predates them.
# Safe to re-run: a file whose rules all reach the first raw Probe is
# skipped, so a second run writes no blocks.
#
# It backfills a whole file, up to the first sample of the rule that starts
# latest. So a rule added to a file whose other rules have history is filled
# in, and those other rules are written again over the same range. Prometheus
# merges the overlapping blocks: the rewritten samples have the same
# timestamps (promtool times each group as Prometheus does, given the same
# file path), and where a live value differs, such as one computed before the
# day starts were backfilled, the backfilled value replaced it when tested on
# Prometheus 3.17.0.
#
# It checks only where each rule's samples begin, not for holes after that.
# A run that dies after promtool wrote some blocks can leave a hole that a
# re-run skips, because the rules then seem to reach the first Probe. To fill
# a hole, run promtool over its range, as backfill() below does, with the
# rule file's path in the container (/etc/prometheus/rules/...) so the
# timestamps match, and at least 3 hours after the hole ends (HEAD_SECONDS):
#   docker compose exec -T prometheus promtool tsdb create-blocks-from rules \
#       --url=http://localhost:9090 --start=<epoch> --end=<epoch> \
#       --output-dir=/var/prometheus /etc/prometheus/rules/<file>.yml
# Back up the volume first if the data matters. Fill london-time.yml first if
# its rules have the hole too.
#
# Pre: run from the project root, with the stack up.
#
# Two steps, because the london-day rules read london:day_start_timestamp_seconds,
# and promtool can't backfill rules that read other rules being backfilled
# (https://prometheus.io/docs/prometheus/latest/storage/):
#   1. london-time.yml;
#   2. once Prometheus can query step 1's samples, every other rule file.
#
# Everything runs in the Prometheus container through promtool, as the image
# has no shell and the host needs no tools beyond Docker. promtool writes the
# blocks straight into the data directory: it writes each into a
# <ulid>.tmp-for-creation folder and renames it when done, and Prometheus
# only loads folders named as a bare ULID, so it never sees a partial block.
# Prometheus loads new blocks within a minute.
#
# Run it at least 3 hours after the rules were deployed (HEAD_SECONDS).

readonly RULES_DIR=/etc/prometheus/rules  # where compose.yaml mounts src/prometheus/rules
readonly DATA_DIR=/var/prometheus         # --storage.tsdb.path in compose.yaml
readonly URL=http://localhost:9090        # from inside the container

# A file's rules "reach" the first Probe if their first sample is no later
# than this after it. The london-day rules first write up to two minutes after
# the first Probe on their own. Matches SLACK_SECONDS in test/test-backfill.bats.
readonly SLACK_SECONDS=300

# Prometheus still holds about the last 3 hours in memory, in the head block.
# On its next start, it drops head samples older than the newest block's end,
# raw Probes included: DB.reload truncates the head to that time, and
# Head.Init skips older samples when it replays the WAL (tsdb/db.go and
# tsdb/head_wal.go, checked on v3.17.0). The docs warn that it's "not safe to
# backfill data from the last 3 hours (the current head block)", but only for
# OpenMetrics backfills (https://prometheus.io/docs/prometheus/latest/storage/#backfilling-from-openmetrics-format).
# Rule backfills write blocks the same way. So a file's gap must end at least
# this long ago.
readonly HEAD_SECONDS=$((3 * 3600))

# How long to wait for the stack's first samples, and for backfilled blocks
# to become queryable.
readonly TIMEOUT_SECONDS=180
readonly POLL_INTERVAL_SECONDS=5

promtool() {
    docker compose exec -T prometheus promtool "$@"
}

# Prints the scalar value of an instant query that returns one series, or
# nothing if it returns none. Fails if the query fails.
query_value() {
    local out
    out=$(promtool query instant -o json "$URL" "$1")
    sed -n 's/.*"value":\[[0-9.]*,"\([^"]*\)"\].*/\1/p' <<<"$out"
}

# Prints the time of the earliest sample of the selector's series in the
# 90 days kept, in whole epoch seconds, or nothing if it has none.
# timestamp() reads each subquery step's latest sample, so the first step
# after the first sample gives that sample's own time.
earliest() {
    local value
    value=$(query_value "min(min_over_time(timestamp($1)[90d:1m]))")
    printf '%s' "${value%.*}"
}

# Prints the first sample of the rule in a rule file that starts latest, or
# nothing if one of them has none yet. One query per rule: timestamp() drops
# the metric name, so rules with the same labels would collide in one query.
latest_start_in_file() {
    local names name first max=
    names=$(sed -n 's/^ *- record: *\([^ ]*\).*/\1/p' "src/prometheus/rules/$1")
    [ -n "$names" ] || { echo "backfill-rules: no recording rules in $1" >&2; return 1; }
    for name in $names; do
        first=$(earliest "$name")
        [ -n "$first" ] || return 0
        if [ -z "$max" ] || ((first > max)); then max=$first; fi
    done
    printf '%s' "$max"
}

# Prints the command's output once it prints something. Fails after
# TIMEOUT_SECONDS.
poll_for() {
    local deadline=$(($(date +%s) + TIMEOUT_SECONDS)) out
    until out=$("$@") && [ -n "$out" ]; do
        if (($(date +%s) >= deadline)); then
            echo "backfill-rules: timed out after ${TIMEOUT_SECONDS}s waiting for: $*" >&2
            return 1
        fi
        sleep "$POLL_INTERVAL_SECONDS"
    done
    printf '%s' "$out"
}

# Prints a rule file's latest start once it's no later than the given time.
latest_start_in_file_by() {
    local latest
    latest=$(latest_start_in_file "$1")
    [ -n "$latest" ] && ((latest <= $2)) && printf '%s' "$latest"
}

# Backfills one rule file from the given start to just before the first
# sample of its rule that starts latest. Prints nothing and writes nothing if
# it's not needed.
backfill() {
    local file=$1 start=$2 last_rule began waited

    # Just after `docker compose up`, the rules may not have run yet.
    last_rule=$(poll_for latest_start_in_file "$file")
    if ((last_rule <= first_probe + SLACK_SECONDS)); then
        echo "backfill-rules: $file already starts with the raw data, skipping"
        return
    fi
    # Exits without failing: the Bats tests fail until it's re-run. It skips
    # the files after it too, which can't be backfilled before the day starts
    # they read.
    if ((last_rule > $(date +%s) - HEAD_SECONDS)); then
        echo "backfill-rules: $file's rules started less than 3 hours ago, at $(date -ud "@$last_rule")." >&2
        echo "backfill-rules: backfilling the head block isn't safe, so nothing was backfilled." >&2
        echo "backfill-rules: re-run after $(date -ud "@$((last_rule + HEAD_SECONDS))")." >&2
        exit 0
    fi

    echo "backfill-rules: backfilling $file from $(date -ud "@$start") to $(date -ud "@$last_rule")"
    # promtool evaluates each group at the same second within the minute as
    # Prometheus does, so with --end just before that first sample, the
    # backfilled samples of that rule run up to it with no overlap.
    promtool tsdb create-blocks-from rules --quiet \
        --url="$URL" \
        --start="$start" --end="$((last_rule - 1))" \
        --output-dir="$DATA_DIR" \
        "$RULES_DIR/$file"

    began=$(date +%s)
    poll_for latest_start_in_file_by "$file" "$((first_probe + SLACK_SECONDS))" >/dev/null
    waited=$(($(date +%s) - began))
    echo "backfill-rules: $file's backfilled samples became queryable after ${waited}s"
}

# On a fresh clone, the first Probe takes up to a minute.
first_probe=$(poll_for earliest probe_success)
echo "backfill-rules: first raw Probe at $(date -ud "@$first_probe")"

# The other rules read the day start stored just before each minute ends,
# so it must start a minute or two before the first Probe.
backfill london-time.yml "$((first_probe - 120))"
for path in src/prometheus/rules/*.yml; do
    file=${path##*/}
    [ "$file" = london-time.yml ] || backfill "$file" "$first_probe"
done
