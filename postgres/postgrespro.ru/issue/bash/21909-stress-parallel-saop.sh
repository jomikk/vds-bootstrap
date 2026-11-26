#!/bin/bash
# PGPRO-21909 stress test: parallel btree scan with ScalarArrayOpExpr.
#
# Uses the same launch style as 21909-main-btree_index-v2.sh: sources
# func-pg.sh, env-pg, git-pg, install-asan-pg, init-pg, start-pg, and
# checks the server log with log-token-pg.
#
# It runs several scenarios of SAOP queries that produce a Parallel Index
# (Only) Scan and greps EXPLAIN output for "Parallel Index".  It then
# inspects the server log for the error the patch prevents:
#   "parallel scan of index ... serialized 0 array keys, expected N"
# as well as any Aborted / Segmentation / VALGRINDERROR tokens.
{
  {
    source ~/upload/func-pg.sh
  }

  branches=(
    'origin/21909-ent-18.7'
  );

  for branch in "${branches[@]}"; do
    {
      echo "Ent / branch : ${branch} ..."

      export ASAN_LOG_PREFIX=~/upload/pg_btree_asan.log && rm -f ${ASAN_LOG_PREFIX}
      export ASAN_OPTIONS="detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0:log_path=${ASAN_LOG_PREFIX}"

      kill-pg
      env-pg ~/issues/21909/ent
      git-pg ${branch}
      install-asan-pg
      init-pg
      start-pg

      # ---- schema ----
      psql-c "
        DROP TABLE IF EXISTS t_saop;
        CREATE TABLE t_saop (a int, b text, c int);
        INSERT INTO t_saop
          SELECT (i%100), 'v'||(i%7), (i%100) FROM generate_series(1,200000) s(i);
        CREATE INDEX idx_saop ON t_saop (a, b);
        ALTER TABLE t_saop SET (parallel_workers = 2);
      "
      psql-c "VACUUM ANALYZE t_saop;"

      # Per-session planner settings are applied inside each query string via
      # SET LOCAL inside a transaction, but simpler: set them for the session
      # with psql-c (persists for the session only).  Since psql-c opens a new
      # session each time, we prepend the SETs to each EXPLAIN.
      SETS="SET min_parallel_table_scan_size = '1kB'; SET parallel_tuple_cost = 0; SET max_parallel_workers_per_gather = 2;"

      N_RUNS=200

      # scenario <name> <sql>
      scenario() {
        local name="$1" sql="$2" parallel=0
        for ((i=1; i<=N_RUNS; i++)); do
          out=$(psql-c "${SETS} EXPLAIN (ANALYZE, BUFFERS OFF, COSTS OFF, TIMING OFF) ${sql}" 2>&1)
          echo "$out" | grep -q "Parallel Index" && parallel=$((parallel+1))
        done
        echo "[scenario] ${name}: ${parallel}/${N_RUNS} runs produced a Parallel Index plan"
      }

      # 1. simple SAOP + ORDER BY + LIMIT (WITHIN_ORDER_ARG_LOCATION path)
      scenario "saop+order+limit" \
        "SELECT a FROM t_saop WHERE a = ANY(ARRAY[1,2,3,4]) ORDER BY a LIMIT 5"

      # 2. DESC direction
      scenario "saop+order desc" \
        "SELECT a FROM t_saop WHERE a = ANY(ARRAY[1,2,3,4]) ORDER BY a DESC LIMIT 5"

      # 3. two SAOP arrays (numArrayKeys = 2)
      scenario "two saop arrays" \
        "SELECT a FROM t_saop WHERE a = ANY(ARRAY[1,2,3]) AND c = ANY(ARRAY[1,2,3]) ORDER BY a LIMIT 5"

      # 4. SAOP with NULL element
      scenario "saop with null" \
        "SELECT a FROM t_saop WHERE a = ANY(ARRAY[1,2,NULL]) ORDER BY a LIMIT 5"

      # 5. SAOP + ORDER BY, no LIMIT
      scenario "saop+order no limit" \
        "SELECT count(*) FROM (SELECT a FROM t_saop WHERE a = ANY(ARRAY[1,2,3,4,5]) ORDER BY a) s"

      # 6. rescan via prepared statement (two EXECUTE in one session)
      rescan_parallel=0
      for ((i=1; i<=N_RUNS; i++)); do
        out=$(psql-c "${SETS}
          PREPARE p AS SELECT a FROM t_saop WHERE a = ANY(ARRAY[1,2,3]) ORDER BY a LIMIT 5;
          EXPLAIN (ANALYZE, BUFFERS OFF, COSTS OFF, TIMING OFF) EXECUTE p;
          EXPLAIN (ANALYZE, BUFFERS OFF, COSTS OFF, TIMING OFF) EXECUTE p;" 2>&1)
        echo "$out" | grep -q "Parallel Index" && rescan_parallel=$((rescan_parallel+1))
      done
      echo "[scenario] rescan prepared: ${rescan_parallel}/${N_RUNS} runs produced a Parallel Index plan"

      # 7. scroll cursor (rescan of the same plan)
      cursor_ok=0
      for ((i=1; i<=N_RUNS; i++)); do
        out=$(psql-c "
          BEGIN;
          DECLARE c SCROLL CURSOR FOR SELECT a FROM t_saop WHERE a = ANY(ARRAY[1,2,3]) ORDER BY a;
          FETCH NEXT 5 FROM c;
          FETCH BACKWARD 5 FROM c;
          FETCH NEXT 5 FROM c;
          COMMIT;" 2>&1)
        echo "$out" | grep -qE "ERROR|PANIC" || cursor_ok=$((cursor_ok+1))
      done
      echo "[scenario] scroll cursor: ${cursor_ok}/${N_RUNS} runs without error"

      # 8. concurrent INSERT during scan (data-race smoke test)
      for ((i=1; i<=50; i++)); do
        psql-c "SELECT a FROM t_saop WHERE a = ANY(ARRAY[1,2,3,4,5,6,7,8,9,10]) ORDER BY a LIMIT 10" > /dev/null 2>&1 &
        qpid=$!
        psql-c "INSERT INTO t_saop SELECT (g%100),'v'||(g%7),(g%100) FROM generate_series(1,1000) g;" > /dev/null 2>&1
        wait $qpid
      done

      # ---- log check ----
      echo "=== LOG CHECK ==="
      # Count only the bug signature; ERROR/PANIC alone are too noisy (initdb, etc.).
      bug=$(grep -c "serialized 0 array keys" ${log} || true)
      echo "'serialized 0 array keys' occurrences in ${log}: ${bug}"

      tokens=(
        'Aborted'
        'Segmentation'
        'VALGRINDERROR'
      );

      log-token-pg

      stop-pg
    }
  done

  cd ${home}
}
