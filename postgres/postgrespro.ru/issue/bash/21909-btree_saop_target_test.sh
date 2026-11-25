#!/usr/bin/env bash
set -euo pipefail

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
export PGDATABASE="${PGDATABASE:-postgres}"
PG_LOG="${PG_LOG:-${PGDATA:-./install/data}/postgresql.log}"

WORK_DIR=$(mktemp -d /tmp/btree_saop_target.XXXXXX)
trap 'rm -rf "${WORK_DIR}"' EXIT

LOG_START_LINE=0
[[ -f "${PG_LOG}" ]] && LOG_START_LINE=$(wc -l < "${PG_LOG}")

echo "=== 1. Подготовка таблицы и составного B-tree индекса ==="
psql -v ON_ERROR_STOP=1 -q <<'EOF'
DROP TABLE IF EXISTS btree_saop_test;
CREATE TABLE btree_saop_test (
    a int,
    b int,
    c text
);

INSERT INTO btree_saop_test
SELECT i % 50, i % 200, md5(i::text)
FROM generate_series(1, 500000) i;

INSERT INTO btree_saop_test VALUES
    (NULL, 10, 'z'),
    (10, NULL, 'z'),
    (NULL, NULL, NULL),
    (-2147483648, 2147483647, '');

CREATE INDEX idx_btree_saop ON btree_saop_test (a, b, c);
VACUUM ANALYZE btree_saop_test;
EOF

echo "=== 2. Проверка плана (должен использоваться настоящий Parallel Index Scan) ==="
PLAN_OUT=$(psql -t -A -c "
    SET max_parallel_workers_per_gather = 4;
    SET parallel_setup_cost = 0;
    SET parallel_tuple_cost = 0;
    SET min_parallel_index_scan_size = 0;
    SET enable_bitmapscan = off;
    SET enable_seqscan = off;
    SET enable_indexonlyscan = off;
    EXPLAIN (COSTS OFF)
    SELECT count(*) FROM btree_saop_test
    WHERE a = ANY(ARRAY(SELECT generate_series(0, 49)))
      AND b = ANY(ARRAY[2, 10, 50, 100, 199])
      AND c > '0';
")
echo "${PLAN_OUT}"

if ! grep -Eq "Parallel Index Scan" <<< "${PLAN_OUT}"; then
    echo "FAILED: Планировщик не выбрал Parallel Index Scan!" >&2
    exit 1
fi

echo ""
echo "=== 3. Сверка результатов: 0 workers vs 4 workers на граничных кейсах ==="
cat <<'EOF' > "${WORK_DIR}/edge_cases.sql"
-- Кейс 1: Несколько SAOP-массивов подряд + неравенство на 3-й колонке
SELECT count(*) FROM btree_saop_test
WHERE a = ANY(ARRAY(SELECT generate_series(0, 49)))
  AND b = ANY(ARRAY[2, 10, 50, 100, 199])
  AND c > '0';

-- Кейс 2: Обратный скан (Backward Scan) с несортированным массивом, дубликатами и NULL
SELECT count(*), sum(COALESCE(a, 0)::bigint + COALESCE(b, 0)::bigint) FROM (
    SELECT a, b FROM btree_saop_test
    WHERE a = ANY(ARRAY[49, 10, NULL, 10, 1, -5, -2147483648])
      AND b BETWEEN 10 AND 150
    ORDER BY a DESC, b DESC
) s;

-- Кейс 3: Большие массивы ключей (активная координация _bt_parallel_advance_array_keys)
SELECT count(*) FROM btree_saop_test
WHERE a = ANY(ARRAY(SELECT generate_series(-10, 100)))
  AND b = ANY(ARRAY(SELECT generate_series(0, 250, 3)));

-- Кейс 4: Пустой массив, одиночный элемент и значения полностью за границами индекса
SELECT count(*) FROM btree_saop_test WHERE a = ANY('{}'::int[]) AND b > 0;
SELECT count(*) FROM btree_saop_test WHERE a = ANY(ARRAY) AND b = ANY(ARRAY);
SELECT count(*) FROM btree_saop_test WHERE a = ANY(ARRAY[-999999, 999999]) AND b = ANY(ARRAY[-1, 999999]);
EOF

psql -q -t -A -c "SET max_parallel_workers_per_gather = 0;" -f "${WORK_DIR}/edge_cases.sql" > "${WORK_DIR}/seq.out"
psql -q -t -A -c "
    SET max_parallel_workers_per_gather = 4;
    SET parallel_setup_cost = 0;
    SET parallel_tuple_cost = 0;
    SET min_parallel_index_scan_size = 0;
    SET enable_bitmapscan = off;
    SET enable_seqscan = off;
    SET enable_indexonlyscan = off;
" -f "${WORK_DIR}/edge_cases.sql" > "${WORK_DIR}/par.out"

if ! diff -u "${WORK_DIR}/seq.out" "${WORK_DIR}/par.out"; then
    echo "FAILED: Расхождение результатов между последовательным и параллельным сканом!" >&2
    exit 1
fi
echo "OK: Все граничные запросы вернули идентичный результат."

echo ""
echo "=== 4. Конкурентный стресс-тест pgbench под ASan (30s) ==="
cat <<'EOF' > "${WORK_DIR}/pgbench_saop.sql"
\set k1 random(0, 49)
\set k2 random(0, 49)
\set k3 random(0, 49)
SET max_parallel_workers_per_gather = 4;
SET parallel_setup_cost = 0;
SET parallel_tuple_cost = 0;
SET min_parallel_index_scan_size = 0;
SET enable_bitmapscan = off;
SET enable_seqscan = off;
SET enable_indexonlyscan = off;

SELECT count(*) FROM btree_saop_test
WHERE a = ANY(ARRAY[:k1, :k2, :k3, :k1 + 50, -1])
  AND b = ANY(ARRAY(SELECT generate_series(1, 199, 2)))
  AND c < 'f';

SELECT a, b FROM btree_saop_test
WHERE a = ANY(ARRAY(SELECT generate_series(0, 49)))
  AND b = ANY(ARRAY[:k1, :k2, 100, 150])
ORDER BY a DESC, b DESC LIMIT 50;
EOF

pgbench -c 8 -j 4 -T 30 -n -f "${WORK_DIR}/pgbench_saop.sql"

psql -q -c "DROP TABLE IF EXISTS btree_saop_test;"

echo ""
echo "=== 5. Проверка логов сервера на срабатывание AddressSanitizer и Assert ==="
if [[ -f "${PG_LOG}" ]]; then
    if tail -n +"$((LOG_START_LINE + 1))" "${PG_LOG}" | grep -E "AddressSanitizer|ERROR:.*AddressSanitizer|TRAP:|FailedAssertion|PANIC|signal 6"; then
        echo "FAILED: Обнаружено срабатывание AddressSanitizer или падение сервера в ${PG_LOG}!" >&2
        exit 1
    fi
fi

echo "SUCCESS: Целевой тест параллельного B-tree сканирования (ScalarArrayOpExpr) под ASan пройден чисто!"
