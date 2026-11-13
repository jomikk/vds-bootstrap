#!/usr/bin/env bash
set -euo pipefail

# Postgres Pro Enterprise native autonomous transactions + REINDEX CONCURRENTLY
# preserving broken-index state.
#
# Difference from pgbench-only variant:
#   * pgbench runs ONLY writers: autonomous INSERT/HOT UPDATE.
#   * REINDEX is driven by this shell script, one-by-one.
#   * Before EVERY REINDEX: run bt_index_check(..., true).
#   * After EVERY REINDEX: run bt_index_check(..., true).
#   * If amcheck fails at any point: stop writers immediately and DO NOT run
#     any further REINDEX/final amcheck/cleanup. Leave objects as-is.
#
# Usage:
#   chmod +x atx_reindex_preserve_state.sh
#   DB=postgres PG_BIN=/opt/pgpro/ent-14/bin ./atx_reindex_preserve_state.sh
#
# Optional knobs:
#   CLIENTS=20 REINDEX_RUNS=1000 TARGET_INDEX=pkey SEED_ROWS=200000 OUTER_SLEEP_MS=5

DB="${DB:-postgres}"
PG_BIN="${PG_BIN:-/opt/pgpro/ent-14/bin}"
CLIENTS="${CLIENTS:-20}"
WRITER_SECONDS="${WRITER_SECONDS:-86400}"
REINDEX_RUNS="${REINDEX_RUNS:-1000}"
TARGET_INDEX="${TARGET_INDEX:-pkey}"      # pkey | idx
SEED_ROWS="${SEED_ROWS:-200000}"
HOT_KEY_RANGE="${HOT_KEY_RANGE:-10000}"
OUTER_SLEEP_MS="${OUTER_SLEEP_MS:-5}"
MAINTENANCE_WORK_MEM="${MAINTENANCE_WORK_MEM:-1MB}"
PARALLEL_WORKERS="${PARALLEL_WORKERS:-0}"
LOG_TEMP_FILES="${LOG_TEMP_FILES:-0}"

APP_WRITERS="${APP_WRITERS:-atx_preserve_writers}"
APP_REINDEX="${APP_REINDEX:-atx_preserve_reindex}"

TAB="public.atx_reindex_probe"
PKEY="public.atx_reindex_probe_pkey"
IDX="public.atx_reindex_probe_k_idx"

case "$TARGET_INDEX" in
  pkey) TARGET_INDEX_REGCLASS="$PKEY" ;;
  idx)  TARGET_INDEX_REGCLASS="$IDX" ;;
  *) echo "TARGET_INDEX must be pkey or idx" >&2; exit 2 ;;
esac

PSQL=("$PG_BIN/psql" -X -v ON_ERROR_STOP=1 -d "$DB")
PGBENCH=("$PG_BIN/pgbench" -n "$DB")

LOGDIR="./atx_reindex_preserve_state_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$LOGDIR"

log() {
  echo "[$(date '+%F %T')] $*" | tee -a "$LOGDIR/main.log"
}

stop_writers() {
  log "Stopping writer workload only. No further REINDEX will be run."

  if [[ -n "${PGBENCH_PID:-}" ]] && kill -0 "$PGBENCH_PID" 2>/dev/null; then
    kill -TERM "$PGBENCH_PID" 2>/dev/null || true
  fi

  sleep 1

  # Cancel only writer backends. Do NOT match by query text; that can cancel this psql itself.
  PGAPPNAME="$APP_REINDEX" "${PSQL[@]}" -v appname="$APP_WRITERS" <<'SQL' >>"$LOGDIR/stop_writers.log" 2>&1 || true
SELECT
    now() AS ts,
    pid,
    application_name,
    state,
    wait_event_type,
    wait_event,
    left(query, 200) AS query,
    pg_cancel_backend(pid) AS canceled
FROM pg_stat_activity
WHERE application_name = :'appname'
  AND pid <> pg_backend_pid();
SQL

  sleep 1

  PGAPPNAME="$APP_REINDEX" "${PSQL[@]}" -v appname="$APP_WRITERS" <<'SQL' >>"$LOGDIR/stop_writers.log" 2>&1 || true
SELECT
    now() AS ts,
    pid,
    application_name,
    state,
    wait_event_type,
    wait_event,
    left(query, 200) AS query,
    pg_terminate_backend(pid) AS terminated
FROM pg_stat_activity
WHERE application_name = :'appname'
  AND pid <> pg_backend_pid();
SQL

  if [[ -n "${PGBENCH_PID:-}" ]] && kill -0 "$PGBENCH_PID" 2>/dev/null; then
    sleep 1
    kill -KILL "$PGBENCH_PID" 2>/dev/null || true
  fi
}

