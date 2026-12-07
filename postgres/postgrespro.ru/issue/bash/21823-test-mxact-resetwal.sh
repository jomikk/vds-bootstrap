#!/usr/bin/env bash
set -euo pipefail

PG17_BIN="${1:?Usage: $0 <PG17_BIN> <PG20_BIN> <WORKDIR>}"
PG20_BIN="${2:?Usage: $0 <PG17_BIN> <PG20_BIN> <WORKDIR>}"
WORKDIR="${3:?Usage: $0 <PG17_BIN> <PG20_BIN> <WORKDIR>}"

PG17_DATA="$WORKDIR/pg17_data"
PG20_DATA="$WORKDIR/pg20_data"

rm -rf "${PG17_DATA}" "${PG20_DATA}"
rm -f "$WORKDIR/pg17.log" "$WORKDIR/pg20.log" "$WORKDIR/gen_mxact.sql"

PORT=55432
CLIENTS="${CLIENTS:-13}"
THREADS="${THREADS:-4}"
TRANSACTIONS="${TRANSACTIONS:-5000}"
SCALE="${SCALE:-50}"

cleanup() {
  "$PG17_BIN/pg_ctl" -D "$PG17_DATA" -m immediate stop >/dev/null 2>&1 || true
  "$PG20_BIN/pg_ctl" -D "$PG20_DATA" -m immediate stop >/dev/null 2>&1 || true
}
trap cleanup EXIT

mkdir -p "$WORKDIR"
cd "$WORKDIR"

# 1. Initialize PostgreSQL 17
echo "=== [1] Initialize old cluster ($PG17_BIN) ==="
"$PG17_BIN/initdb" -D "$PG17_DATA" --no-sync -U postgres >/dev/null

# 2. Start PostgreSQL 17
"$PG17_BIN/pg_ctl" -D "$PG17_DATA" \
    -o "-p $PORT -k $WORKDIR" -l "$WORKDIR/pg17.log" start >/dev/null

export PGHOST="$WORKDIR"
export PGPORT="$PORT"
export PGUSER=postgres

# 3. Create benchmark database & table for live MultiXacts
"$PG17_BIN/createdb" benchdb
"$PG17_BIN/pgbench" -i -s "${SCALE}" benchdb >/dev/null

"$PG17_BIN/psql" -d benchdb -v ON_ERROR_STOP=1 -q <<'EOF'
CREATE EXTENSION IF NOT EXISTS pageinspect;
CREATE TABLE mxact_bench (id int PRIMARY KEY, val int, payload text);
INSERT INTO mxact_bench SELECT g, 0, repeat('x', 100) FROM generate_series(1, 100) g;
EOF

# 4. Generate standard WAL + concurrent MultiXacts on PG17
echo "=== [2] Generate WAL & live MultiXacts on old cluster ==="
"$PG17_BIN/pgbench" \
    -c "${CLIENTS}" \
    -j "${THREADS}" \
    -t "${TRANSACTIONS}" \
    benchdb >/dev/null

cat <<'EOF' > "$WORKDIR/gen_mxact.sql"
\set id random(1, 100)
BEGIN;
SELECT val FROM mxact_bench WHERE id = :id FOR SHARE;
SELECT pg_sleep(0.02);
COMMIT;
EOF

"$PG17_BIN/pgbench" \
    -n -c "${CLIENTS}" -j "${THREADS}" -T 10 \
    -f "$WORKDIR/gen_mxact.sql" benchdb >/dev/null

echo "Live MultiXact tuples on PG17:"
"$PG17_BIN/psql" -d benchdb -v ON_ERROR_STOP=1 -c "
SELECT count(*) AS live_multixact_tuples
FROM heap_page_items(get_raw_page('mxact_bench', 0))
WHERE (t_infomask & 4096) != 0;"

