#!/bin/bash

{
  begin_time=$(date +'%Y-%m-%d %H:%M:%S')
  token_time=$(date +%s.%6N)

  for item in $(seq 1 20); do
  {
    source ~/upload/func-pg.sh

    env-pg ~/issues/21800/ent

    echo "=== test ${item} : torn pg_control in base backups ==="
    # Повторяется
    git-pg 'a7efb15ce4a5ab2b685e4fba82a5f17b16b5505a'
    # Исправлено
    # git-pg 'origin/21800-std-15.20'
    install-pg
    init-pg
    start-pg

    env-21800

    # load + checkpoint so the server definitely writes pg_control
    psql-c 'CREATE TABLE t AS SELECT generate_series(1,100000);' >/dev/null
    psql-c 'CHECKPOINT;' >/dev/null
    echo "ok - load + checkpoint done"

    # --- baseline : sizes before backup ---
    src_stat="$(stat-pg_control "${data}")"
    echo "source pg_control : ${src_stat}"

    # --- background CHECKPOINT loop while pg_basebackup runs ---
    chk-loop-pg "${port:-5432}"
    trap 'chk-stop-pg' EXIT
    sleep 20

    # --- pg_basebackup ---
    basebackup-pg "${backup}" "${data}" \
      || { echo "FAIL - pg_basebackup" >&2; exit 1; }
    echo "ok - pg_basebackup completed"

    chk-stop-pg
    trap - EXIT

    # --- size check : the whole pg_control must be copied ---
    dst_stat="$(stat-pg_control "${backup}")"
    echo "backup pg_control : ${dst_stat}"
    [ "$(stat -c %s "${data}/global/pg_control")" = "$(stat -c %s "${backup}/global/pg_control")" ] \
      || { echo "FAIL - pg_control size mismatch (torn copy?)" >&2; exit 1; }
    echo "ok - pg_control size matches source (whole file copied)"

    # --- pg_controldata on the backup : CRC detector ---
    if ! controldata-pg "${backup}" >/dev/null 2>"${build}/controldata.err"; then
      echo "---- pg_controldata error ----" >&2
      cat "${build}/controldata.err" >&2
      echo "FAIL - pg_controldata on backup (likely torn pg_control)" >&2
      exit 1
    fi
    echo "ok - pg_controldata on backup : CRC OK"

    # --- restore & start as a standalone cluster ---
    restore-pg \
      || { echo "FAIL - restore" >&2; exit 1; }
    start-pg-restored \
      || {
           echo "---- restored log ----" >&2
           cat "${restored_log}" >&2 || true
           echo "FAIL - restored cluster did not start (torn pg_control?)" >&2
           exit 1
         }
    echo "ok - restored cluster started (pg_control in backup is consistent)"

    # --- data sanity ---
    val="$(psql-restored-tAq 'select count(*) from t;' 2>/dev/null || echo ERR)"
    [ "${val}" = "100000" ] \
      || { echo "FAIL - restored data check (got '${val}')" >&2; exit 1; }
    echo "ok - restored data readable (count(t)=${val})"

    # --- cleanup ---
    stop-pg-restored
    stop-pg

    echo
    echo "ALL TESTS PASSED"
    goto home
    # bash
    echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
    sleep 5
  }
  done

  since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
  echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
  coredumpctl --no-pager --since="${since_time}" --until="now" # 1>/dev/null 2>&1;
}
