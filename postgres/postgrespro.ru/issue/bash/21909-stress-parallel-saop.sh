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
        CREATE TABLE t_saop (a int, b int, c text);
        INSERT INTO t_saop
          SELECT i % 50, i % 200, md5(i::text)
          FROM generate_series(1, 500000) i;
        CREATE INDEX idx_saop ON t_saop (a, b, c);
        ALTER TABLE t_saop SET (parallel_workers = 2);
      "
      psql-c "VACUUM ANALYZE t_saop;"

      # Per-session planner settings are applied inside each query string via
      # SET LOCAL inside a transaction, but simpler: set them for the session
      # with psql-c (persists for the session only).  Since psql-c opens a new
      # session each time, we prepend the SETs to each EXPLAIN.
      SETS="SET min_parallel_index_scan_size = 0; SET parallel_setup_cost = 0; SET parallel_tuple_cost = 0; SET max_parallel_workers_per_gather = 4; SET enable_bitmapscan = off; SET enable_seqscan = off;"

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

      # 1. two SAOP arrays + inequality (matches target test plan)
      scenario "two saop + c>" \
        "SELECT count(*) FROM t_saop WHERE a = ANY(ARRAY[0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49]) AND b = ANY(ARRAY[2, 10, 50, 100, 199]) AND c > '0'"

      # 2. DESC direction with ORDER BY
      scenario "saop + order desc" \
        "SELECT count(*) FROM (SELECT a FROM t_saop WHERE a = ANY(ARRAY[0,1,2,3,4,5,6,7,8,9]) AND b = ANY(ARRAY[2,10]) AND c > '0' ORDER BY a DESC, b DESC) s"

      # 3. large SAOP arrays
      scenario "large saop" \
        "SELECT count(*) FROM t_saop WHERE a = ANY(ARRAY[-10,-9,-8,-7,-6,-5,-4,-3,-2,-1,0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63,64,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,96,97,98,99,100]) AND b = ANY(ARRAY[0,3,6,9,12,15,18,21,24,27,30,33,36,39,42,45,48,51,54,57,60,63,66,69,72,75,78,81,84,87,90,93,96,99,102,105,108,111,114,117,120,123,126,129,132,135,138,141,144,147,150,153,156,159,162,165,168,171,174,177,180,183,186,189,192,195,198,201,204,207,210,213,216,219,222,225,228,231,234,237,240,243,246,249]) AND c > '0'"

      # 4. SAOP with NULL element
      scenario "saop with null" \
        "SELECT count(*) FROM t_saop WHERE a = ANY(ARRAY[1,2,NULL]) AND b = ANY(ARRAY[2,10]) AND c > '0'"

      # 5. single-element SAOP arrays
      scenario "single elem saop" \
        "SELECT count(*) FROM t_saop WHERE a = ANY(ARRAY[42]) AND b = ANY(ARRAY[10]) AND c > '0'"

      # 6. rescan via prepared statement (two EXECUTE in one session)
      rescan_parallel=0
      for ((i=1; i<=N_RUNS; i++)); do
        out=$(psql-c "${SETS}
          PREPARE p AS SELECT count(*) FROM t_saop WHERE a = ANY(ARRAY[0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49]) AND b = ANY(ARRAY[2, 10, 50, 100, 199]) AND c > '0';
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
          DECLARE c SCROLL CURSOR FOR SELECT a FROM t_saop WHERE a = ANY(ARRAY[0,1,2,3,4,5,6,7,8,9]) AND b = ANY(ARRAY[2,10]) AND c > '0' ORDER BY a;
          FETCH NEXT 5 FROM c;
          FETCH BACKWARD 5 FROM c;
          FETCH NEXT 5 FROM c;
          COMMIT;" 2>&1)
        echo "$out" | grep -qE "ERROR|PANIC" || cursor_ok=$((cursor_ok+1))
      done
      echo "[scenario] scroll cursor: ${cursor_ok}/${N_RUNS} runs without error"

      # 8. concurrent INSERT during scan (data-race smoke test)
      for ((i=1; i<=50; i++)); do
        psql-c "SELECT count(*) FROM t_saop WHERE a = ANY(ARRAY[0,1,2,3,4,5,6,7,8,9,10,11,12,13,14]) AND b = ANY(ARRAY[2,10,50]) AND c > '0'" > /dev/null 2>&1 &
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
