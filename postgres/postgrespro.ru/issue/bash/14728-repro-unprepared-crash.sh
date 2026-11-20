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
export PGPORT=55440
export PGDATA="/tmp/pg_repro_unprepared_data"
export PGDATABASE="postgres"

rm -rf "${PGDATA}"
mkdir -p "${PGDATA}"

# 2. Инициализация и запуск временного кластера
initdb -D "${PGDATA}" -A trust --no-locale --encoding=UTF8 >/dev/null

cat <<EOF >> "${PGDATA}/postgresql.conf"
port = ${PGPORT}
unix_socket_directories = '${PGHOST}'
max_prepared_transactions = 10
enable_tx_groups = true
EOF

pg_ctl -D "${PGDATA}" -l "${PGDATA}/postgres.log" start >/dev/null
trap 'pg_ctl -D "${PGDATA}" stop -m immediate >/dev/null 2>&1 || true; rm -rf "${PGDATA}"' EXIT

psql -q -v ON_ERROR_STOP=1 -c "CREATE TABLE test_tab (id INT);"

# 3. Запускаем транзакцию в группе в фоне и удерживаем её открытой (БЕЗ PREPARE)
psql -q -v ON_ERROR_STOP=1 <<EOF &
BEGIN TRANSACTION IN GROUP 'g_unprepared_crash';
INSERT INTO test_tab VALUES (999);
SELECT pg_sleep(60);
EOF
WORKER_PID=$!

# Ждем 1 секунду, чтобы транзакция точно стартовала, и делаем CHECKPOINT для записи .signal файла
sleep 1
psql -q -v ON_ERROR_STOP=1 -c "CHECKPOINT;"

echo "=== Состояние до краша ==="
psql -c "SELECT * FROM pg_atomic_group_members WHERE gid = 'g_unprepared_crash';"
echo "Файлы в pg_twophase до краша:"
ls -la "${PGDATA}/pg_twophase"

# 4. Жестко роняем сервер и перезапускаем его
echo ""
echo "=== Выполняем pg_ctl stop -m immediate и перезапуск ==="
pg_ctl -D "${PGDATA}" stop -m immediate >/dev/null
wait "${WORKER_PID}" 2>/dev/null || true

pg_ctl -D "${PGDATA}" -l "${PGDATA}/postgres.log" start >/dev/null

# 5. Проверяем, очистился ли not_prepared участник после восстановления из WAL
echo ""
echo "=== Состояние ПОСЛЕ Crash Recovery ==="
psql -c "SELECT * FROM pg_atomic_group_members WHERE gid = 'g_unprepared_crash';"
echo "Файлы в pg_twophase после рестарта:"
ls -la "${PGDATA}/pg_twophase"

LEAKED=$(psql -t -A -c "SELECT count(*) FROM pg_atomic_group_members WHERE gid = 'g_unprepared_crash';")

if [[ "${LEAKED}" -ne 0 ]]; then
    echo ""
    echo "BUG REPRODUCED: После Crash Recovery в pg_atomic_group_members осталось ${LEAKED} зависших записей (status=not_prepared)!"
    echo "Попытка повторно использовать имя группы 'g_unprepared_crash':"
    psql -c "
        BEGIN TRANSACTION IN GROUP 'g_unprepared_crash';
        INSERT INTO test_tab VALUES (1000);
        PREPARE TRANSACTION IN GROUP;
        COMMIT GROUP IN 'g_unprepared_crash';
    " || true
    exit 1
else
    echo ""
    echo "SUCCESS: Зависших участников не обнаружено, группа полностью очищена при рестарте!"
fi
