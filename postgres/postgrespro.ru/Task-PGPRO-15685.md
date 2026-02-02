


### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ps aux | grep bin/[p]ostgres
```


```bash
# Скрипт подготовки БД.
# ----------------------------------------------------------------------------------------------------------------------
export task=~ #/task/15685/
export upstream=origin/15685-ent-18-qa
export patch=./../patch/log.patch

mkdir -p ${task}
cd ${task} && (
      
  test -d pgpro || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git pgpro
  
  cd pgpro && ( 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout ${upstream}
    echo -e "\033[92m repo : $(git remote -v) \033[0m"
    echo -e "\033[92m commit : $(git rev-parse HEAD) \033[0m"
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
                                    
        
        ./bin/pg_ctl stop -D ./data
      )
      cd ..
#      make -s -C src/test installcheck
    )
  )
)

ss -xlp | grep .s.PGSQL.
cd -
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

export UTILS=~/repo/git.postgrespro.ru/qa/utils/
chmod a+x ${UTILS}/combinator.py
    
cat > ${UTILS}/extra.conf << EOF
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
    git clean -dfxq
    git reset --hard
    git checkout ${upstream}
  
    echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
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
      
    echo "install-world-bin ..."
    make -sj$(nproc) install-world-bin
    make -s -C src/test/modules/test_aio install
    make -s -C src/test/modules/test_tempbuffers install   
    
    make -s -C src/test check      
    make -s -C src/test/modules/test_aio check
    make -s -C src/test/modules/test_tempbuffers check
  
    LABEL=$(echo ${upstream} | sed -n 's/origin\///p')
    
    for i in $(seq 100); do
      IDATE=$(date +"%Y%m%d_%H%M%S_%3N")
           
      echo -e "\033[31mIteration ${i}\033[0m";
      echo "date: ${IDATE}"
    
      COMBINATOR=${UTILS}/${LABEL}/comb_${IDATE}
      mkdir -p ${COMBINATOR}
      mkdir -p ${COMBINATOR}/log
      
      # Makefile.global
  
      NO_TEMP_INSTALL=1 \
      TEMP_CONFIG=${UTILS}/extra.conf \
      EXTRA_REGRESS_OPTS="--launcher=${UTILS}/combinator.py" \
      COMBINATOR_HISTORY_DIR=${COMBINATOR} \
      make check > ${UTILS}/check_${IDATE}.log 2>&1;
        
      cp -f src/test/regress/log/* ${COMBINATOR}/log/
      
      sleep 3;
    done;
  )
)
```


```bash
coredumpctl list | grep 2025-02-02
```
