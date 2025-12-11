
### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ss -tulpn | grep :14886
```


```bash
export TASK=16208 \
       REPO=${PPG_GIT} LINK= \
       BUILD_TREE=${PPG_GIT}/build \
       CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
       CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
```

```bash
export TASK=16208 \
       REPO=~/Development/Repo/git.postgrespro.ru LINK=pgpro-dev/postgrespro \
       BUILD_TREE=${PPG_GIT}/build \
       CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
       CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
```

```bash
# PGPRO-16208-ent-master
# PGPRO-16208-ent-17

if [ "${TASK}" = "16208" ]; 
then
  make -se reset log configure2 do-all \
    BRANCH=PGPRO-16208-ent-master
else 
  echo; echo 'Err - env is not by task !!! '
fi
```


```bash
test "${TASK}" = "16208" && make -se do-install || echo 'Err - env is not by task !!! '
```

```bash
# contrib/pageinspect
test "${TASK}" = "16208" && make -se do-install EXT=contrib/pageinspect || echo 'Err - env is not by task !!! '
```


```bash
cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF


if [ "${TASK}" = "16208" ]; 
then
  make -se initdb start psql-f stop
else 
  echo; echo 'Err - env is not by task !!! '
fi
```


```sql
select version();

select pg_backend_pid();

drop table if exists test;

create table test(
    id serial primary key,
    dat_1 timestamp,
    dat_2 timestamp
) with (autovacuum_enabled = off);

-- Минимальный возраст транзакции xmin, при котором версию строки можно
-- замораживать, определяется параметром vacuum_freeze_min_age.
select current_setting('vacuum_freeze_min_age');
-- 50000000

ALTER SYSTEM SET vacuum_freeze_min_age = 50000;
SELECT pg_reload_conf();


insert into test(dat_1, dat_2)
     values (now(),current_timestamp );


--     1. Системные колонки (System Columns)
-- Каждая таблица имеет скрытые системные колонки:

-- Показать системные колонки для конкретной таблицы
select
    tableoid,   -- OID таблицы
    ctid,       -- Физическое расположение кортежа (page, tuple)
    xmin,          -- XID транзакции, создавшей кортеж
    xmax,          -- XID транзакции, удалившей кортеж (или 0)
    cmin,             -- Command ID внутри транзакции
    cmax,             -- Command ID для удаления
    *
from test;

-- Установите расширение если не установлено
CREATE EXTENSION IF NOT EXISTS pageinspect;

-- Посмотреть XID на уровне страницы
select
    lp as tuple_number,
    t_xmin as creating_xid,
    t_xmax as deleting_xid,
    t_ctid as current_ctid,
    -- Флаги
    t_infomask,
    (t_infomask & 256) != 0 as xmin_frozen,    -- HEAP_XMIN_FROZEN
    (t_infomask & 512) != 0 as xmin_committed, -- HEAP_XMIN_COMMITTED
    (t_infomask & 1024) != 0 as xmax_committed -- HEAP_XMAX_COMMITTED
from heap_page_items(get_raw_page('test', 0))  -- страница 0
;







-- 2. Расширенный вывод с человеко-читаемыми данными

-- XID + данные кортежа
SELECT
    xmin::text as creating_xid,
    xmax::text as deleting_xid,
     -- Проверка на замороженность
    (xmin = 2) as is_frozen,
    -- Преобразование в читаемый формат
    age(xmin) as xmin_age,
    --to_timestamp(xid_timestamp(xmin)) as created_at,
    ctid,
    *
FROM test
WHERE xmax = 0  -- только живые кортежи
-- ORDER BY xmin DESC
    LIMIT 10;


-- 3. Для всех таблиц в базе

-- Найти таблицы с самыми старыми XID
SELECT
    schemaname,
    tablename,
    -- Текущий возраст frozenxid
    age(relfrozenxid) as xid_age,
    current_setting('autovacuum_freeze_max_age')::numeric as autovacuum_freeze_max_age,
    -- Сколько осталось до принудительного autovacuum
    2000000000 - age(relfrozenxid) as transactions_until_wraparound,
    -- Процент до срабатывания autovacuum
    round(100.0 * age(relfrozenxid) /
          current_setting('autovacuum_freeze_max_age')::numeric, 2) as percent_to_vacuum
FROM pg_catalog.pg_tables t
         JOIN pg_class c ON c.relname = t.tablename AND c.relnamespace = (SELECT oid FROM pg_namespace WHERE nspname = t.schemaname)
WHERE age(relfrozenxid) > 0
ORDER BY age(relfrozenxid) DESC
;


-- 4. Использование pageinspect (расширение)

-- Установите расширение если не установлено
CREATE EXTENSION IF NOT EXISTS pageinspect;

-- Посмотреть XID на уровне страницы
SELECT
    lp as tuple_number,
    t_xmin as creating_xid,
    t_xmax as deleting_xid,
    t_ctid as current_ctid,
    -- Флаги
    (t_infomask & 256) != 0 as xmin_frozen,  -- HEAP_XMIN_FROZEN
    (t_infomask & 512) != 0 as xmin_committed, -- HEAP_XMIN_COMMITTED
    (t_infomask & 1024) != 0 as xmax_committed -- HEAP_XMAX_COMMITTED
