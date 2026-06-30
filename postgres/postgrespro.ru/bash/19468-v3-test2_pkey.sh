#!/usr/bin/env bash
set -euo pipefail

# TARGET_INDEX_REGCLASS="public.atx_reindex_probe_k_idx"
TARGET_INDEX_REGCLASS="public.atx_reindex_probe_pkey"

PSQL=("${install}/bin/psql" -X -v ON_ERROR_STOP=1 -d postgres)

run_amcheck_or_stop() {
  echo "amcheck $1: SELECT bt_index_check('${TARGET_INDEX_REGCLASS}', true)"
  set +e
  # PGAPPNAME="atx_preserve_reindex" "${PSQL[@]}" <<SQL
  ${PSQL[@]} <<SQL
SELECT bt_index_check('${TARGET_INDEX_REGCLASS}'::regclass, true);
SQL
  local rc=$?
  set -e
  if [[ "$rc" -ne 0 ]]; then
    echo "AMCHECK FAILED during $1. Stopping immediately and preserving state."
    touch /tmp/stop
    sleep 1
    rm /tmp/stop
    exit 1
  fi
}

echo "Preparing schema."
${PSQL[@]} <<'SQL'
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
SQL


(
 while true; do
   ${PSQL[@]} -c "BEGIN; SELECT public.atx_probe_insert(); SELECT pg_sleep(5/1000.0); ROLLBACK;";
   test -f /tmp/stop && exit 0;
 done;
) &>/dev/null &

for item in $(seq 1 1000); do
  run_amcheck_or_stop "before_reindex_${item}"
  echo "Item ${item}: REINDEX INDEX CONCURRENTLY ${TARGET_INDEX_REGCLASS}"
  ${PSQL[@]} -c "\\timing on; REINDEX INDEX CONCURRENTLY ${TARGET_INDEX_REGCLASS};"
#${PSQL[@]} <<SQL
#\\timing on
#REINDEX INDEX CONCURRENTLY ${TARGET_INDEX_REGCLASS};
#SQL
  run_amcheck_or_stop "after_reindex_${item}"
done

echo "No error after all REINDEX runs. Stopping writers."
touch /tmp/stop
sleep 1
rm /tmp/stop
exit 0
