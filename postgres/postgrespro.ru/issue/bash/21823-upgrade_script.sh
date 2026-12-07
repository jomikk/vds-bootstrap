#!/usr/bin/env bash
set -euo pipefail

PG17_BIN=$1
PG20_BIN=$2

WORKDIR=$3
PG17_DATA="$WORKDIR/pg17_data"
PG20_DATA="$WORKDIR/pg20_data"

test -d ${PG17_DATA} && rm -rf ${PG17_DATA}
test -d ${PG20_DATA} && rm -rf ${PG20_DATA}

PORT=55432

mkdir -p "$WORKDIR"
cd "$WORKDIR"

# 1. Initialize PostgreSQL 17
"$PG17_BIN/initdb" -D "$PG17_DATA" -U postgres

# 2. Start PostgreSQL 17
"$PG17_BIN/pg_ctl" -D "$PG17_DATA" \
    -o "-p $PORT" -l "$WORKDIR/pg17.log" start

export PGHOST=localhost
export PGPORT="$PORT"
export PGUSER=postgres

# 3. Create benchmark database
"$PG17_BIN/createdb" benchdb

# 4. Initialize pgbench tables
"$PG17_BIN/pgbench" -i -s ${SCALE} benchdb

# 5. Generate WAL with pgbench transactions
"$PG17_BIN/pgbench" \
    -c ${CLIENTS} \
    -j ${THREADS} \
    -t ${TRANSACTIONS} \
    -P 1 \
    benchdb

# 6. Inspect WAL
echo "Current WAL LSN:"
"$PG17_BIN/psql" -d benchdb \
    -c "SELECT pg_current_wal_lsn();"

echo "WAL directory size:"
du -sh "$PG17_DATA/pg_wal"

# 7. Stop PostgreSQL 17
"$PG17_BIN/pg_ctl" -D "$PG17_DATA" -m fast stop

# 8. Initialize PostgreSQL 20
"$PG20_BIN/initdb" -D "$PG20_DATA" -U postgres

# 9. Check upgrade compatibility
"$PG20_BIN/pg_upgrade" \
    -b "$PG17_BIN" \
    -B "$PG20_BIN" \
    -d "$PG17_DATA" \
    -D "$PG20_DATA" \
    -p "$PORT" \
    -P "$((PORT + 1))" \
    --check

# 10. Upgrade PostgreSQL 17 -> 20
"$PG20_BIN/pg_upgrade" \
    -b "$PG17_BIN" \
    -B "$PG20_BIN" \
    -d "$PG17_DATA" \
    -D "$PG20_DATA" \
    -p "$PORT" \
    -P "$((PORT + 1))"

# 11. Start PostgreSQL 20
"$PG20_BIN/pg_ctl" -D "$PG20_DATA" \
    -o "-p $PORT" -l "$WORKDIR/pg20.log" start

# 12. Verify upgraded data
"$PG20_BIN/psql" -d benchdb \
    -c "SELECT version();" \
    -c "SELECT count(*) FROM pgbench_accounts;" \
    -c "SELECT count(*) FROM pgbench_history;"

"$PG20_BIN/pg_ctl" -D "$PG20_DATA" -m fast stop

echo "Upgrade completed successfully!"

