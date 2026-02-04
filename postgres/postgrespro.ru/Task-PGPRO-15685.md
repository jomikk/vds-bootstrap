


### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ps aux | grep bin/[p]ostgres
```

```bash
# Сброс отслеживаемых файлов к последнему коммиту:
git reset --hard   
# Удаление неотслеживаемых файлов и директорий:
git clean -dfxq
```


```bash
# Скрипт подготовки БД.
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/15685/
export upstream=origin/15685-ent-18-qa
#export upstream=d45fac335eead86da97447081c9cee2a37096a73
export patch=./../patch/log.patch

mkdir -p ${task}
cd ${task} && (
      
  test -d pgpro || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git pgpro
  
  cd pgpro && ( 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout ${upstream}
    echo -e "\033[92mRepo : $(git remote -v) \033[0m"
    echo -e "\033[92mCommit : $(git rev-parse HEAD) \033[0m"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
#    git apply --check ${patch} \
#      && (git apply ${patch} && echo -e "\033[32m[Ok] git apply patch:\033[0m${patch}") \
#      || echo -e "\033[31m[No] git apply patch:\033[0m${patch}"
    mkdir -p build
    cd build && (
      echo "configure ..."    
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
      echo "install-world-bin ..."
      make -sj$(nproc) install-world-bin
      make -s -C src/test/modules/test_aio install
      make -s -C src/test/modules/test_tempbuffers install
      cd install && (
        echo "pwd : $(pwd)"
        ./bin/initdb -D ./data -k --no-locale
 
        # Check options - postgresql.conf
        export LOG=./data/postgresql.logfile
        export CONF=./data/postgresql.conf
      
        echo "Check options - postgresql.conf; $(date)"
        sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${CONF}
        sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${CONF}
        sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${CONF}
        sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${CONF}
#        sed -i "s/^#\?io_method = .*$/io_method = io_uring/" ${CONF}
        sed -i "s/^#\?io_max_concurrency = .*$/io_max_concurrency = 4/" ${CONF}
  
        sed -n '/^log_min_messages/{=;p}' ${CONF}
        sed -n '/^log_min_error_statement/{=;p}' ${CONF}
        sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
        sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
        sed -n '/io_method/{=;p}' ${CONF}
        sed -n '/io_max_concurrency/{=;p}' ${CONF}
      
        ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
        ./bin/psql --pset=pager=off -d 'postgres' \
                                    -c "select pg_backend_pid(), version();"
                                    
        
#        ./bin/pg_ctl stop -D ./data
      )
      cd ..
#      make -s -C src/test installcheck
    )
  )
)

ss -xlp | grep .s.PGSQL.
cd -
```

```bash
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/15685/
export log=${task}/test_tempbuffers.log

cd ${task}/pgpro/build && (
  echo "Info - ~/task/15685/" >> ${log}
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso >> ${log}
  echo "----- :";
  counter=1
  while true; do 
    echo "$(date '+[%Y-%m-%d %H:%M:%S]') Test, item: ${counter}"
    make -s -C src/test/modules/test_tempbuffers installcheck 2>&1 ; result=$?
    {
      test $result -eq 0 \
        && echo "Ok : $(date), item : ${counter}" \
        || echo "Error : --------------------------------------- : $(date), item : ${counter}"
    } >> ${log}
    test $result -eq 0 || (
      {
        grep   'Failed process was running:' src/test/recovery/tmp_check/log/027_stream_regress_primary.log;
        sed -n '/^not ok [0-9][0-9]*/{p;q;}' src/test/recovery/tmp_check/regression.out;
        echo "----- : ---------------------------------------";
      } >> ${log}
    )
#    test $result -eq 0 || break
    ((counter++))
  done
)

```

```sql
~/task/15685/pgpro
select pg_backend_pid(), version();




create temp table test as select generate_series(0,500)::text;
ALTER TABLE test SET (parallel_workers = 0);
create index test_idx on test (generate_series);

select pg_backend_pid(), version();


drop table test;
create temp table test as select generate_series(0,5000)::text;
ALTER TABLE test SET (parallel_workers = 0);
create index test_idx on test (generate_series);

select pg_backend_pid(), version();


drop table test;
create temp table test as select generate_series(0,50000)::text;
ALTER TABLE test SET (parallel_workers = 0);
create index test_idx on test (generate_series);


select pg_backend_pid(), version();

drop table test;
create temp table test as select generate_series(0,500000)::text;
ALTER TABLE test SET (parallel_workers = 0);
create index test_idx on test (generate_series);




drop table if exists test;
create temp table test as select generate_series(0,500)::text;
ALTER TABLE test SET (parallel_workers = 4);
create index test_idx on test (generate_series);


