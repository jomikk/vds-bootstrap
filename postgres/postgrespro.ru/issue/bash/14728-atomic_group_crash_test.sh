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

export PGHOST="/tmp"
export PGPORT=55439
export PGDATA="/tmp/pg_atomic_crash_data"
export PGDATABASE="atomic_crash_db"

WRITERS=8
ROWS_PER_WRITER=1000
EXPECTED_TOTAL=$((WRITERS * ROWS_PER_WRITER))
CRASH_CYCLES=10          # Сколько циклов падения/восстановления провести

rm -rf "${PGDATA}"
mkdir -p "${PGDATA}"

# 2. Инициализация отдельного тестового кластера (чтобы не ронять основной сервер)
initdb -D "${PGDATA}" -A trust --no-locale --encoding=UTF8 >/dev/null

cat <<EOF >> "${PGDATA}/postgresql.conf"
port = ${PGPORT}
unix_socket_directories = '${PGHOST}'
max_connections = 100
max_prepared_transactions = 100
enable_tx_groups = true
shared_buffers = 256MB
checkpoint_timeout = 30s
EOF

pg_ctl -D "${PGDATA}" -l "${PGDATA}/postgres.log" start >/dev/null
trap 'pg_ctl -D "${PGDATA}" stop -m immediate >/dev/null 2>&1 || true; rm -rf "${PGDATA}"' EXIT

createdb "${PGDATABASE}"
psql -v ON_ERROR_STOP=1 <<EOF
CREATE TABLE target_table (
    batch_id   bigint NOT NULL,
    worker_id  int    NOT NULL,
    row_num    int    NOT NULL,
    payload    text   NOT NULL
);
CREATE INDEX idx_target_batch ON target_table (batch_id);
EOF

# 3. Цикл жестких остановок (stop -m immediate) под конкурентной нагрузкой
batch_counter=1

