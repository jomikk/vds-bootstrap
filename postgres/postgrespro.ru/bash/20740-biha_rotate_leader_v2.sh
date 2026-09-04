#!/usr/bin/env bash
set -Eeuo pipefail

# --- Manual test-stand configuration ---------------------------------------
# Fill these values before running the script.

PGUSER_OPT="jomikk"
POSTGRES_DB="postgres"
BIHA_DB="biha_db"
PSQL="/home/jomikk/issues/20740/master/build/install/bin/psql"

DURATION_SECONDS=600
SLEEP_AFTER_SWITCH_SECONDS=30
POLL_INTERVAL_SECONDS=0.2
SWITCH_TIMEOUT_SECONDS=60

export PGCONNECT_TIMEOUT="${PGCONNECT_TIMEOUT:-5}"

# The first three nodes are used to find the current leader.
LEADER_SEARCH_NODE_IDS=(1 2 3)

# Followers eligible for promotion. In the simple test setup these are also
# nodes 1, 2, 3; add node 4 here if it may become leader too.
PROMOTION_NODE_IDS=(1 2 3)

declare -A NODE_HOST=(
  [1]="localhost"
  [2]="localhost"
  [3]="localhost"
)

declare -A NODE_PORT=(
  [1]="5432"
  [2]="54321"
  [3]="54331"
)

# --- Script logic -----------------------------------------------------------

log() {
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*" >&2
}

now_ms() {
  local value

  value="$(date +%s%3N)"
  if [[ "$value" =~ ^[0-9]+$ ]]; then
    printf '%s\n' "$value"
  else
    printf '%s000\n' "$(date +%s)"
  fi
}

die() {
  log "ERROR: $*"
  exit 1
}

psql_query() {
  local node_id="$1"
  local db="$2"
  local sql="$3"

  "$PSQL" \
    --no-password \
    --no-psqlrc \
    --set=ON_ERROR_STOP=1 \
    --tuples-only \
    --no-align \
    --field-separator '|' \
    --host "${NODE_HOST[$node_id]}" \
    --port "${NODE_PORT[$node_id]}" \
    --username "$PGUSER_OPT" \
    --dbname "$db" \
    --command "$sql"
}

psql_exec() {
  local node_id="$1"
  local db="$2"
  local sql="$3"

  "$PSQL" \
    --no-password \
    --no-psqlrc \
    --set=ON_ERROR_STOP=1 \
    --host "${NODE_HOST[$node_id]}" \
    --port "${NODE_PORT[$node_id]}" \
    --username "$PGUSER_OPT" \
    --dbname "$db" \
    --command "$sql" >/dev/null
}

cluster_status_from_node() {
  local node_id="$1"

  psql_query "$node_id" "$BIHA_DB" "
    SELECT id, state, online
    FROM biha.status_v
    ORDER BY id;
  "
}

cluster_status() {
  local node_id

  for node_id in "${LEADER_SEARCH_NODE_IDS[@]}"; do
    if cluster_status_from_node "$node_id" 2>/dev/null; then
      return 0
    fi
  done

  return 1
}

find_leader_id() {
  local snapshot

  snapshot="$(cluster_status)" || return 1
  awk -F'|' '
    $2 == "LEADER_RW" && $3 == "t" {
      print $1
      found = 1
      exit
    }
    END { exit !found }
  ' <<< "$snapshot"
}

is_online_follower_in_snapshot() {
  local snapshot="$1"
  local node_id="$2"

  awk -F'|' -v node_id="$node_id" '
    $1 == node_id && $2 == "FOLLOWER" && $3 == "t" { found = 1 }
    END { exit !found }
  ' <<< "$snapshot"
}

choose_follower_id() {
  local leader_id="$1"
  local snapshot node_id

  snapshot="$(cluster_status)" || return 1

  for node_id in "${PROMOTION_NODE_IDS[@]}"; do
    if (( node_id > leader_id )) && is_online_follower_in_snapshot "$snapshot" "$node_id"; then
      printf '%s\n' "$node_id"
      return 0
    fi
  done

  for node_id in "${PROMOTION_NODE_IDS[@]}"; do
    if is_online_follower_in_snapshot "$snapshot" "$node_id"; then
      printf '%s\n' "$node_id"
      return 0
    fi
  done

  return 1
}

target_node_local_status() {
  local target_node_id="$1"

  psql_query "$target_node_id" "$BIHA_DB" "
    SELECT s.id, s.state, s.online, pg_is_in_recovery()
    FROM biha.status_v s
    WHERE s.id = $target_node_id;
  "
}