drop table if exists test2;
create temp table test2 as select * from generate_series(0,500) as a, test;
ALTER TABLE test2 SET (parallel_workers = 3);
create index test_idx2 on test2 (a, generate_series);


drop table if exists test3;
create temp table test3 as select * from generate_series(0,500) as b, test2;
ALTER TABLE test3 SET (parallel_workers = 2);
create index test_idx3 on test3 (b, a, generate_series);

reindex index test_idx3;
reindex index test_idx2;

select * from test3;


SELECT pg_relation_filepath('test3');

SELECT
    pg_relation_filepath('test3') AS relative_path,
    current_setting('data_directory') || '/' ||
    pg_relation_filepath('test3') AS absolute_path;

create extension if not exists pageinspect;


select * from page_header(get_raw_page('test', 0));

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
from heap_page_items(get_raw_page('test', 1));




```

```bash
# pgbench -p 5432 -U jomikk -i testdb
cd ~/pgpro/install/ && (

cat > custom_script.sql << EOF
\set schema_id random(1, 1000)
\set table_id random(1, 10000)
\set column_id random(1, 100)
\set index_id random(1, 5000)
\set view_id random(1, 2000)

-- Случайный выбор действия: 1-создание, 2-удаление, 3-изменение
\set action random(1, 3)

-- BEGIN транзакция для создания/удаления объектов
BEGIN;

-- Действие 1: Создание объектов
SELECT CASE WHEN :action = 1 THEN
    -- Создание временной таблицы
    format('CREATE TABLE IF NOT EXISTS temp_table_%s (id serial, data text)', :table_id)::text
WHEN :action = 2 THEN
    -- Удаление таблицы (если существует)
    format('DROP TABLE IF EXISTS temp_table_%s', :table_id)::text
ELSE
    -- Изменение таблицы (добавление столбца)
    format('ALTER TABLE IF EXISTS temp_table_%s ADD COLUMN IF NOT EXISTS col_%s integer', 
           :table_id, :column_id)::text
END AS sql_command
\gset

-- Выполнение сгенерированной команды
:sql_command;

COMMIT;
EOF


  ./bin/pgbench -p 5432 -T 1000 -f custom_script.sql postgres

)

```



### 3. Запуск с санитайзерами GCC

```bash
# На собранном /usr/bin/gcc недостает библиотек,, либо ссылок на библиотеки, собираем на /usr/bin/gcc-15
export task=~/task/15685/
export upstream=origin/15685-ent-18-qa

export utils=~/repo/git.postgrespro.ru/qa/utils/
chmod a+x ${utils}/combinator.py
    
cat > ${utils}/extra.conf << EOF
fsync = off
client_min_messages = log
log_min_messages = notice
log_min_error_statement = log
log_connections = on
log_disconnections = on
log_line_prefix = '%m|%u|%d|%c|'
log_statement = 'all'
log_autovacuum_min_duration = 0
EOF