for cycle in $(seq 1 "${CRASH_CYCLES}"); do
    echo "=== Цикл Crash Recovery #${cycle}/${CRASH_CYCLES} ==="

    # Сценарий А: Создаем группу, доводим всех 8 воркеров до PREPARED, но НЕ коммитим до краша
    prep_group="prep_survive_${cycle}"
    prep_batch=$((batch_counter++))
    pids=()
    for w in $(seq 1 "${WRITERS}"); do
        psql -q -v ON_ERROR_STOP=1 -c "
            BEGIN TRANSACTION IN GROUP '${prep_group}';
            INSERT INTO target_table VALUES (${prep_batch}, ${w}, generate_series(1, ${ROWS_PER_WRITER}), 'prepared_before_crash');
            PREPARE TRANSACTION IN GROUP;
        " >/dev/null &
        pids+=($!)
    done
    for pid in "${pids[@]}"; do wait "$pid"; done

    # Сценарий Б: Запускаем непрерывный поток новых групп в фоне, чтобы поймать момент коммита при краше
    (
        local_b=$((batch_counter + 1000 * cycle))
        while true; do
            g_name="live_${cycle}_${local_b}"
            w_pids=()
            for w in $(seq 1 "${WRITERS}"); do
                psql -q -c "
                    BEGIN TRANSACTION IN GROUP '${g_name}';
                    INSERT INTO target_table VALUES (${local_b}, ${w}, generate_series(1, ${ROWS_PER_WRITER}), 'live_batch');
                    PREPARE TRANSACTION IN GROUP;
                " >/dev/null 2>&1 &
                w_pids+=($!)
            done
            for wp in "${w_pids[@]}"; do wait "$wp" 2>/dev/null || true; done

            if (( local_b % 3 == 0 )); then
                psql -q -c "ROLLBACK GROUP '${g_name}';" >/dev/null 2>&1 || true
            else
                psql -q -c "COMMIT GROUP IN '${g_name}';" >/dev/null 2>&1 || true
            fi
            local_b=$((local_b + 1))
        done
    ) &
    FLOOD_PID=$!

    # Даем фоновому потоку поработать 2 секунды и наносим удар (immediate stop)
    sleep 2
    echo "  -> Выполняем pg_ctl stop -m immediate..."
    pg_ctl -D "${PGDATA}" stop -m immediate >/dev/null
    kill "${FLOOD_PID}" 2>/dev/null || true
    wait "${FLOOD_PID}" 2>/dev/null || true

    # 4. Перезапуск сервера (запуск процесса восстановления из WAL)
    echo "  -> Перезапуск сервера и восстановление из WAL..."
    pg_ctl -D "${PGDATA}" -l "${PGDATA}/postgres.log" start >/dev/null

    # Проверка 1: Ни один батч в таблице не должен быть «половинчатым» (строго 8000 строк)
    BROKEN_BATCHES=$(psql -t -A -c "
        SELECT count(*) FROM (
            SELECT batch_id FROM target_table GROUP BY batch_id HAVING count(*) <> ${EXPECTED_TOTAL}
        ) sub;
    ")
    if [[ "${BROKEN_BATCHES}" -ne 0 ]]; then
        echo "FAILED: После рестарта обнаружены неполные батчи (${BROKEN_BATCHES} шт.)!"
        psql -c "SELECT batch_id, count(*) FROM target_table GROUP BY batch_id HAVING count(*) <> ${EXPECTED_TOTAL};"
        exit 1
    fi

    # Проверка 2: Группа prep_survive_N должна пережить рестарт в полном составе (8 участников) и быть невидимой
    SURVIVED_MEMBERS=$(psql -t -A -c "SELECT count(*) FROM pg_atomic_group_members WHERE gid = '${prep_group}' AND status = 'prepared';")
    VISIBLE_BEFORE_COMMIT=$(psql -t -A -c "SELECT count(*) FROM target_table WHERE batch_id = ${prep_batch};")

    if [[ "${SURVIVED_MEMBERS}" -ne "${WRITERS}" || "${VISIBLE_BEFORE_COMMIT}" -ne 0 ]]; then
        echo "FAILED: Группа ${prep_group} некорректно восстановилась (members=${SURVIVED_MEMBERS}, visible=${VISIBLE_BEFORE_COMMIT})!"
        exit 1
    fi

    # Проверка 3: Штатно дофиксируем пережившую краш группу и убеждаемся, что все 8000 строк появились
    psql -q -v ON_ERROR_STOP=1 -c "COMMIT GROUP IN '${prep_group}';"
    VISIBLE_AFTER_COMMIT=$(psql -t -A -c "SELECT count(*) FROM target_table WHERE batch_id = ${prep_batch};")

    if [[ "${VISIBLE_AFTER_COMMIT}" -ne "${EXPECTED_TOTAL}" ]]; then
        echo "FAILED: После дофиксации ${prep_group} видно ${VISIBLE_AFTER_COMMIT} строк вместо ${EXPECTED_TOTAL}!"
        exit 1
    fi

    # Проверка 4: Откатываем любые «осиротевшие» подготовленные группы, застигнутые крашем в состоянии prepared
    ORPHAN_GROUPS=$(psql -t -A -c "SELECT DISTINCT gid FROM pg_atomic_group_members WHERE status = 'prepared';")
    for og in ${ORPHAN_GROUPS}; do
        echo "  -> Откат осиротевшей после краша группы: ${og}"
        psql -q -v ON_ERROR_STOP=1 -c "ROLLBACK GROUP '${og}';"
    done

    echo "  -> Цикл #${cycle} пройден успешно (0 битых батчей)."
done

# 5. Финальный аудит логов и инвариантов
echo ""
echo "=== Финальная проверка после ${CRASH_CYCLES} циклов Crash Recovery ==="
if grep -E "PANIC|TRAP|FailedAssertion|Segmentation fault" "${PGDATA}/postgres.log"; then
    echo "FAILED: В логе сервера обнаружены критические ошибки ядра!"
    exit 1
fi

psql -v ON_ERROR_STOP=1 <<EOF
SELECT
    count(DISTINCT batch_id) AS total_recovered_batches,
    count(*) AS total_recovered_rows,
    (SELECT count(*) FROM pg_atomic_group_members) AS remaining_members
FROM target_table;
EOF

echo "SUCCESS: Все ${CRASH_CYCLES} циклов аварийного восстановления пройдены без нарушений атомарности!"