wait_for_target_switch_complete() {
  local target_id="$1"
  local switch_start_ms="$2"
  local deadline=$(( $(date +%s) + SWITCH_TIMEOUT_SECONDS ))
  local detected_ms status id state online in_recovery
  local seen_switch_in_progress=false
  local seen_leader_ro=false

  TARGET_LEADER_STATUS_DURATION_MS=""
  TARGET_PG_PRIMARY_DURATION_MS=""
  TARGET_READY_DURATION_MS=""
  TARGET_FINAL_STATE=""

  while (( $(date +%s) < deadline )); do
    if status="$(target_node_local_status "$target_id" 2>/dev/null)"; then
      IFS='|' read -r id state online in_recovery <<< "$status"
      detected_ms="$(now_ms)"

      if [[ "$id" == "$target_id" && "$state" != "FOLLOWER" ]]; then
        seen_switch_in_progress=true
      fi

      if [[ -z "$TARGET_LEADER_STATUS_DURATION_MS" && "$id" == "$target_id" && "$state" == "LEADER_RW" && "$online" == "t" ]]; then
        TARGET_LEADER_STATUS_DURATION_MS=$((detected_ms - switch_start_ms))
        log "Target node $target_id reports status LEADER_RW"
      fi

      if [[ -z "$TARGET_PG_PRIMARY_DURATION_MS" && "$in_recovery" == "f" ]]; then
        TARGET_PG_PRIMARY_DURATION_MS=$((detected_ms - switch_start_ms))
        log "Target node $target_id reports pg_is_in_recovery=false"
      fi

      if [[ -z "$TARGET_READY_DURATION_MS" && -n "$TARGET_LEADER_STATUS_DURATION_MS" && -n "$TARGET_PG_PRIMARY_DURATION_MS" ]]; then
        TARGET_READY_DURATION_MS=$((detected_ms - switch_start_ms))
        TARGET_FINAL_STATE="$state"
        log "Target node $target_id is ready"
        return 0
      fi

      if [[ "$id" == "$target_id" && "$online" == "t" && "$state" == "LEADER_RO" ]]; then
        TARGET_FINAL_STATE="$state"
        if [[ "$seen_leader_ro" == "false" ]]; then
          log "Target node $target_id reports status LEADER_RO; waiting for LEADER_RW"
          seen_leader_ro=true
        fi
      fi

      if [[ "$id" == "$target_id" && "$online" == "t" && "$state" == "FOLLOWER" && "$seen_switch_in_progress" == "true" ]]; then
        TARGET_FINAL_STATE="$state"
        log "Target node $target_id returned to FOLLOWER; switchover did not complete"
        return 3
      fi
    fi

    sleep "$POLL_INTERVAL_SECONDS"
  done

  return 1
}

validate_config() {
  local node_id

  command -v "$PSQL" >/dev/null 2>&1 || die "psql not found: $PSQL"

  for node_id in "${LEADER_SEARCH_NODE_IDS[@]}" "${PROMOTION_NODE_IDS[@]}"; do
    [[ -n "${NODE_HOST[$node_id]:-}" ]] || die "NODE_HOST[$node_id] is not set"
    [[ -n "${NODE_PORT[$node_id]:-}" ]] || die "NODE_PORT[$node_id] is not set"
  done
}

format_ms() {
  local value="$1"

  if [[ -z "$value" ]]; then
    printf 'n/a'
  else
    printf '%s ms' "$value"
  fi
}

avg_ms() {
  local total="$1"
  local count="$2"

  if (( count == 0 )); then
    printf 'n/a'
  else
    printf '%s ms' "$((total / count))"
  fi
}

record_metric() {
  local key="$1"
  local value="$2"

  [[ -n "$value" ]] || return 0

  METRIC_SUM[$key]=$((METRIC_SUM[$key] + value))
  METRIC_COUNT[$key]=$((METRIC_COUNT[$key] + 1))

  if [[ -z "${METRIC_MIN[$key]:-}" || "$value" -lt "${METRIC_MIN[$key]}" ]]; then
    METRIC_MIN[$key]="$value"
  fi

  if [[ -z "${METRIC_MAX[$key]:-}" || "$value" -gt "${METRIC_MAX[$key]}" ]]; then
    METRIC_MAX[$key]="$value"
  fi
}

print_summary_metric() {
  local key="$1"
  local label="$2"
  local count="${METRIC_COUNT[$key]:-0}"

  printf '%s %-52s | %5s | %12s | %12s | %12s\n' \
    "$(date '+%Y-%m-%d %H:%M:%S')" \
    "$label" \
    "$count" \
    "$(format_ms "${METRIC_MIN[$key]:-}")" \
    "$(format_ms "${METRIC_MAX[$key]:-}")" \
    "$(avg_ms "${METRIC_SUM[$key]:-0}" "$count")" >&2
}