# 5. Stop PostgreSQL 17 & inspect control data
"$PG17_BIN/pg_ctl" -D "$PG17_DATA" -m fast stop >/dev/null
echo "PG17 pg_controldata (MultiXact):"
"$PG17_BIN/pg_controldata" "$PG17_DATA" | grep -E "NextMultiXactId|NextMultiOffset"

# 6. Initialize PostgreSQL 20 (new cluster)
echo "=== [3] Initialize new cluster ($PG20_BIN) and run pg_upgrade ==="
"$PG20_BIN/initdb" -D "$PG20_DATA" --no-sync -U postgres >/dev/null

# 7. Check & execute upgrade PostgreSQL 17 -> 20
"$PG20_BIN/pg_upgrade" \
    -b "$PG17_BIN" \
    -B "$PG20_BIN" \
    -d "$PG17_DATA" \
    -D "$PG20_DATA" \
    -p "$PORT" \
    -P "$((PORT + 1))" \
    --check # >/dev/null

"$PG20_BIN/pg_upgrade" \
    -b "$PG17_BIN" \
    -B "$PG20_BIN" \
    -d "$PG17_DATA" \
    -D "$PG20_DATA" \
    -p "$PORT" \
    -P "$((PORT + 1))" # >/dev/null

echo "PG20 pg_controldata right after pg_upgrade:"
"$PG20_BIN/pg_controldata" "$PG20_DATA" | grep -E "NextMultiXactId|NextMultiOffset"

# 8. Test pg_resetwal -O 0 rejection on upgraded cluster
echo "=== [4] Test pg_resetwal -O 0 rejection on upgraded cluster ==="
set +e
OUT_O0=$("$PG20_BIN/pg_resetwal" -f -O 0 "$PG20_DATA" 2>&1)
RC_O0=$?
set -e
echo "pg_resetwal -f -O 0 -> rc=${RC_O0}, out=${OUT_O0}"
if [[ "${RC_O0}" -eq 0 ]]; then
  echo "FAILED: pg_resetwal allowed -O 0 on upgraded cluster!" >&2
  exit 1
fi

# 9. Test pg_resetwal guess = 1 when pg_control is corrupted on upgraded cluster
echo "=== [5] Test pg_resetwal guess = 1 with corrupted pg_control ==="
dd if=/dev/zero of="$PG20_DATA/global/pg_control" bs=1 count=64 conv=notrunc status=none
rm -f "$PG20_DATA/pg_multixact/offsets/"*

"$PG20_BIN/pg_resetwal" -f -x "$PG20_DATA" >/dev/null
CTRL_AFTER=$("$PG20_BIN/pg_controldata" "$PG20_DATA")
echo "${CTRL_AFTER}" | grep -E "NextMultiXactId|NextMultiOffset"

if ! grep -Eq "NextMultiOffset:[[:space:]]*1$" <<< "${CTRL_AFTER}"; then
  echo "FAILED: pg_resetwal guessed NextMultiOffset != 1!" >&2
  exit 1
fi

# 10.1 Start upgraded PostgreSQL 20, create new MultiXacts and run VACUUM FREEZE
# echo "=== [6] Start upgraded cluster, create new MultiXacts & run VACUUM FREEZE ==="
# "$PG20_BIN/pg_ctl" -D "$PG20_DATA" \
#     -o "-p $PORT -k $WORKDIR" -l "$WORKDIR/pg20.log" start >/dev/null
# Result:
# "$PG20_BIN/pgbench" \
#     -n -c "${CLIENTS}" -j "${THREADS}" -T 4 \
#     -f "$WORKDIR/gen_mxact.sql" benchdb >/dev/null
#
# "$PG20_BIN/psql" -d benchdb -v ON_ERROR_STOP=1 \
#     -c "SELECT version();" \
#     -c "SELECT count(*) FROM pgbench_accounts;" \
#     -c "VACUUM FREEZE mxact_bench;"
#
# "$PG20_BIN/pg_ctl" -D "$PG20_DATA" -m fast stop >/dev/null