FROM heap_page_items(get_raw_page('test', 0))  -- страница 0
    LIMIT 10;


-- 5. Мониторинг wraparound

-- Критические таблицы по XID возрасту
SELECT
    c.oid::regclass as table_name,
    age(c.relfrozenxid) as xid_age,
    -- Когда сработает autovacuum для предотвращения wraparound
    current_setting('autovacuum_freeze_max_age')::bigint - age(c.relfrozenxid) as remaining_xids,
    -- Размер таблицы
    pg_size_pretty(pg_total_relation_size(c.oid)) as total_size,
    -- Статус autovacuum
    c.reloptions as autovacuum_settings
FROM pg_class c
         JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE c.relkind = 'r'  -- только обычные таблицы
  AND n.nspname NOT IN ('pg_catalog', 'information_schema')
  AND age(c.relfrozenxid) > 0
ORDER BY age(c.relfrozenxid) DESC
    LIMIT 10;


-- 6. Поиск конкретных кортежей по XID

-- Найти все кортежи, созданные определенной транзакцией
SELECT xmin, ctid, *
FROM test
WHERE xmin = 786;  -- конкретный XID

-- Найти кортежи в определенном диапазоне XID
SELECT xmin, count(*) as tuple_count
FROM test
WHERE xmin BETWEEN 1000000 AND 2000000
GROUP BY xmin
ORDER BY tuple_count DESC;

-- 7. Проверка видимости кортежей

-- Какие кортежи видны текущей транзакции
SELECT
    xmin,
    xmax,
    CASE
        WHEN xmax = 0 THEN 'alive'
        WHEN xmax > 0 AND xmax < txid_current() THEN 'deleted'
        ELSE 'in progress'
        END as status,
    ctid,
    *
FROM test
         LIMIT 20;


-- 8. Текущие XID и их возраст

-- Текущая транзакция и её контекст
SELECT
    txid_current() as current_xid,
    txid_current_snapshot() as current_snapshot,
    -- Минимальный XID среди активных транзакций
    txid_snapshot_xmin(txid_current_snapshot()) as oldest_active_xid,
    -- Возраст текущей БД
    age(datfrozenxid) as database_xid_age
FROM pg_database
WHERE datname = current_database();
9. Автоматический мониторинг (для скриптов)
sql
-- Проверка на критический wraparound
WITH xid_info AS (
    SELECT
        c.oid::regclass as table_name,
        age(c.relfrozenxid) as xid_age,
        2000000000 - age(c.relfrozenxid) as remaining
    FROM pg_class c
    WHERE c.relkind = 'r'
)
SELECT
    table_name,
    xid_age,
    remaining,
    CASE
        WHEN remaining < 10000000 THEN 'CRITICAL'
        WHEN remaining < 50000000 THEN 'WARNING'
        ELSE 'OK'
        END as status
FROM xid_info
WHERE remaining < 100000000
ORDER BY remaining;
10. Для отладки и анализа
sql
-- Полная информация о кортежах
\x  -- Включить расширенный вывод

SELECT
    ctid,
    xmin,
    txid_status(xmin) as xmin_status,  -- требуется PostgreSQL 10+
    xmax,
    txid_status(xmax) as xmax_status,
    -- Проверка на замороженность
    CASE
        WHEN xmin = 2 THEN 'FROZEN'
        WHEN (xmin::text::xid) < 3 THEN 'SPECIAL'
        ELSE 'NORMAL'
        END as xmin_type,
    *
FROM test
WHERE ctid = '(0,1)'  -- конкретный кортеж
   OR xmin = txid_current();  -- созданные текущей транзакцией
Важные предупреждения:
XID 0-2 - специальные значения:

0 - InvalidTransactionId

1 - BootstrapTransactionId

2 - FrozenTransactionId (замороженные кортежи)

XID оборачиваются - после ~2 млрд транзакций

Только для суперпользователя - некоторые функции требуют прав

Расширение pageinspect - дает низкоуровневый доступ, но требует установки

```


```bash
ss -xlp | grep .s.PGSQL.
```

```bash
# Start
test "${TASK}" = "16208" && make -se start || echo 'Err - env is not by task !!! '
```

```bash
# Stop
test "${TASK}" = "16208" && make -se stop || echo 'Err - env is not by task !!! '
```


```bash
# SQL

cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

test "${TASK}" = "16208" && make -se psql-f || echo 'Err - env is not by task !!! '
```



### Пример #1

Вариант до применения переменных окруженя.
```bash
make -s tree-show \
  REPO=/home/jomikk/Development/Repo \
  LINK=git.postgrespro.ru/pgpro-dev/postgrespro \
  BUILD_TREE=/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build \
  BRANCH=PGPRO-16208-ent-master \
  CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
```

Вариант с контролем при применении переменных окруженя.
```bash
export TASK=16208 \
       REPO=${PPG_GIT} LINK= \
       BUILD_TREE=${PPG_GIT}/build \
       CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
       CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
```

```bash
if [ "${TASK}" = "16208" ]; 
then
  make -se tree-show \
    BRANCH=PGPRO-16208-ent-master  
else 
  echo; echo 'Err - env is not by task !!! '
fi
```




























