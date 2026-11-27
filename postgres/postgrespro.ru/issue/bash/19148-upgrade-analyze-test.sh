#!/usr/bin/env bash

# PGPRO-19148 / PGPRO-19167 test: pg_upgrade + ANALYZE (no crash/overflow).
# Style follows 21909-main-btree_index-v2.sh and uses func-pg.sh helpers.

{
  {
    source ~/upload/func-pg.sh
  }

  branches=(
    'origin/19167-ent-19.1'
    'origin/19167-ent-master'
    'origin/19167-ent-18.7'
  );

  WORKDIR="$(mktemp -d /tmp/pg19148.XXXXXX)"
  OLD_DATA="$WORKDIR/old"
  NEW_DATA="$WORKDIR/new"
  OLD_LOG="$WORKDIR/old.log"
  NEW_LOG="$WORKDIR/new.log"
  UPGRADE_LOG="$WORKDIR/pg_upgrade.log"
  OLD_PORT=5433
  NEW_PORT=5434
  SOCKET_DIR="$WORKDIR/sock"
  mkdir -p "$SOCKET_DIR"

  cleanup() {
    "${install}/bin/pg_ctl" -D "$NEW_DATA" -m immediate stop >/dev/null 2>&1
    "${install}/bin/pg_ctl" -D "$OLD_DATA" -m immediate stop >/dev/null 2>&1
    rm -rf "$WORKDIR"
  }
  trap cleanup EXIT

  for branch in "${branches[@]}"; do
  {
    echo "Ent / branch : ${branch} ..."

    export ASAN_LOG_PREFIX=~/upload/pg_19148_asan.log && rm -f "${ASAN_LOG_PREFIX}"
    export ASAN_OPTIONS="detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0:log_path=${ASAN_LOG_PREFIX}"

    kill-pg
    env-pg ~/issues/14728/ent
    git-pg ${branch} -r
    install-asan-pg

    # --- 1. Create and fill the old cluster ---
    echo ">>> initdb old cluster"
    "${install}/bin/initdb" -D "$OLD_DATA" --no-instructions -A trust > /dev/null 2>&1
    cat >> "$OLD_DATA/postgresql.conf" <<EOF
port = $OLD_PORT
unix_socket_directories = '$SOCKET_DIR'
listen_addresses = ''
EOF

    echo ">>> start old cluster"
    "${install}/bin/pg_ctl" -D "$OLD_DATA" -l "$OLD_LOG" -o "-k $SOCKET_DIR" -w start > /dev/null 2>&1

    echo ">>> fill old cluster (5M rows + bytea/wide table)"
    "${install}/bin/psql" -h "$SOCKET_DIR" -p "$OLD_PORT" -d postgres -q -v ON_ERROR_STOP=1 -c "CREATE DATABASE updb;"
    "${install}/bin/psql" -h "$SOCKET_DIR" -p "$OLD_PORT" -d updb -q -v ON_ERROR_STOP=1 <<'EOF'
CREATE TABLE t (a int, b text);
INSERT INTO t SELECT g, NULLIF(md5(g::text), '') FROM generate_series(1, 5000000) g;
CREATE TABLE t2 (a int, b bytea, c text);
INSERT INTO t2 SELECT g, random()::bytea, repeat('x', 1000) FROM generate_series(1, 100000) g;
VACUUM ANALYZE t;
VACUUM ANALYZE t2;
EOF

    echo ">>> stop old cluster"
    "${install}/bin/pg_ctl" -D "$OLD_DATA" -m fast -w stop > /dev/null 2>&1

    # --- 2. Create the new cluster ---
    echo ">>> initdb new cluster"
    "${install}/bin/initdb" -D "$NEW_DATA" --no-instructions -A trust > /dev/null 2>&1
    cat >> "$NEW_DATA/postgresql.conf" <<EOF
port = $NEW_PORT
unix_socket_directories = '$SOCKET_DIR'
listen_addresses = ''
EOF

    # --- 3. pg_upgrade ---
    echo ">>> pg_upgrade"
    "${install}/bin/pg_upgrade" \
        --old-datadir "$OLD_DATA" \
        --new-datadir "$NEW_DATA" \
        --old-options "-p $OLD_PORT -k $SOCKET_DIR" \
        --new-options "-p $NEW_PORT -k $SOCKET_DIR" \
        --no-sync > "$UPGRADE_LOG" 2>&1
    if [[ $? -ne 0 ]]; then
        echo "pg_upgrade failed, log tail:"
        tail -50 "$UPGRADE_LOG"
        continue
    fi

    echo ">>> start new cluster"
    "${install}/bin/pg_ctl" -D "$NEW_DATA" -l "$NEW_LOG" -o "-k $SOCKET_DIR" -w start > /dev/null 2>&1

    # --- 4. Form statistics and read data on the upgraded cluster ---
    echo ">>> ANALYZE + SELECT on upgraded cluster"
    analyze_rc=0
    "${install}/bin/psql" -h "$SOCKET_DIR" -p "$NEW_PORT" -d updb -q -v ON_ERROR_STOP=1 <<'EOF' || analyze_rc=$?
ANALYZE t;
ANALYZE t2;
SELECT count(*) FROM t;
SELECT count(*) FROM t2;
SELECT sum(length(b)) FROM t;
EOF

    # --- 5. Check logs ---
    echo "=== LOG CHECK ==="
    fail=0
    for token in "buffer overflow" "Segmentation" "Aborted" "PANIC" "read too few"; do
        if grep -q "$token" "$NEW_LOG" 2>/dev/null; then
            echo "!!! Found '$token' in new cluster log"
            grep -n "$token" "$NEW_LOG" | tail -5
            fail=1
        fi
    done
    if grep -q "ERROR" "$UPGRADE_LOG" 2>/dev/null; then
        echo "!!! Found 'ERROR' in pg_upgrade.log"
        grep -n "ERROR" "$UPGRADE_LOG" | tail -5
        fail=1
    fi
    if [[ $analyze_rc -ne 0 ]]; then
        echo "!!! ANALYZE/SELECT returned rc=$analyze_rc"
        fail=1
    fi

    "${install}/bin/pg_ctl" -D "$NEW_DATA" -m fast -w stop > /dev/null 2>&1

    if [[ $fail -eq 0 ]]; then
        echo "=== PASS: no crash/overflow after pg_upgrade + ANALYZE ==="
    else
        echo "=== FAIL: see messages above ==="
    fi
  }
  done

  cd "${home:-$HOME}"
}
