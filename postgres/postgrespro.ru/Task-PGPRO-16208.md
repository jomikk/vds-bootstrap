
### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ss -tulpn | grep :14886
```


### IDE

```bash
# PGPRO-16208-ent-master
# PGPRO-16208-ent-17

cd ~/pgpro && (
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout PGPRO-16208-ent-master
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  
  mkdir -p build
   
  cd build && (
    echo "pwd : $(pwd)"
    echo "configure ... "
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure \
      --enable-debug --enable-tap-tests --enable-nls --enable-cassert --enable-depend \
      --with-perl --with-python --with-tcl --with-gssapi --with-openssl --with-ldap --with-icu \
      --quiet \
      --prefix=$(pwd)/pgsql
    
    echo "install-world-bin ..."
    make -sj$(nproc) install-world-bin 
  
    cd pgsql && (
      echo "pwd : $(pwd)"

      ./bin/initdb -D ./data -k --no-locale

#     echo "Check options - postgresql.conf; $(date)" && \
#     sed -i "s/^#\?io_method = .*$/io_method = ${io}/" ./build/data/postgresql.conf && \
#     sed -n '/io_method/{=;p}' ./build/data/postgresql.conf && \
   
      ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
      ./bin/psql --pset=pager=off -d 'postgres' -c "select version();"
      ./bin/pg_ctl stop -D ./data
    )
  )
)

cd -
```

```text
Build by CLion.
1. Run CLion
2. File > Open and selected folder [build] into postgres
3. Then open window and need do action - Clean project (created background task - updating includes)
4. Tools > Makefile > Change Project root and selected folder [postgres] up one level. Yes done - navigate to code
5. Build > Build Project and wait compile project
6. Build > Build Install and wait install to folder set by configuration step, which definition by option --prefix.
```

USE_ASSERT_CHECKING 1
Define to 1 to build with assertion checks. (--enable-cassert)

```bash
# re-compile
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro && (
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  
  rm -rf build
  
  mkdir -p build
  
  cd build && (
    echo "pwd : $(pwd)"
    echo "configure ... "
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure \
      --disable-cassert \
      --enable-debug --enable-tap-tests --enable-nls --enable-depend \
      --with-perl --with-python --with-tcl --with-gssapi --with-openssl --with-ldap --with-icu \
      --quiet \
      --prefix=$(pwd)/pgsql
    
    echo "install-world-bin ..."
    make -sj$(nproc) install-world-bin 
  
    cd pgsql && (
      echo "pwd : $(pwd)"

      ./bin/initdb -D ./data -k --no-locale

#     echo "Check options - postgresql.conf; $(date)" && \
#     sed -i "s/^#\?io_method = .*$/io_method = ${io}/" ./build/data/postgresql.conf && \
#     sed -n '/io_method/{=;p}' ./build/data/postgresql.conf && \
   
      ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
      ./bin/psql --pset=pager=off -d 'postgres' -c "select version();"
      ./bin/pg_ctl stop -D ./data
    )
  )
)

