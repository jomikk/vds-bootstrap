#!/usr/bin/env bash
set -euo pipefail

# 1. Настройка путей к собранным бинарникам PostgreSQL
PG_INSTALL_DIR="${PG_INSTALL_DIR:-${install}}"

echo " -> pwd : $(pwd)"
echo " -> PG_INSTALL_DIR: ${PG_INSTALL_DIR}"

if [[ ! -x "${PG_INSTALL_DIR}/bin/pg_ctl" ]]; then
    echo "Ошибка: не найден ${PG_INSTALL_DIR}/bin/pg_ctl" >&2
    exit 1
fi

export PATH="${PG_INSTALL_DIR}/bin:${PATH}"
export LD_LIBRARY_PATH="${PG_INSTALL_DIR}/lib:${LD_LIBRARY_PATH:-}"

PRIMARY_PORT=55450
STANDBY_PORT=55451
BASE_DIR="/tmp/pg_atomic_standby_test"
PRIMARY_DATA="${BASE_DIR}/primary"
STANDBY_DATA="${BASE_DIR}/standby"
WORK_DIR="${BASE_DIR}/work"

WRITERS=8
ROWS_PER_WRITER=1000
EXPECTED_TOTAL=$((WRITERS * ROWS_PER_WRITER))
READERS=32
THREADS=8
DURATION=60

rm -rf "${BASE_DIR}"
mkdir -p "${PRIMARY_DATA}" "${WORK_DIR}"

cleanup() {
    kill $(jobs -p) 2>/dev/null || true
    pg_ctl -D "${STANDBY_DATA}" stop -m immediate >/dev/null 2>&1 || true
    pg_ctl -D "${PRIMARY_DATA}" stop -m immediate >/dev/null 2>&1 || true
    rm -rf "${BASE_DIR}"
}
trap cleanup EXIT

# 2. Инициализация и запуск Primary
initdb -D "${PRIMARY_DATA}" -A trust --no-locale --encoding=UTF8 >/dev/null

cat <<EOF >> "${PRIMARY_DATA}/postgresql.conf"
port = ${PRIMARY_PORT}
unix_socket_directories = '/tmp'
max_connections = 150
max_prepared_transactions = 100
enable_tx_groups = true
wal_level = replica
max_wal_senders = 5
hot_standby = on
shared_buffers = 256MB
EOF

echo "host replication all 127.0.0.1/32 trust" >> "${PRIMARY_DATA}/pg_hba.conf"
echo "host replication all ::1/128 trust" >> "${PRIMARY_DATA}/pg_hba.conf"

pg_ctl -D "${PRIMARY_DATA}" -l "${BASE_DIR}/primary.log" start >/dev/null

# 3. Создание физической реплики через pg_basebackup
pg_basebackup -h 127.0.0.1 -p "${PRIMARY_PORT}" -D "${STANDBY_DATA}" -Fp -Xs -P -R >/dev/null 2>&1

cat <<EOF >> "${STANDBY_DATA}/postgresql.conf"
port = ${STANDBY_PORT}
hot_standby = on
max_standby_streaming_delay = -1
EOF

pg_ctl -D "${STANDBY_DATA}" -l "${BASE_DIR}/standby.log" start >/dev/null

# 4. Создание тестовой таблицы на Primary и ожидание её появления на Standby
psql -h /tmp -p "${PRIMARY_PORT}" -d postgres -v ON_ERROR_STOP=1 <<EOF
CREATE TABLE target_table (
    batch_id   bigint NOT NULL,
    worker_id  int    NOT NULL,
    row_num    int    NOT NULL,
    payload    text   NOT NULL
);
CREATE INDEX idx_target_batch ON target_table (batch_id);
EOF

sleep 1

# 5. Сценарий для читателей pgbench на Standby
# При обнаружении неполного батча (<> 8000) pgbench намеренно роняет запрос с ошибкой деления на ноль (1/0),
# чтобы мгновенно зафиксировать аномалию (т.к. Standby работает в режиме read-only).
cat <<EOF > "${WORK_DIR}/standby_reader.sql"
-- Проверка 1: READ COMMITTED на реплике
BEGIN ISOLATION LEVEL READ COMMITTED;
WITH max_b AS (
    SELECT COALESCE(max(batch_id), 0) AS top_id FROM target_table
),
anomalies AS (
    SELECT t.batch_id, count(*) AS cnt
    FROM target_table t, max_b
    WHERE t.batch_id > max_b.top_id - 10
    GROUP BY t.batch_id
    HAVING count(*) <> ${EXPECTED_TOTAL}
)
SELECT 1 / CASE WHEN EXISTS (SELECT 1 FROM anomalies) THEN 0 ELSE 1 END;
COMMIT;

