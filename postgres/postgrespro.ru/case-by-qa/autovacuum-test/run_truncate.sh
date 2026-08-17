#!/usr/bin/env bash

PSQL="${install}/bin/psql"

DB_HOST="localhost"
DB_PORT="5432"
DB_NAME="postgres"
DB_USER="jomikk"

PSQL_ARGS=(
  -h "$DB_HOST"
  -p "$DB_PORT"
  -U "$DB_USER"
  -d "$DB_NAME"
  -X
  -v ON_ERROR_STOP=1
)

while true; do
  vacuum=$(
    "$PSQL" "${PSQL_ARGS[@]}" -At -c "
      SELECT p.pid || ' phase=' || p.phase
      FROM pg_stat_progress_vacuum AS p
      JOIN pg_stat_activity AS a USING (pid)
      WHERE p.relid =
            'xpress.msgarchivestore_default'::regclass
        AND a.backend_type = 'autovacuum worker'
      LIMIT 1;
    "
  ) || {
    echo "$(date -Is) PostgreSQL connection or query failed"
    break
  }

  if [ -n "$vacuum" ]; then
    echo "$(date -Is) autovacuum detected: $vacuum"

#    "$PSQL" "${PSQL_ARGS[@]}" -c "
#      SET lock_timeout = '60s';
#      TRUNCATE xpress.msgarchivestore;
#    " || echo "$(date -Is) TRUNCATE failed"

    "$PSQL" "${PSQL_ARGS[@]}" -c "
      TRUNCATE xpress.msgarchivestore;
    " || echo "$(date -Is) TRUNCATE failed"

    sleep 2
  else
    sleep 0.2
  fi
done