# 10.2 Start upgraded PostgreSQL 20, create new MultiXacts and run VACUUM FREEZE
echo "=== [6] Start upgraded cluster, create new MultiXacts & run VACUUM FREEZE ==="
"$PG20_BIN/pg_ctl" -D "$PG20_DATA" \
    -o "-p $PORT -k $WORKDIR" -l "$WORKDIR/pg20.log" start >/dev/null

"$PG20_BIN/createdb" post_reset_db
"$PG20_BIN/psql" -d post_reset_db -v ON_ERROR_STOP=1 -q <<'EOF'
CREATE TABLE mxact_bench (id int PRIMARY KEY, val int, payload text);
INSERT INTO mxact_bench SELECT g, 0, repeat('x', 100) FROM generate_series(1, 100) g;
EOF

"$PG20_BIN/pgbench" \
    -n -c "${CLIENTS}" -j "${THREADS}" -T 4 \
    -f "$WORKDIR/gen_mxact.sql" post_reset_db >/dev/null

"$PG20_BIN/psql" -d post_reset_db -v ON_ERROR_STOP=1 \
    -c "SELECT version();" \
    -c "VACUUM FREEZE mxact_bench;"

"$PG20_BIN/pg_ctl" -D "$PG20_DATA" -m fast stop >/dev/null

# 10.3 Start upgraded PostgreSQL 20, create new MultiXacts and run VACUUM FREEZE
#echo "=== [6] Scenario B: Corrupted pg_control -> guess = 1 + VACUUM FREEZE ==="
#dd if=/dev/zero of="$PG20_DATA/global/pg_control" bs=1 count=64 conv=notrunc status=none
#rm -f "$PG20_DATA/pg_multixact/offsets/"*
#
#"$PG20_BIN/pg_resetwal" -f "$PG20_DATA" >/dev/null
#CTRL_AFTER=$("$PG20_BIN/pg_controldata" "$PG20_DATA")
#echo "${CTRL_AFTER}" | grep -E "NextMultiXactId|NextMultiOffset"
#
#if ! grep -Eq "NextMultiOffset:[[:space:]]*1$" <<< "${CTRL_AFTER}"; then
#  echo "FAILED: pg_resetwal guessed NextMultiOffset != 1!" >&2
#  exit 1
#fi
#
#"$PG20_BIN/pg_ctl" -D "$PG20_DATA" \
#    -o "-p $PORT -k $WORKDIR" -l "$WORKDIR/pg20.log" start >/dev/null
#
#"$PG20_BIN/createdb" post_reset_db
#"$PG20_BIN/psql" -d post_reset_db -v ON_ERROR_STOP=1 -q <<'EOF'
#CREATE TABLE mxact_bench (id int PRIMARY KEY, val int, payload text);
#INSERT INTO mxact_bench SELECT g, 0, repeat('x', 100) FROM generate_series(1, 100) g;
#EOF
#
#"$PG20_BIN/pgbench" -n -c "${CLIENTS}" -j "${THREADS}" -T 4 \
#    -f "$WORKDIR/gen_mxact.sql" post_reset_db >/dev/null
#
#"$PG20_BIN/psql" -d post_reset_db -v ON_ERROR_STOP=1 \
#    -c "SELECT version();" \
#    -c "VACUUM FREEZE mxact_bench;"
#
#"$PG20_BIN/pg_ctl" -D "$PG20_DATA" -m fast stop >/dev/null


# 11. Check logs for ASan / Assert / invalid offset errors
if grep -E "AddressSanitizer|TRAP:|FailedAssertion|PANIC|has invalid offset" "$WORKDIR/pg17.log" "$WORKDIR/pg20.log"; then
  echo "FAILED: Critical errors found in server logs!" >&2
  exit 1
fi

echo "Upgrade + MultiXact pg_resetwal verification completed successfully!"
