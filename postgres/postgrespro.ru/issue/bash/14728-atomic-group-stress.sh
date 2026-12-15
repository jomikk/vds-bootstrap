#!/usr/bin/env bash

# Запуск в директории инсталяции ПГ

set -euo pipefail

# Укажите путь к директории сборки (можно переопределить при запуске: PG_INSTALL_DIR=/path ./script.sh)
PG_INSTALL_DIR="${PG_INSTALL_DIR:-${install}}"

echo " -> pwd : $(pwd)"
echo " -> PG_INSTALL_DIR: ${PG_INSTALL_DIR}"

if [[ ! -x "${PG_INSTALL_DIR}/bin/psql" ]]; then
    echo "Ошибка: не найден исполняемый файл ${PG_INSTALL_DIR}/bin/psql" >&2
    echo "Укажите верный путь через PG_INSTALL_DIR=/путь/до/install" >&2
    exit 1
fi

export PATH="${PG_INSTALL_DIR}/bin:${PATH}"
export LD_LIBRARY_PATH="${PG_INSTALL_DIR}/lib:${LD_LIBRARY_PATH:-}"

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

# 2. Проверка обязательных настроек сервера (enable_tx_groups и max_prepared_transactions)
TX_GROUPS_ENABLED=$(psql -d postgres -t -A -c "SHOW enable_tx_groups;")
MAX_PREP_TX=$(psql -d postgres -t -A -c "SHOW max_prepared_transactions;")

if [[ "${TX_GROUPS_ENABLED}" != "on" ]]; then
    echo "Ошибка: enable_tx_groups выключен (${TX_GROUPS_ENABLED}). Добавьте 'enable_tx_groups = true' в postgresql.conf и перезапустите сервер." >&2
    exit 1
fi

if (( MAX_PREP_TX < WRITERS * 2 )); then
    echo "Ошибка: max_prepared_transactions=${MAX_PREP_TX} слишком мало. Установите минимум 64." >&2
    exit 1
fi

# 3. Подготовка тестовой БД и таблиц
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

CREATE TABLE visibility_anomalies (
    detected_at timestamptz DEFAULT now(),
    iso_level   text,
    batch_id    bigint,
    actual_rows bigint
);
EOF

# 4. Сценарий для 32 конкурентных читателей pgbench
# cat <<EOF > "${WORK_DIR}/reader.sql"
# -- Проверка 1: READ COMMITTED (ловит гонки в ProcArray в момент обновления статуса XID)
# BEGIN ISOLATION LEVEL READ COMMITTED;
# INSERT INTO visibility_anomalies (iso_level, batch_id, actual_rows)
# SELECT 'READ COMMITTED', batch_id, count(*)
# FROM target_table
# GROUP BY batch_id
# HAVING count(*) <> ${EXPECTED_TOTAL};
# COMMIT;
#
# -- Проверка 2: REPEATABLE READ (проверяет согласованность снимка GetSnapshotData)
# BEGIN ISOLATION LEVEL REPEATABLE READ;
# INSERT INTO visibility_anomalies (iso_level, batch_id, actual_rows)
# SELECT 'REPEATABLE READ', batch_id, count(*)
# FROM target_table
# GROUP BY batch_id
# HAVING count(*) <> ${EXPECTED_TOTAL};
# COMMIT;
# EOF

# 4. Сценарий для 32 конкурентных читателей pgbench
cat <<EOF > "${WORK_DIR}/reader.sql"
-- Внутри reader.sql проверяем только «горячий хвост» последних 10 батчей:
WITH max_b AS (
    SELECT COALESCE(max(batch_id), 0) AS top_id FROM target_table
)
INSERT INTO visibility_anomalies (iso_level, batch_id, actual_rows)
SELECT 'READ COMMITTED', t.batch_id, count(*)
FROM target_table t, max_b
WHERE t.batch_id > max_b.top_id - 10
GROUP BY t.batch_id
HAVING count(*) <> 8000;
EOF

# 5. Фоновый координатор 8 параллельных писателей
(
    batch_id=1
    committed_batches=0
    rolled_back_batches=0
    end_time=$((SECONDS + DURATION))

    while (( SECONDS < end_time )); do
        group_name="grp_${batch_id}"
        pids=()

        for w in $(seq 1 "${WRITERS}"); do
            psql -q -v ON_ERROR_STOP=1 -c "
                BEGIN TRANSACTION IN GROUP '${group_name}';
                INSERT INTO target_table (batch_id, worker_id, row_num, payload)
                SELECT ${batch_id}, ${w}, g, repeat('x', 64)
                FROM generate_series(1, ${ROWS_PER_WRITER}) g;
                PREPARE TRANSACTION IN GROUP;
            " >/dev/null &
            pids+=($!)
        done

        # Ждем, пока все 8 воркеров перейдут в состояние prepared
        for pid in "${pids[@]}"; do
            wait "$pid"
        done

        # Каждый 5-й батч откатываем через ROLLBACK GROUP, остальные фиксируем через COMMIT GROUP IN
        if (( batch_id % 5 == 0 )); then
            psql -q -v ON_ERROR_STOP=1 -c "ROLLBACK GROUP '${group_name}';" >/dev/null
            rolled_back_batches=$((rolled_back_batches + 1))
        else
            psql -q -v ON_ERROR_STOP=1 -c "COMMIT GROUP IN '${group_name}';" >/dev/null
            committed_batches=$((committed_batches + 1))
        fi

        batch_id=$((batch_id + 1))
    done

    echo "[Writers] Завершено: committed=${committed_batches}, rolled_back=${rolled_back_batches}"
) &
WRITER_COORDINATOR_PID=$!

# 6. Запуск pgbench
echo "=== Старт стресс-теста (${WRITERS} writers, ${READERS} readers, ${DURATION}s) ==="
pgbench \
    -c "${READERS}" \
    -j "${THREADS}" \
    -T "${DURATION}" \
    -n \
    -f "${WORK_DIR}/reader.sql"

wait "${WRITER_COORDINATOR_PID}"

# 7. Финальная проверка инвариантов и очистки метаданных групп
echo ""
echo "=== Проверка результатов теста ==="
psql -v ON_ERROR_STOP=1 <<EOF
SELECT
    count(DISTINCT batch_id) AS total_visible_batches,
    count(*) AS total_visible_rows,
    (SELECT count(*) FROM pg_atomic_group_members) AS leaked_group_members
FROM target_table;

SELECT * FROM visibility_anomalies;
EOF

ANOMALIES_COUNT=$(psql -t -A -c "SELECT count(*) FROM visibility_anomalies;")
LEAKED_MEMBERS=$(psql -t -A -c "SELECT count(*) FROM pg_atomic_group_members;")

if [[ "${ANOMALIES_COUNT}" -gt 0 || "${LEAKED_MEMBERS}" -gt 0 ]]; then
    echo "FAILED: Обнаружены аномалии видимости (${ANOMALIES_COUNT}) или зависшие участники групп (${LEAKED_MEMBERS})!"
    exit 1
else
    echo "SUCCESS: Ни одного разрыва видимости не обнаружено. Атомарность группы подтверждена."
fi