dump_state_no_amcheck() {
  # Catalog state only, no amcheck here: do not risk hiding or changing context with extra checks.
  PGAPPNAME="$APP_REINDEX" "${PSQL[@]}" <<SQL >"$LOGDIR/state_after_stop.log" 2>&1 || true
SELECT now() AS captured_at;

SELECT
    c.oid,
    c.relname,
    c.relfilenode,
    c.relpersistence,
    c.relkind,
    i.indisprimary,
    i.indisunique,
    i.indisvalid,
    i.indisready,
    i.indislive,
    pg_get_indexdef(c.oid) AS indexdef
FROM pg_class c
LEFT JOIN pg_index i ON i.indexrelid = c.oid
WHERE c.oid IN ('${PKEY}'::regclass, '${IDX}'::regclass)
   OR c.relname LIKE 'atx_reindex_probe%cc%'
   OR c.relname LIKE 'atx_reindex_probe%'
ORDER BY c.relname;

SELECT
    pid,
    application_name,
    state,
    wait_event_type,
    wait_event,
    backend_xid,
    backend_xmin,
    left(query, 200) AS query
FROM pg_stat_activity
WHERE application_name IN ('${APP_WRITERS}', '${APP_REINDEX}')
ORDER BY query_start NULLS LAST;

SELECT
    pid,
    relid::regclass,
    index_relid::regclass,
    command,
    phase,
    lockers_total,
    lockers_done,
    current_locker_pid,
    blocks_done,
    blocks_total,
    tuples_done,
    tuples_total
FROM pg_stat_progress_create_index
WHERE relid = '${TAB}'::regclass
   OR index_relid IN ('${PKEY}'::regclass, '${IDX}'::regclass);
SQL
}

run_amcheck_or_stop() {
  local label="$1"
  local logfile="$LOGDIR/amcheck_${label}.log"

  log "amcheck ${label}: SELECT bt_index_check('${TARGET_INDEX_REGCLASS}', true)"

  set +e
  PGAPPNAME="$APP_REINDEX" "${PSQL[@]}" <<SQL >"$logfile" 2>&1
SELECT bt_index_check('${TARGET_INDEX_REGCLASS}'::regclass, true);
SQL
  local rc=$?
  set -e

  if [[ "$rc" -ne 0 ]]; then
    log "AMCHECK FAILED during ${label}. Stopping immediately and preserving state."
    cat "$logfile" | tee -a "$LOGDIR/main.log"
    stop_writers
    dump_state_no_amcheck

    log "RESULT: BUG/PREEXISTING INDEX PROBLEM DETECTED. DATABASE LEFT AS-IS."
    log "table: ${TAB}"
    log "target_index: ${TARGET_INDEX_REGCLASS}"
    log "logdir: ${LOGDIR}"
    log "Do NOT run REINDEX if you want to preserve the broken state."
    exit 1
  fi
}

