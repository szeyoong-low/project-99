#!/usr/bin/env bats
# Integration tests for scripts/backfill-rules.sh.
# Run with scripts/run-tests.sh, which starts the stack, runs the backfill
# and then runs Bats in a container on the Compose network.
#
# These compare the rules' data with the raw data, so they hold on any
# machine. But they only test the backfill on its first run where raw data
# predates the rules: on a fresh clone the rules start with the raw data,
# and once the blocks are written the tests pass whatever the script does.
#
# TODO: Review this generated test file

load test_helper

# On a fresh clone, the first Probe takes up to a minute, and the london-day
# rules need a whole minute after it, with a day start stored before it.
TIMEOUT_SECONDS=180
POLL_INTERVAL_SECONDS=5

# How far a rule's first sample may trail the first raw Probe. The
# london-day rules first write in the minute after the first Probe's whole
# minute, and earliest() reads each to within a minute. A rule that wasn't
# backfilled trails by the days between the first Probe and its deployment.
SLACK_SECONDS=300

# The UK rule as a POSIX TZ string, as BusyBox date reads it. The Bats image
# has no tzdata. An oracle independent of london:day_start_timestamp_seconds.
LONDON_TZ=GMT0BST,M3.5.0/1,M10.5.0

setup_file() {
  DEADLINE=$(($(date +%s) + TIMEOUT_SECONDS))
  export DEADLINE
}

urlencode() {
  local s=$1 out='' c i
  for ((i = 0; i < ${#s}; i++)); do
    c=${s:i:1}
    case $c in
      [a-zA-Z0-9.~_-]) out+=$c ;;
      *) printf -v c '%%%02X' "'$c" && out+=$c ;;
    esac
  done
  printf '%s' "$out"
}

# Prints the JSON result of an instant PromQL query.
query() {
  wget -qO- "$PROMETHEUS_URL/api/v1/query?query=$(urlencode "$1")"
}

# Prints the time of the selector's earliest sample in the 90 days kept, in
# whole epoch seconds, to within a minute late. Prints nothing if it has none.
earliest() {
  query "min(min_over_time(timestamp($1)[90d:1m]))" |
    grep -o '"value":\[[0-9.]*,"[0-9]*' | sed 's/.*"//'
}

has_sample() {
  [ -n "$(earliest "$1")" ]
}

# Prints "service value" lines, sorted, from a query by service.
by_service() {
  query "$1" |
    grep -o '"service":"[^"]*"},"value":\[[0-9.]*,"[^"]*"' |
    sed 's/"service":"\([^"]*\)".*,"\([^"]*\)"$/\1 \2/' | sort
}

london_date() {
  TZ=$LONDON_TZ date -d "@$1" +%Y-%m-%d
}

london_midnight() {
  TZ=$LONDON_TZ date -d "$1 00:00" +%s
}

# A rule's first sample is no later than the first raw Probe, give or take
# SLACK_SECONDS.
assert_backfilled() {
  local rule=$1 first_probe first_rule
  poll_until has_sample probe_success
  poll_until has_sample "$rule"
  first_probe=$(earliest probe_success)
  first_rule=$(earliest "$rule")
  echo "first Probe: $first_probe, first $rule: $first_rule"
  ((first_rule <= first_probe + SLACK_SECONDS))
}

@test "london:day_start_timestamp_seconds starts with the raw data" {
  assert_backfilled london:day_start_timestamp_seconds
}

@test "service_day:probe_success:count starts with the raw data" {
  assert_backfilled service_day:probe_success:count
}

@test "service_day:probe_success:sum starts with the raw data" {
  assert_backfilled service_day:probe_success:sum
}

@test "service_day:probe_success:mean starts with the raw data" {
  assert_backfilled service_day:probe_success:mean
}

@test "service_day:probe_success:coverage_ratio starts with the raw data" {
  assert_backfilled service_day:probe_success:coverage_ratio
}

@test "the first whole London day's count matches a direct count" {
  local first_probe day_start day_end day expected actual
  first_probe=$(earliest probe_success)
  [ -n "$first_probe" ] || skip "no raw Probes yet"

  # The London day after the first Probe's. Every day is 23 to 25 hours
  # long, so 30 hours after a day starts is always in the next day.
  day_start=$(london_midnight "$(london_date "$first_probe")")
  day_start=$(london_midnight "$(london_date "$((day_start + 30 * 3600))")")
  day_end=$(london_midnight "$(london_date "$((day_start + 30 * 3600))")")
  # The day's last value is written in the minute after it ends.
  (($(date +%s) >= day_end + 120)) || skip "no whole London day of raw data yet"
  day=$(TZ=$LONDON_TZ date -d "@$day_start" +%Y%m%d)

  # Probes in (day_start, day_end], as the rule splits minutes (m-1, m].
  expected=$(by_service "sum by (service) (
    count_over_time(probe_success[$((day_end - day_start))s] @ $day_end))")
  actual=$(by_service "sum by (service) (
    last_over_time(service_day:probe_success:count{day=\"$day\"}[26h] @ $((day_end + 3600))))")
  echo "day $day, expected:"$'\n'"$expected"$'\n'"actual:"$'\n'"$actual"
  [ -n "$expected" ]
  [ "$actual" = "$expected" ]
}
