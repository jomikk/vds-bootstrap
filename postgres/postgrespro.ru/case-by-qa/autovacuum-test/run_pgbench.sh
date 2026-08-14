#!/usr/bin/env bash

set -euo pipefail

PGBENCH="${install}/bin/pgbench"
PSQL="${install}/bin/psql"

TEST_DIR="${notes}/case-by-qa/autovacuum-test"
SQL_DIR="$TEST_DIR/sql"

SETUP_LOG="$TEST_DIR/setup.log"
PGBENCH_LOG="$TEST_DIR/pgbench.log"

DB_HOST="localhost"
DB_PORT="5432"
DB_USER="jomikk"
DB_NAME="postgres"

CLIENTS="12"
JOBS="4"
DURATION="86400"
MAX_TRIES="100"

echo "$(date -Is) Starting pgbench workload"

"$PGBENCH" \
  -h "$DB_HOST" \
  -p "$DB_PORT" \
  -U "$DB_USER" \
  -d "$DB_NAME" \
  -n \
  -c "$CLIENTS" \
  -j "$JOBS" \
  -T "$DURATION" \
  --max-tries="$MAX_TRIES" \
  -f "$SQL_DIR/pgbench_insert.sql" \
  -f "$SQL_DIR/pgbench_update.sql" \
  -f "$SQL_DIR/pgbench_delete.sql" \
  -f "$SQL_DIR/pgbench_select.sql" \
  >"$PGBENCH_LOG" 2>&1

echo "$(date -Is) pgbench finished"