-- Проверка 2: REPEATABLE READ на реплике
BEGIN ISOLATION LEVEL REPEATABLE READ;
WITH max_b AS (
    SELECT COALESCE(max(batch_id), 0) AS top_id FROM target_table
),
anomalies AS (
    SELECT t.batch_id, count(*) AS cnt
    FROM target_table t, max_b
    WHERE t.batch_id > max_b.top_id - 10
    GROUP BY t.batch_id
    HAVING count(*) <> ${EXPECTED_TOTAL}
)
SELECT 1 / CASE WHEN EXISTS (SELECT 1 FROM anomalies) THEN 0 ELSE 1 END;
COMMIT;
EOF

# 6. Фоновый координатор 8 параллельных писателей на Primary
(
    batch_id=1
    committed=0
    rolled_back=0
    end_time=$((SECONDS + DURATION))

    while (( SECONDS < end_time )); do
        group_name="rep_grp_${batch_id}"
        pids=()

        for w in $(seq 1 "${WRITERS}"); do
            psql -h /tmp -p "${PRIMARY_PORT}" -d postgres -q -v ON_ERROR_STOP=1 -c "
                BEGIN TRANSACTION IN GROUP '${group_name}';
                INSERT INTO target_table (batch_id, worker_id, row_num, payload)
                SELECT ${batch_id}, ${w}, g, repeat('x', 64)
                FROM generate_series(1, ${ROWS_PER_WRITER}) g;
                PREPARE TRANSACTION IN GROUP;
            " >/dev/null &
            pids+=($!)
        done

        for pid in "${pids[@]}"; do wait "$pid"; done

        if (( batch_id % 5 == 0 )); then
            psql -h /tmp -p "${PRIMARY_PORT}" -d postgres -q -v ON_ERROR_STOP=1 -c "ROLLBACK GROUP '${group_name}';" >/dev/null
            rolled_back=$((rolled_back + 1))
        else
            psql -h /tmp -p "${PRIMARY_PORT}" -d postgres -q -v ON_ERROR_STOP=1 -c "COMMIT GROUP IN '${group_name}';" >/dev/null
            committed=$((committed + 1))
        fi

        batch_id=$((batch_id + 1))
    done
    echo "[Primary Writers] Завершено: committed=${committed}, rolled_back=${rolled_back}"
) &
WRITER_PID=$!

# 7. Запуск 32 конкурентных читателей pgbench против Standby
echo "=== Старт стресс-теста Hot Standby (Primary:${PRIMARY_PORT} -> Standby:${STANDBY_PORT}, ${DURATION}s) ==="
pgbench \
    -h /tmp \
    -p "${STANDBY_PORT}" \
    -d postgres \
    -c "${READERS}" \
    -j "${THREADS}" \
    -T "${DURATION}" \
    -n \
    -f "${WORK_DIR}/standby_reader.sql"

wait "${WRITER_PID}"
sleep 2

# 8. Финальная сверка данных между Primary и Standby
echo ""
echo "=== Сверка итогового состояния Primary и Standby ==="
PRIMARY_COUNT=$(psql -h /tmp -p "${PRIMARY_PORT}" -d postgres -t -A -c "SELECT count(*) FROM target_table;")
STANDBY_COUNT=$(psql -h /tmp -p "${STANDBY_PORT}" -d postgres -t -A -c "SELECT count(*) FROM target_table;")
STANDBY_BROKEN=$(psql -h /tmp -p "${STANDBY_PORT}" -d postgres -t -A -c "
    SELECT count(*) FROM (
        SELECT batch_id FROM target_table GROUP BY batch_id HAVING count(*) <> ${EXPECTED_TOTAL}
    ) sub;
")

echo "Строк на Primary: ${PRIMARY_COUNT}"
echo "Строк на Standby: ${STANDBY_COUNT}"
echo "Битых батчей на Standby: ${STANDBY_BROKEN}"

if grep -E "PANIC|TRAP|FailedAssertion|Segmentation fault|division by zero" "${BASE_DIR}/standby.log" "${BASE_DIR}/primary.log"; then
    echo "FAILED: Обнаружены ошибки репликации или нарушение атомарности видимости на Standby!"
    exit 1
fi

if [[ "${PRIMARY_COUNT}" -ne "${STANDBY_COUNT}" || "${STANDBY_BROKEN}" -ne 0 ]]; then
    echo "FAILED: Расхождение данных между Primary и Standby!"
    exit 1
fi

echo "SUCCESS: Репликация Hot Standby прошла без нарушений атомарности видимости!"
