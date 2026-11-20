#!/usr/bin/env bash

# Запуск в директории инсталяции ПГ

set -euo pipefail

# Настройки подключения и нагрузки
export PGHOST="${PGHOST:-/tmp}"
export PGPORT="${PGPORT:-5432}"
export PGDATABASE="${PGDATABASE:-atomic_stress_db}"

WRITERS=8               # Количество параллельных воркеров в одной atomic group
ROWS_PER_WRITER=1000    # Строк на одного воркера (итого 8000 на батч)
READERS=32              # Количество конкурентных читателей в pgbench
THREADS=8               # Потоков pgbench
DURATION=120            # Длительность теста в секундах

EXPECTED_TOTAL=$((WRITERS * ROWS_PER_WRITER))
WORK_DIR=$(mktemp -d /tmp/atomic_group_stress.XXXXXX)
trap 'kill $(jobs -p) 2>/dev/null || true; rm -rf "$WORK_DIR"' EXIT

# 1. Подготовка тестовой БД и таблицы (нужен max_prepared_transactions >= 100 в postgresql.conf)
psql -d postgres -v ON_ERROR_STOP=1 <<EOF
DROP DATABASE IF EXISTS ${PGDATABASE};
CREATE DATABASE ${PGDATABASE};
EOF

psql -v ON_ERROR_STOP=1 <<EOF
CREATE TABLE target_table (
    batch_id   bigint NOT NULL,
    worker_id  int    NOT NULL,
    row_num    int    NOT NULL,
    payload    text   NOT NULL
);

CREATE INDEX idx_target_batch ON target_table (batch_id);

-- Таблица для фиксации факта нарушения атомарности изнутри pgbench
CREATE TABLE visibility_anomalies (
    detected_at timestamptz DEFAULT now(),
    iso_level   text,
    batch_id    bigint,
    actual_rows bigint
);
EOF

# 2. Создаем кастомный SQL-сценарий для читателей pgbench
# Проверяем видимость как в READ COMMITTED, так и в REPEATABLE READ
cat <<EOF > "${WORK_DIR}/reader.sql"
-- Проверка 1: READ COMMITTED (ловит гонки в ProcArray в момент обновления статуса XID)
BEGIN ISOLATION LEVEL READ COMMITTED;
INSERT INTO visibility_anomalies (iso_level, batch_id, actual_rows)
SELECT 'READ COMMITTED', batch_id, count(*)
FROM target_table
GROUP BY batch_id
HAVING count(*) <> ${EXPECTED_TOTAL};
COMMIT;

-- Проверка 2: REPEATABLE READ (проверяет согласованность снимка GetSnapshotData)
BEGIN ISOLATION LEVEL REPEATABLE READ;
INSERT INTO visibility_anomalies (iso_level, batch_id, actual_rows)
SELECT 'REPEATABLE READ', batch_id, count(*)
FROM target_table
GROUP BY batch_id
HAVING count(*) <> ${EXPECTED_TOTAL};
COMMIT;
EOF

# 3. Запускаем фоновый цикл координатора писателей (8 воркеров + COMMIT ATOMIC GROUP)
(
    batch_id=1
    end_time=$((SECONDS + DURATION))

    while (( SECONDS < end_time )); do
        group_name="grp_${batch_id}"
        pids=()

        # Запускаем N параллельных писателей в фоне
        for w in $(seq 1 "${WRITERS}"); do
            gid="gid_${batch_id}_w${w}"
            psql -q -v ON_ERROR_STOP=1 -c "
                BEGIN;
                INSERT INTO target_table (batch_id, worker_id, row_num, payload)
                SELECT ${batch_id}, ${w}, g, repeat('x', 64)
                FROM generate_series(1, ${ROWS_PER_WRITER}) g;
                PREPARE TRANSACTION '${gid}' ATOMIC GROUP '${group_name}';
            " >/dev/null &
            pids+=($!)
        done

        # Ждем, пока все 8 воркеров дойдут до состояния PREPARED
        for pid in "${pids[@]}"; do
            wait "$pid"
        done

        # Атомарно фиксируем всю группу разом (главный момент для гонки с читателями)
        psql -q -v ON_ERROR_STOP=1 -c "COMMIT PREPARED ATOMIC GROUP '${group_name}';" >/dev/null

        batch_id=$((batch_id + 1))
    done
    echo "[Writers] Завершено батчей: $((batch_id - 1))"
) &
WRITER_COORDINATOR_PID=$!

# 4. Запускаем 32 потока читателей в pgbench параллельно с писателями
echo "=== Старт стресс-теста (${WRITERS} writers, ${READERS} readers, ${DURATION}s) ==="
pgbench \
    -c "${READERS}" \
    -j "${THREADS}" \
    -T "${DURATION}" \
    -n \
    -f "${WORK_DIR}/reader.sql"

# Ждем корректного завершения последнего батча писателей
wait "${WRITER_COORDINATOR_PID}"

# 5. Итоговая проверка инвариантов
echo ""
echo "=== Проверка результатов теста ==="
psql -v ON_ERROR_STOP=1 <<EOF
SELECT
    count(DISTINCT batch_id) AS total_committed_batches,
    count(*) AS total_rows_inserted
FROM target_table;

SELECT * FROM visibility_anomalies;
EOF

ANOMALIES_COUNT=$(psql -t -A -c "SELECT count(*) FROM visibility_anomalies;")

if [[ "${ANOMALIES_COUNT}" -gt 0 ]]; then
    echo "FAILED: Обнаружены разрывы видимости (${ANOMALIES_COUNT} раз)! Смотрите таблицу visibility_anomalies."
    exit 1
else
    echo "SUCCESS: Ни одного разрыва видимости не обнаружено. Атомарность группы подтверждена."
fi
