#!/usr/bin/env bash
set -euo pipefail

BIN="${BIN:-${install}/bin}"
DATA="${HOME}/sandbox/slonik/19494/data"
PORT=55433

rm -rf "${DATA}"
"${BIN}/initdb" -D "${DATA}" -U postgres --no-sync >/dev/null
"${BIN}/pg_ctl" -D "${DATA}" \
  -o "-p ${PORT} -k /tmp -c shared_buffers=16MB -c checkpoint_timeout=30min -c bgwriter_delay=10000ms" \
  -l "${DATA}/pg.log" -w start >/dev/null

cleanup() {
  "${BIN}/pg_ctl" -D "${DATA}" -m immediate stop >/dev/null 2>&1 || true
}
trap cleanup EXIT

"${BIN}/psql" -h /tmp -p "${PORT}" -U postgres -d postgres -v ON_ERROR_STOP=1 <<'SQL'
-- 1. Создаём 10 отдельных таблиц для удержания >= 8 пинов в PrivateRefCountArray
DO $$
BEGIN
  FOR i IN 1..10 LOOP
    EXECUTE format('CREATE TABLE pin_hold_%s (id int, v text) WITH (autovacuum_enabled = false);', i);
    EXECUTE format('INSERT INTO pin_hold_%s VALUES (1, ''hold'');', i);
  END LOOP;
END $$;

-- 2. Забиваем весь shared_buffers (16MB) грязными страницами
CREATE TABLE filler (id int, pad text) WITH (autovacuum_enabled = false);
INSERT INTO filler SELECT g, repeat('x', 1000) FROM generate_series(1, 30000) g;

CREATE TABLE target_bulk (id int, payload text) WITH (autovacuum_enabled = false);

-- 3. В одной транзакции держим 10 закреплённых буферов (переполняя 8 слотов PrivateRefCountArray)
--    и одновременно выполняем массовое расширение постоянной таблицы
BEGIN;
DECLARE c1  NO SCROLL CURSOR FOR SELECT * FROM pin_hold_1;  FETCH 1 FROM c1;
DECLARE c2  NO SCROLL CURSOR FOR SELECT * FROM pin_hold_2;  FETCH 1 FROM c2;
DECLARE c3  NO SCROLL CURSOR FOR SELECT * FROM pin_hold_3;  FETCH 1 FROM c3;
DECLARE c4  NO SCROLL CURSOR FOR SELECT * FROM pin_hold_4;  FETCH 1 FROM c4;
DECLARE c5  NO SCROLL CURSOR FOR SELECT * FROM pin_hold_5;  FETCH 1 FROM c5;
DECLARE c6  NO SCROLL CURSOR FOR SELECT * FROM pin_hold_6;  FETCH 1 FROM c6;
DECLARE c7  NO SCROLL CURSOR FOR SELECT * FROM pin_hold_7;  FETCH 1 FROM c7;
DECLARE c8  NO SCROLL CURSOR FOR SELECT * FROM pin_hold_8;  FETCH 1 FROM c8;
DECLARE c9  NO SCROLL CURSOR FOR SELECT * FROM pin_hold_9;  FETCH 1 FROM c9;
DECLARE c10 NO SCROLL CURSOR FOR SELECT * FROM pin_hold_10; FETCH 1 FROM c10;

-- Все 8 слотов PrivateRefCountArray заняты, ReservedRefCountSlot == -1.
-- Запускаем bulk extension на забитом грязными буферами кеше:
INSERT INTO target_bulk SELECT g, repeat('Z', 900) FROM generate_series(1, 40000) g;

-- Проверяем, что удерживаемые буферы и их blockNum не пострадали
FETCH ALL FROM c1;
FETCH ALL FROM c8;
FETCH ALL FROM c10;
COMMIT;

-- 4. Проверяем целостность и AtEOXact_Buffers (отсутствие утечек пинов)
SELECT count(*) FROM target_bulk;
VACUUM FREEZE target_bulk;
SQL

if grep -E "TRAP|Assertion|buffer refcount leak|ERROR|FATAL|PANIC" "${DATA}/pg.log"; then
  echo "FAILED: Обнаружены ошибки в логе!" >&2
  exit 1
fi

echo "SUCCESS: Краевой тест (10 закреплённых буферов + bulk extension при полном кеше) пройден!"