log "Native ATX + REINDEX CONCURRENTLY, preserve-state mode"
log "DB=$DB PG_BIN=$PG_BIN CLIENTS=$CLIENTS WRITER_SECONDS=$WRITER_SECONDS REINDEX_RUNS=$REINDEX_RUNS TARGET_INDEX=$TARGET_INDEX"
log "SEED_ROWS=$SEED_ROWS HOT_KEY_RANGE=$HOT_KEY_RANGE OUTER_SLEEP_MS=$OUTER_SLEEP_MS"
log "APP_WRITERS=$APP_WRITERS APP_REINDEX=$APP_REINDEX"
log "LOGDIR=$LOGDIR"

log "Runtime info"
{
  PGAPPNAME="$APP_REINDEX" "${PSQL[@]}" -At <<'SQL'
SELECT 'server_version=' || current_setting('server_version');
SELECT 'server_version_num=' || current_setting('server_version_num');
SELECT 'version()=' || version();
SELECT 'postmaster_start_time=' || pg_postmaster_start_time();
SELECT 'data_directory=' || current_setting('data_directory');
SQL
  echo "disk_postgres_version=$("$PG_BIN/postgres" --version)"
  DATA_DIR=$(PGAPPNAME="$APP_REINDEX" "${PSQL[@]}" -Atc "SHOW data_directory" 2>/dev/null || true)
  if [[ -n "${DATA_DIR:-}" && -r "$DATA_DIR/postmaster.pid" ]]; then
    PM_PID=$(head -1 "$DATA_DIR/postmaster.pid")
    echo "postmaster_pid=$PM_PID"
    if [[ -e "/proc/$PM_PID/exe" ]]; then
      echo "running_exe=$(readlink -f "/proc/$PM_PID/exe" || true)"
      echo "running_exe_version=$("/proc/$PM_PID/exe" --version 2>/dev/null || true)"
    fi
  fi
} | tee "$LOGDIR/runtime_info.log" | tee -a "$LOGDIR/main.log" >/dev/null

log "Preparing schema. Existing ${TAB} will be dropped."
PGAPPNAME="$APP_REINDEX" "${PSQL[@]}" -v seed_rows="$SEED_ROWS" <<'SQL' >"$LOGDIR/setup.log" 2>&1
CREATE EXTENSION IF NOT EXISTS amcheck;

DO $$
BEGIN
    BEGIN AUTONOMOUS
        PERFORM 1;
    END;
END;
$$ LANGUAGE plpgsql;

DROP TABLE IF EXISTS public.atx_reindex_probe CASCADE;
DROP SEQUENCE IF EXISTS public.atx_reindex_probe_seq;

CREATE SEQUENCE public.atx_reindex_probe_seq
    AS bigint
    START WITH 1000000000000
    CACHE 10000;

CREATE TABLE public.atx_reindex_probe (
    i bigint PRIMARY KEY,
    k integer NOT NULL DEFAULT 0,
    updated_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    payload text
) WITH (fillfactor = 70);

INSERT INTO public.atx_reindex_probe(i, k, updated_at, payload)
SELECT gs::bigint, (gs % 1000)::int, clock_timestamp(), md5(gs::text)
FROM generate_series(1, :seed_rows) AS gs;

CREATE INDEX atx_reindex_probe_k_idx ON public.atx_reindex_probe(k);

VACUUM ANALYZE public.atx_reindex_probe;

CREATE OR REPLACE FUNCTION public.atx_probe_insert()
RETURNS void
LANGUAGE plpgsql
AS $$
DECLARE
    new_id bigint;
    new_k integer;
BEGIN
    BEGIN AUTONOMOUS
        new_id := nextval('public.atx_reindex_probe_seq');
        new_k := (random() * 1000)::int;

        INSERT INTO public.atx_reindex_probe(i, k, updated_at, payload)
        VALUES (new_id, new_k, clock_timestamp(), md5(random()::text));
    END;
END;
$$;

CREATE OR REPLACE FUNCTION public.atx_probe_hot_update(max_i bigint)
RETURNS void
LANGUAGE plpgsql
AS $$
DECLARE
    target_id bigint;
