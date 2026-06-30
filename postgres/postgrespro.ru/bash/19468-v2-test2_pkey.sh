#!/usr/bin/env bash
set -euo pipefail

# TARGET_INDEX_REGCLASS="public.atx_reindex_probe_k_idx"
TARGET_INDEX_REGCLASS="public.atx_reindex_probe_pkey"

PSQL=("${install}/bin/psql" -X -v ON_ERROR_STOP=1 -d postgres)
PGBENCH=("${install}/bin/pgbench" -n postgres)

stop_writers() {
  echo "Stopping writer workload only. No further REINDEX will be run."
  if [[ -n "${PGBENCH_PID:-}" ]] && kill -0 "$PGBENCH_PID" 2>/dev/null; then
    kill -TERM "$PGBENCH_PID" 2>/dev/null || true
  fi
  sleep 1
  if [[ -n "${PGBENCH_PID:-}" ]] && kill -0 "$PGBENCH_PID" 2>/dev/null; then
    sleep 1
    kill -KILL "$PGBENCH_PID" 2>/dev/null || true
  fi
}

run_amcheck_or_stop() {
  echo "amcheck $1: SELECT bt_index_check('${TARGET_INDEX_REGCLASS}', true)"
  set +e
  PGAPPNAME="atx_preserve_reindex" "${PSQL[@]}" <<SQL
SELECT bt_index_check('${TARGET_INDEX_REGCLASS}'::regclass, true);
SQL
  local rc=$?
  set -e
  if [[ "$rc" -ne 0 ]]; then
    echo "AMCHECK FAILED during $1. Stopping immediately and preserving state."
    stop_writers
    exit 1
  fi
}

echo "Preparing schema."
PGAPPNAME="atx_preserve_reindex" "${PSQL[@]}" <<'SQL'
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
FROM generate_series(1, 200000) AS gs; -- SEED_ROWS=200000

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


cat > /tmp/insert_sql <<SQL
BEGIN;
SELECT public.atx_probe_insert();
SELECT pg_sleep(5/1000.0);
ROLLBACK;
SQL

#cat > /tmp/update_sql <<SQL
#BEGIN;
#SELECT public.atx_probe_hot_update(10000);
#SELECT pg_sleep(5/1000.0);
#ROLLBACK;
#SQL

echo "Starting writer workload only. Writers do NOT run REINDEX or amcheck."
PGOPTIONS="-c application_name=atx_preserve_writers -c statement_timeout=0 -c lock_timeout=0" \
  "${PGBENCH[@]}" -c 20 -T 86400 -f /tmp/insert_sql & # -f /tmp/update_sql & #
PGBENCH_PID=$!

sleep 1

for item in $(seq 1 1000); do
  run_amcheck_or_stop "before_reindex_${item}"
  echo "REINDEX item ${item}: REINDEX INDEX CONCURRENTLY ${TARGET_INDEX_REGCLASS}"
  PGOPTIONS="-c application_name=atx_preserve_reindex -c statement_timeout=0 -c lock_timeout=0 -c maintenance_work_mem=1MB -c max_parallel_maintenance_workers=0 -c log_temp_files=0" \
    "${PSQL[@]}" <<SQL
\\timing on
REINDEX INDEX CONCURRENTLY ${TARGET_INDEX_REGCLASS};
SQL
  run_amcheck_or_stop "after_reindex_${item}"
done

echo "No error after all REINDEX runs. Stopping writers."
stop_writers
dump_state_no_amcheck
exit 0
