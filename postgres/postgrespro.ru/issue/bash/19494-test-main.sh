#!/usr/bin/env bash
set -euo pipefail

BIN="${BIN:-${install}/bin}"
DATA="${HOME}/sandbox/slonik/19494/data"
PORT=55432

rm -rf "${DATA}"
"${BIN}/initdb" -D "${DATA}" -U postgres --no-sync >/dev/null

# Маленький shared_buffers (16MB = 2048 буферов), чтобы гарантированно забить кеш
# и заставить GetVictimBuffer() постоянно вытеснять грязные страницы при расширении
"${BIN}/pg_ctl" -D "${DATA}" \
  -o "-p ${PORT} -k /tmp -c shared_buffers=16MB -c checkpoint_timeout=30min -c bgwriter_delay=10000ms" \
  -l "${DATA}/pg.log" -w start >/dev/null

cleanup() {
  "${BIN}/pg_ctl" -D "${DATA}" -m immediate stop >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "=== [1] Заполняем весь shared_buffers (16MB) грязными страницами ==="
"${BIN}/psql" -h /tmp -p "${PORT}" -U postgres -d postgres -v ON_ERROR_STOP=1 <<'SQL'
CREATE EXTENSION IF NOT EXISTS pg_buffercache;

-- Таблица больше размера shared_buffers (около 32 МБ)
CREATE TABLE filler (id int, pad text) WITH (autovacuum_enabled = false);
INSERT INTO filler SELECT g, repeat('x', 1000) FROM generate_series(1, 30000) g;

-- Проверяем, что буферный кеш забит на 100%
SELECT count(*) AS total_buffers,
       count(*) FILTER (WHERE isdirty) AS dirty_buffers
FROM pg_buffercache;
SQL

echo "=== [2] Массовое расширение постоянных таблиц (COPY / INSERT SELECT > 64 блоков) ==="
# Вставка большими пачками вызывает RelationGetBufferForTuple -> ExtendBufferedRelBy (до 64 блоков за раз),
# что переводит ExtendBufferedRelShared в режим BuildInHTRefCountEntry = true на забитом кеше
"${BIN}/psql" -h /tmp -p "${PORT}" -U postgres -d postgres -v ON_ERROR_STOP=1 <<'SQL'
CREATE TABLE target_bulk (id int, payload text) WITH (autovacuum_enabled = false);

-- Несколько волн массового расширения постоянной таблицы
INSERT INTO target_bulk SELECT g, repeat('A', 900) FROM generate_series(1, 50000) g;

-- Проверка целостности и чтения всех расширенных блоков (BufferGetBlockNumber cache)
SELECT count(*), min(id), max(id) FROM target_bulk;
SQL

echo "=== [3] Конкурентное расширение одной таблицы из 8 параллельных воркеров ==="
# Одновременное расширение проверяет ветки коллизий BufTableInsert (existing_id >= 0)
# и корректный возврат неиспользованных victim-буферов при extend_upto
"${BIN}/psql" -h /tmp -p "${PORT}" -U postgres -d postgres -v ON_ERROR_STOP=1 -qc \
  "CREATE TABLE target_concurrent (worker int, id int, payload text) WITH (autovacuum_enabled = false);"

for w in {1..8}; do
  "${BIN}/psql" -h /tmp -p "${PORT}" -U postgres -d postgres -v ON_ERROR_STOP=1 -qc \
    "INSERT INTO target_concurrent SELECT ${w}, g, repeat('B', 900) FROM generate_series(1, 15000) g;" &
done
wait

"${BIN}/psql" -h /tmp -p "${PORT}" -U postgres -d postgres -v ON_ERROR_STOP=1 <<'SQL'
SELECT count(*) AS total_rows FROM target_concurrent;
-- Принудительный сброс и проверка, что нет утечек пинов (AtEOXact_Buffers / CheckForBufferLeaks)
CHECKPOINT;
VACUUM FREEZE target_bulk;
VACUUM FREEZE target_concurrent;
SQL

echo "=== [4] Проверка логов на Assert / WARNING (buffer refcount leak) / PANIC ==="
if grep -E "TRAP|Assertion|buffer refcount leak|ERROR|FATAL|PANIC" "${DATA}/pg.log"; then
  echo "FAILED: Обнаружены ошибки в логе!" >&2
  exit 1
fi

echo "SUCCESS: Тест расширения при заполненном буферном кеше пройден!"