mkdir -p ${task}
cd ${task} && (
  test -d pgpro || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git pgpro
  cd pgpro && (
    git fetch --all
    git reset --hard   
    git clean -dfxq
    git checkout ${upstream}
    git rev-parse HEAD
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  
#    export PATCH=./../patch/log.patch
#    git apply --check ${PATCH} \
#      && (git apply ${PATCH} && echo -e "\033[32m[Ok] git apply patch:\033[0m${PATCH}") \
#      || echo -e "\033[31m[No] git apply patch:\033[0m${PATCH}"
   
    export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0

    echo "configure ... "
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" \
    CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=nonnull-attribute -fstack-protector" \
    LDFLAGS="-fsanitize=address -fsanitize=undefined -static-libasan"  \
    ./configure \
            --disable-cassert \
            --enable-debug --enable-tap-tests \
            --quiet \
            --prefix=$(pwd)/install
            # если поменять префикс на такой, .ci не отработает, это какая-то ерунда.
            # --prefix=$(pwd)/pgsql
      
    echo "install ..."
    make -sj$(nproc) install-world-bin
    make -s -C src/test/modules/test_aio install
    make -s -C src/test/modules/test_tempbuffers install   
    
    make -s -C src/test check      
#    make -s -C src/test/modules/test_aio check
#    make -s -C src/test/modules/test_tempbuffers check
  
    label=$(echo ${upstream} | sed -n 's/origin\///p')
    
    for i in $(seq 1000); do
      id=$(date +"%Y%m%d_%H%M%S_%3N")

      echo -e "Iteration ${i}, date: ${id}"
    
      combinator=${utils}/${label}/comb_${id}
      mkdir -p ${combinator}, ${combinator}/log
      
      # Makefile.global
      NO_TEMP_INSTALL=1 \
      TEMP_CONFIG=${utils}/extra.conf \
      EXTRA_REGRESS_OPTS="--launcher=${utils}/combinator.py" \
      COMBINATOR_HISTORY_DIR=${combinator} \
      make -C src/test check > ${utils}/check_${id}.log 2>&1;
        
      cp -f src/test/regress/log/* ${combinator}/log/
      
      sleep 3;
    done;
  )
)
ss -xlp | grep .s.PGSQL.
cd -
```


```bash
coredumpctl list | grep 2025-02-03
```



###  Тест с oracle_fdw

```bash
# Когда установлен sshpass, чтобы не вводить пароль
# Требуется повторять команду после перезагрузки хоста.
sshpass -p 'TestPass1'  ssh -Nf -L 1521:localhost:1521 -p 25069 test@tstfrm5.l.postgrespro.ru
```
```bash
# Найти работающий туннель, закрыть используя: kill -9 <pid>
ps aux | grep [1]521
```


```bash
# Запускаем sql клиент с предварительным соединением as sysdba:
sqlplus SYS/123456@localhost:1521/FREE as sysdba
```
```sql
-- Найдите процессы, потребляющие много PGA
SELECT s.sid, s.serial#, s.username, s.program, p.PGA_ALLOC_MEM/1024/1024 AS PGA_MB
FROM v$session s JOIN v$process p ON s.paddr = p.addr
ORDER BY p.PGA_ALLOC_MEM DESC;

-- Лимиты PGA
SELECT name, value/1024/1024/1024 AS GB FROM v$parameter WHERE name LIKE '%pga%';

-- Убить проблемные сессии
ALTER SYSTEM KILL SESSION 'sid,serial#' IMMEDIATE;
```

### Guid
```bash
cat /proc/sys/kernel/random/uuid
```


```bash
# Link 3a8cda16-2570-4e70-b5f2-9ba2b0cbf656
# Скрипт подготовки БД с доступными расширениями fdw, при условии что все необходимые клиенты установлены.
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/15685/
export upstream=origin/15685-ent-18-qa

mkdir -p ${task}
cd ${task} && (
      
  test -d pgpro || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git pgpro
  test -d oracle_fdw ||git clone git@git.postgrespro.ru:pgpro-pkg/oracle_fdw.git oracle_fdw
  
  cd pgpro && (
  
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout ${upstream}
  
    echo -e "\033[92m repo : $(git remote -v) \033[0m"
    echo -e "\033[92m commit : $(git rev-parse HEAD) \033[0m"
    
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    git -C ../oracle_fdw fetch --all
    git -C ../oracle_fdw clean -dfxq
    git -C ../oracle_fdw reset --hard
    git -C ../oracle_fdw checkout master
    
    echo -e "\033[92m repo : $(git -C ../oracle_fdw remote -v) \033[0m"
    echo -e "\033[92m commit : $(git -C ../oracle_fdw rev-parse HEAD) \033[0m"
    
    git -C ../oracle_fdw --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    # Запуск make в репозитории проекта oracle_fdw, это загрузит версию для сборки 
    make -s -C ../oracle_fdw
    
    # Копирование версии для сборки в дерево исходного кода ПГ
    mkdir -p contrib/oracle_fdw
    cp -rp ../oracle_fdw/oracle_fdw/* contrib/oracle_fdw/
    
    # Установка путей к клиенту oracle (необходимо для сборки расширения)
    export PATH=/usr/lib/oracle/19.29/client64/bin:$PATH
    export ORACLE_HOME=/usr/lib/oracle/19.29/client64
    export TNS_ADMIN=$ORACLE_HOME/lib/network/admin    
      
    mkdir -p build
   
    cd build && (
      echo "pwd : $(pwd)"
      echo "configure ... "    
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
      
      echo "install-world-bin ..."
      make -sj$(nproc) install-world-bin

      echo "../contrib/oracle_fdw install ..."
      # сборка расширения oracle_fdw      
      make -s -C ../contrib/oracle_fdw install PG_CONFIG=$(pwd)/install/bin/pg_config

      cd install && (
        echo "pwd : $(pwd)"

        ./bin/initdb -D ./data -k --no-locale
 
        # Check options - postgresql.conf
        export LOG=./data/postgresql.logfile
        export CONF=./data/postgresql.conf
      
        echo "Check options - postgresql.conf; $(date)"
        sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${CONF}
        sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${CONF}
        sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${CONF}
        sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${CONF}
#        sed -i "s/^#\?io_method = .*$/io_method = io_uring/" ${CONF}
        sed -i "s/^#\?io_max_concurrency = .*$/io_max_concurrency = 4/" ${CONF}
  
        sed -n '/^log_min_messages/{=;p}' ${CONF}
        sed -n '/^log_min_error_statement/{=;p}' ${CONF}
        sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
        sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
        sed -n '/io_method/{=;p}' ${CONF}
        sed -n '/io_max_concurrency/{=;p}' ${CONF}
      
        ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
        ./bin/psql --pset=pager=off -d 'postgres' \
                                    -c "select pg_backend_pid(), version();select * from pg_available_extensions where name like '%fdw';"
      
#        ./bin/pg_ctl stop -D ./data
      )
    )
  )
)

cd -
```

#### Oracle

```sql
-- В Oracle 23c появилась поддержка IF EXISTS
drop table if exists oratab;

create table oratab (id int);
insert into oratab(ID) select LEVEL AS generated_number from dual connect by LEVEL <= 500010;
commit;

-- Проверяем количество после изменений из ПГ
select count(*) from oratab;

```

#### Postgres

```sql
select pg_backend_pid(), version();


-- Показать все доступные расширения в базе данных
select * from pg_available_extensions;

create extension if not exists oracle_fdw;

-- Показать все установленные расширения в базе данных
select * from pg_extension;

-- Server by oracle_fdw ----------------------------------------------------------------------------------------
drop server if exists oradb cascade;

-- postgres/postgrespro.ru/_podman.md
create server oradb foreign data wrapper oracle_fdw options (dbserver 'conn1');
grant usage on foreign server oradb to jomikk;
create user mapping for jomikk server oradb options (user 'C##FDW', password '123456');

drop foreign table if exists fdw_oratab;
create foreign table fdw_oratab(id int) server oradb options (schema 'C##FDW', table 'ORATAB');

-- Data ---------------------------------------------------------------------------------------------------------------

-- PostgreSQL: Генератор 1000 строк
insert into fdw_oratab (id) select g.id from generate_series(1, 1000) as g(id);

select count(*) from fdw_oratab;

drop table if exists test;
create temp table test as select * from fdw_oratab;
ALTER TABLE test SET (parallel_workers = 0);
create index test_idx on test (id);

drop table if exists test2;
create temp table test2 as select * from generate_series(0,500) as a, test;
ALTER TABLE test2 SET (parallel_workers = 3);
create index test_idx2 on test2 (a, generate_series);


drop table if exists test3;
create temp table test3 as select * from generate_series(0,500) as b, test2;
ALTER TABLE test3 SET (parallel_workers = 2);
create index test_idx3 on test3 (b, a, generate_series);

reindex index test_idx3;
reindex index test_idx2;

select * from test3;


select pg_relation_filepath('test'), pg_relation_filepath('test2'), pg_relation_filepath('test3');

select
    pg_relation_filepath('test3') AS relative_path,
    current_setting('data_directory') || '/' || pg_relation_filepath('test3') AS absolute_path;


create extension if not exists pageinspect;


select * from page_header(get_raw_page('test', 0));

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
    tuple_data_split('test3'::regclass, t_data, t_infomask, t_infomask2, t_bits, true)
from heap_page_items(get_raw_page('test3', 1000));


update test3 set a=1 where b=2;


```




```bash
# stop
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/15685/

cd ${task}/pgpro/build/install/ && 
(
  test -f ./data/postmaster.pid && ./bin/pg_ctl stop -D ./data
)
cd -
```







## By PGPRO-14014

```sql
-- https://jira.postgrespro.ru/browse/PGPRO-14014
-- Собрано postgres/postgrespro.ru/Task-PGPRO-15685.md, Link 3a8cda16-2570-4e70-b5f2-9ba2b0cbf656


-- session 1 :
select pg_backend_pid(), version();

drop table if exists test;
create temp table test (id int);
insert into test select generate_series(1, 1000);


-- Находим pg_temp_N, где N - номер бэкенда
select schemaname, tablename, tableowner, tablespace from pg_tables where tablename = 'test';

-- session 2 : ---------------------------------------------------------------------------------------------------- -->
-- select pg_backend_pid(), version();
-- drop table pg_temp_1.test;

select schemaname, tablename, tableowner, tablespace from pg_tables where tablename = 'test';

-- session 1:
create temp table test (id int);
-- [42P07] ERROR: relation "test" already exists

drop table if exists test;
-- [XX000] ERROR: tuple concurrently deleted


-- session 2 : ---------------------------------------------------------------------------------------------------- -->
-- commit;

drop table if exists test;
-- [XX000] ERROR: could not open relation with OID 16386

-- session 2 : ---------------------------------------------------------------------------------------------------- -->
-- create temp table test (id int);
-- Ok
```