BEGIN
    BEGIN AUTONOMOUS
        target_id := 1 + (random() * GREATEST(max_i, 1))::bigint;

        UPDATE public.atx_reindex_probe
        SET updated_at = clock_timestamp(),
            payload = md5(random()::text)
        WHERE i = target_id;
    END;
END;
$$;

SELECT
    count(*) AS rows,
    pg_size_pretty(pg_relation_size('public.atx_reindex_probe')) AS table_size,
    pg_size_pretty(pg_relation_size('public.atx_reindex_probe_pkey')) AS pkey_size,
    pg_size_pretty(pg_relation_size('public.atx_reindex_probe_k_idx')) AS idx_size
FROM public.atx_reindex_probe;
SQL

tail -20 "$LOGDIR/setup.log" | tee -a "$LOGDIR/main.log"

INSERT_SQL="$LOGDIR/01_atx_insert.pgbench.sql"
HOT_SQL="$LOGDIR/02_atx_hot_update.pgbench.sql"

cat >"$INSERT_SQL" <<SQL
BEGIN;
SELECT public.atx_probe_insert();
SELECT pg_sleep(${OUTER_SLEEP_MS} / 1000.0);
ROLLBACK;
SQL

cat >"$HOT_SQL" <<SQL
BEGIN;
SELECT public.atx_probe_hot_update(${HOT_KEY_RANGE});
SELECT pg_sleep(${OUTER_SLEEP_MS} / 1000.0);
ROLLBACK;
SQL

log "Starting writer workload only. Writers do NOT run REINDEX or amcheck."
PGOPTIONS="-c application_name=${APP_WRITERS} -c statement_timeout=0 -c lock_timeout=0" \
  "${PGBENCH[@]}" \
    -c "$CLIENTS" \
    -T "$WRITER_SECONDS" \
    -f "$INSERT_SQL" \
    -f "$HOT_SQL" \
    >"$LOGDIR/writers_pgbench.log" 2>&1 &
PGBENCH_PID=$!

sleep 1

for run in $(seq 1 "$REINDEX_RUNS"); do
  if ! kill -0 "$PGBENCH_PID" 2>/dev/null; then
    log "Writer pgbench exited before reproduction. Last writer log lines:"
    tail -100 "$LOGDIR/writers_pgbench.log" | tee -a "$LOGDIR/main.log"
    log "RESULT: writers stopped before bug was reproduced."
    exit 2
  fi

  run_amcheck_or_stop "before_reindex_${run}"

  log "REINDEX run ${run}/${REINDEX_RUNS}: REINDEX INDEX CONCURRENTLY ${TARGET_INDEX_REGCLASS}"

  reindex_log="$LOGDIR/reindex_${run}.log"
  set +e
  PGOPTIONS="-c application_name=${APP_REINDEX} -c statement_timeout=0 -c lock_timeout=0 -c maintenance_work_mem=${MAINTENANCE_WORK_MEM} -c max_parallel_maintenance_workers=${PARALLEL_WORKERS} -c log_temp_files=${LOG_TEMP_FILES}" \
    "${PSQL[@]}" <<SQL >"$reindex_log" 2>&1
\\timing on
REINDEX INDEX CONCURRENTLY ${TARGET_INDEX_REGCLASS};
SQL
  reindex_rc=$?
  set -e

  if [[ "$reindex_rc" -ne 0 ]]; then
    log "REINDEX failed on run ${run}. Stopping and preserving state."
    cat "$reindex_log" | tee -a "$LOGDIR/main.log"
    stop_writers
    dump_state_no_amcheck
    log "RESULT: REINDEX FAILED. DATABASE LEFT AS-IS."
    exit 2
  fi

  tail -5 "$reindex_log" | tee -a "$LOGDIR/main.log"

  run_amcheck_or_stop "after_reindex_${run}"
done

log "No error after ${REINDEX_RUNS} REINDEX runs. Stopping writers."
stop_writers
dump_state_no_amcheck
log "RESULT: NOT REPRODUCED. DATABASE LEFT AS-IS."
exit 0
