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


echo "$(date -Is) Creating test objects in database $DB_NAME"

"$PSQL" \
  -h "$DB_HOST" \
  -p "$DB_PORT" \
  -U "$DB_USER" \
  -d "$DB_NAME" \
  -X \
  -v ON_ERROR_STOP=1 \
  -f "$SQL_DIR/setup.sql" \
  >"$SETUP_LOG" 2>&1

echo "$(date -Is) Test objects created"