main() {
  local end_time iteration remaining leader_id follower_id
  local checkpoint_start_ms checkpoint_end_ms checkpoint_duration_ms switch_start_ms
  local total_target_leader_status_ms total_target_pg_primary_ms total_target_ready_ms
  local wait_rc successful_switches failed_switches
  declare -A METRIC_SUM=(
    [checkpoint]=0
    [switch_target_status]=0
    [switch_target_pg_primary]=0
    [switch_target_ready]=0
    [total_target_status]=0
    [total_target_pg_primary]=0
    [total_target_ready]=0
  )
  declare -A METRIC_COUNT=(
    [checkpoint]=0
    [switch_target_status]=0
    [switch_target_pg_primary]=0
    [switch_target_ready]=0
    [total_target_status]=0
    [total_target_pg_primary]=0
    [total_target_ready]=0
  )
  declare -A METRIC_MIN=()
  declare -A METRIC_MAX=()

  validate_config

  end_time=$(( $(date +%s) + DURATION_SECONDS ))
  iteration=0
  successful_switches=0
  failed_switches=0

  log "Starting BiHA leader rotation for ${DURATION_SECONDS}s"

  while (( $(date +%s) < end_time )); do
    iteration=$((iteration + 1))

    log ""
    leader_id="$(find_leader_id)" || die "No online LEADER_RW found on nodes: ${LEADER_SEARCH_NODE_IDS[*]}"
    log "Iteration $iteration: current leader is node $leader_id (${NODE_HOST[$leader_id]}:${NODE_PORT[$leader_id]})"

    follower_id="$(choose_follower_id "$leader_id")" || die "No online FOLLOWER candidate found"

    log "Running CHECKPOINT on leader node $leader_id"
    checkpoint_start_ms="$(now_ms)"
    psql_exec "$leader_id" "$POSTGRES_DB" "CHECKPOINT;"
    checkpoint_end_ms="$(now_ms)"
    checkpoint_duration_ms=$((checkpoint_end_ms - checkpoint_start_ms))
    log "Checkpoint duration: ${checkpoint_duration_ms} ms"

    log "Promoting follower node $follower_id (${NODE_HOST[$follower_id]}:${NODE_PORT[$follower_id]})"
    switch_start_ms="$(now_ms)"
    if ! psql_exec "$follower_id" "$BIHA_DB" "SELECT biha.set_leader($follower_id);"; then
      log "set_leader returned an error; checking whether node $follower_id completes switchover anyway"
    fi

    log "Waiting for target node $follower_id to become LEADER_RW"
    wait_rc=0
    wait_for_target_switch_complete "$follower_id" "$switch_start_ms" || wait_rc=$?

    if (( wait_rc != 0 )); then
      failed_switches=$((failed_switches + 1))
      case "$wait_rc" in
        1)
          die "Node $follower_id did not reach LEADER_RW within ${SWITCH_TIMEOUT_SECONDS}s"
          ;;
        3)
          die "Node $follower_id returned to FOLLOWER"
          ;;
        *)
          die "Unexpected wait result for node $follower_id: $wait_rc"
          ;;
      esac
    fi

    total_target_leader_status_ms=$((checkpoint_duration_ms + TARGET_LEADER_STATUS_DURATION_MS))
    total_target_pg_primary_ms=$((checkpoint_duration_ms + TARGET_PG_PRIMARY_DURATION_MS))
    total_target_ready_ms=$((checkpoint_duration_ms + TARGET_READY_DURATION_MS))

    log "Switch / target leader status LEADER_RW: ${TARGET_LEADER_STATUS_DURATION_MS} ms"
    log "Switch / target leader pg_is_in_recovery=false: ${TARGET_PG_PRIMARY_DURATION_MS} ms"
    log "Switch / target leader ready: ${TARGET_READY_DURATION_MS} ms"
    log "Total / target leader status LEADER_RW: ${total_target_leader_status_ms} ms"
    log "Total / target leader pg_is_in_recovery=false: ${total_target_pg_primary_ms} ms"
    log "Total / target leader ready: ${total_target_ready_ms} ms"

    successful_switches=$((successful_switches + 1))
    record_metric "checkpoint" "$checkpoint_duration_ms"
    record_metric "switch_target_status" "$TARGET_LEADER_STATUS_DURATION_MS"
    record_metric "switch_target_pg_primary" "$TARGET_PG_PRIMARY_DURATION_MS"
    record_metric "switch_target_ready" "$TARGET_READY_DURATION_MS"
    record_metric "total_target_status" "$total_target_leader_status_ms"
    record_metric "total_target_pg_primary" "$total_target_pg_primary_ms"
    record_metric "total_target_ready" "$total_target_ready_ms"

    remaining=$(( end_time - $(date +%s) ))
    (( remaining > 0 )) || break

    if (( SLEEP_AFTER_SWITCH_SECONDS > remaining )); then
      sleep "$remaining"
    else
      sleep "$SLEEP_AFTER_SWITCH_SECONDS"
    fi
  done

  log "Summary:"
  log "Switches completed: ${successful_switches}"
  log "Switches failed: ${failed_switches}"
  printf '%s %-52s | %5s | %12s | %12s | %12s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "Metric" "Count" "Min" "Max" "Avg" >&2
  printf '%s %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "--------------------------------------------------------------------------------------------------------" >&2
  print_summary_metric "checkpoint" "CHECKPOINT before switch"
  print_summary_metric "switch_target_status" "Switch / target leader status LEADER_RW"
  print_summary_metric "switch_target_pg_primary" "Switch / target leader pg_is_in_recovery=false"
  print_summary_metric "switch_target_ready" "Switch / target leader ready"
  print_summary_metric "total_target_status" "Total / target leader status LEADER_RW"
  print_summary_metric "total_target_pg_primary" "Total / target leader pg_is_in_recovery=false"
  print_summary_metric "total_target_ready" "Total / target leader ready"
  log "Finished BiHA leader rotation"
}

main "$@"