cd -
```


```bash
# re-initdb
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro/build/pgsql && (

  test -f ./data/postmaster.pid && ./bin/pg_ctl stop -D ./data
  
  rm -rf data
  ls -la
  
  ./bin/initdb -D ./data -k --no-locale

  export LOG=./data/postgresql.logfile
  export CONF=./data/postgresql.conf

  echo "Check options - postgresql.conf; $(date)" && \
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${CONF}
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${CONF}
  sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${CONF}
  sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${CONF}
    
  sed -n '/^log_min_messages/{=;p}' ${CONF}
  sed -n '/^log_min_error_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
  
  ./bin/pg_ctl $(test -f ./data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./data -l ${LOG}
  ./bin/psql --pset=pager=off -d 'postgres' -c "select version();"
) 
cd -
```

```bash
# drop data
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro/build/pgsql && (
  test -f ./data/postmaster.pid && ./bin/pg_ctl stop -D ./data
  rm -rf data
  ls -la
) 
cd -
```

#### installcheck 

```bash
# check installcheck
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro && (
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
 
  cd build && (
  
    cd pgsql && (
      export LOG=./data/postgresql.logfile
      > ${LOG}
      ls -la ${LOG}
    )
    cd -
  
    echo "pwd : $(pwd)"
    echo "check installcheck ..."
    
    make -sj$(nproc) installcheck 
  )
)
cd -
```
```bash
# grep
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro/build/pgsql && (
  
  export LOG=./data/postgresql.logfile
  echo -e "\e[1;35mAnalyze by /data/postgresql.logfile\e[0m"
  echo -e "\e[1;36mfreeze_single_heap_page : $(grep -c 'freeze_single_heap_page' ${LOG})\e[0m"
  echo -e "\e[1;36mheap_page_prepare_for_xids_internal : $(grep -c 'heap_page_prepare_for_xids_internal' ${LOG})\e[0m"
)
cd -
```
```bash
cd ~/pgpro/build/pgsql && (
  echo -e "\e[2;34m"
  test -f ./data/postmaster.pid && ./bin/psql --pset=pager=off -d 'postgres' -c "select clock_timestamp() as clock, txid_current() as txid;"
  echo -e "\e[0m"
) 
cd -
```

#### installcheck loop

```bash
# check installcheck
# ----------------------------------------------------------------------------------------------------------------------
for i in $(seq 10); do
echo -e "\033[1;33mItem : ${i}\033[0m"
cd ~/pgpro && (
  
  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
 
  cd build && (
  
    cd pgsql && (
      export LOG=./data/postgresql.logfile
      > ${LOG}
      ls -la ${LOG}
    )
    cd -
  
    echo "pwd : $(pwd)"
#    echo "installcheck ..."
    {
      echo "installcheck : begin : $(date)"
      make -sj$(nproc) installcheck
      echo "-- end -------------------------------------------"
      echo
    } >> ~/installcheck.output
    
    cd pgsql && (
  
      export LOG=./data/postgresql.logfile
      echo -e "\e[1;35mAnalyze by /data/postgresql.logfile\e[0m"
      echo -e "\e[1;36mfreeze_single_heap_page : $(grep -c 'freeze_single_heap_page' ${LOG})\e[0m"
      echo -e "\e[1;36mheap_page_prepare_for_xids_internal : $(grep -c 'heap_page_prepare_for_xids_internal' ${LOG})\e[0m"
      
      echo -e "\e[2;34m"
      test -f ./data/postmaster.pid && ./bin/psql --pset=pager=off -d 'postgres' -c "select clock_timestamp() as clock, txid_current() as txid;"
      echo -e "\e[0m"
    )
    cd -     
  )
)
cd -
done;
```



```bash
# start/restart
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro/build/pgsql && (

  export LOG=./data/postgresql.logfile 
  export CONF=./data/postgresql.conf

  echo "Check options - postgresql.conf; $(date)" && \
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${CONF}
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${CONF}
  sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${CONF}
  sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${CONF}
    
  sed -n '/^log_min_messages/{=;p}' ${CONF}
  sed -n '/^log_min_error_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
  
  ./bin/pg_ctl $(test -f ./data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./data -l ${LOG}
) 
cd -
```


```bash
# stop
# ----------------------------------------------------------------------------------------------------------------------
cd ~/pgpro/build/pgsql && (
  test -f ./data/postmaster.pid && ./bin/pg_ctl stop -D ./data
)
cd -
```


```bash
cd ~/pgpro/build/pgsql && (
  test -f ./data/postmaster.pid && ./bin/psql --pset=pager=off -d 'postgres' -c "select * from page_header(get_raw_page('test', 0));;"
) 
cd -
```






```sql
-- Session #1

select pg_backend_pid(), version();


drop table if exists test;

create table if not exists test
(
    id int,
    -- Data by Now() it is datetime begin transaction
    ts_now timestamp,
    -- Data by clock_timestamp
    ts_clock timestamp
) with (autovacuum_enabled = off);

drop table if exists trash;

create table if not exists trash
(
    id int,
    -- Data by Now() it is datetime begin transaction
    ts_now timestamp,
    -- Data by clock_timestamp
    ts_clock timestamp
) with (autovacuum_enabled = off);

-- vacuum ;

select * from   test;

-- tr #1
-- Создаем в page=0 небольшой набор данных
begin;

insert into test(id, ts_now, ts_clock)
values (1,now(), clock_timestamp());

insert into test(id, ts_now, ts_clock)
values (2,now(), clock_timestamp());

insert into test(id, ts_now, ts_clock)
values (3,now(), clock_timestamp()),
       (4,now(), clock_timestamp());

commit;
-- ---------------------------------------------------------------------

-- tr #2
-- Т.к. ПГ перекомпилирован с патчем или вручную, подкрутим счетчик транзакций на мусорной табличке:

-- diff --git a/src/include/access/transam.h b/src/include/access/transam.h
-- index 9a39fd6f736..85dde89fc84 100644
-- --- a/src/include/access/transam.h
-- +++ b/src/include/access/transam.h
-- @@ -45,7 +45,7 @@
--  #define FrozenTransactionId                    UINT64CONST(2)
--  #define FirstNormalTransactionId       UINT64CONST(3)
--  #define MaxTransactionId                       UINT64CONST(0xFFFFFFFFFFFFFFFF)
-- -#define MaxShortTransactionId          ((TransactionId) 0x7FFFFFFF)
-- +#define MaxShortTransactionId          ((TransactionId) 0x7FFF)
--
--  /* First TransactionId after upgrade from 32bit xid */
--  #define FirstUpgradedTransactionId  ((TransactionId) 1 << 32)

select 0x7FFF as total, 0x7FFF - txid_current()+806 as diff;

do $$
begin
insert into trash(id, ts_now, ts_clock)
values (1,now(), clock_timestamp());
commit;

for i in 1..795 loop
            insert into trash(id, ts_now, ts_clock)
            values (2,now(), clock_timestamp());
commit;
end loop;

insert into trash(id, ts_now, ts_clock)
values (3,now(), clock_timestamp());
commit;
end
$$;

select txid_current();





```


```sql
-- Session #2
select pg_backend_pid();


create extension if not exists pageinspect;


select * from page_header(get_raw_page('test', 0));;

-- Посмотреть XID на уровне страницы
select
    lp as tuple_number,
    t_xmin as creating_xid,
    t_xmax as deleting_xid,
    t_ctid as current_ctid,
    -- Флаги
    t_infomask, --t_infomask::bit(16), 256::bit(9),
    (t_infomask & 256) != 0 as xmin_frozen,    -- HEAP_XMIN_FROZEN
    (t_infomask & 512) != 0 as xmin_committed, -- HEAP_XMIN_COMMITTED
    (t_infomask & 1024) != 0 as xmax_committed, -- HEAP_XMAX_COMMITTED
    tuple_data_split('test'::regclass, t_data, t_infomask, t_infomask2, t_bits, true)
from heap_page_items(get_raw_page('test', 100))



```


```sql


select version(), pg_backend_pid();


begin;

update test
set ts_now = now(),
    ts_clock = clock_timestamp()
where id = 1;

commit;

vacuum ;


select 0x7FFFFFFF,0x7FFF;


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




























