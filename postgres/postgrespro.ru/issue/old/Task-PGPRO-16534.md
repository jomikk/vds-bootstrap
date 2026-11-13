


https://git.postgrespro.ru/pgpro-dev/postgrespro/-/tree/16534-ent-18


### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ps aux | grep bin/[p]ostgres
```


### Task

```text
$ git diff
diff --git a/src/backend/storage/smgr/smgr.c b/src/backend/storage/smgr/smgr.c
index c1a195f26fc..42029831a0f 100644
--- a/src/backend/storage/smgr/smgr.c
+++ b/src/backend/storage/smgr/smgr.c
@@ -901,6 +901,8 @@ smgrstartreadv(PgAioHandle *ioh,
                           SMgrRelation reln, ForkNumber forknum, BlockNumber blocknum,
                           void **buffers, BlockNumber nblocks)
 {
+       elog(DEBUG1, "test jomikk : 1 : smgrstartreadv %u, %u", nblocks, blocknum);
+
        HOLD_INTERRUPTS();
 
        if (reln->smgr_rlocator.backend != INVALID_PROC_NUMBER &&
@@ -908,9 +910,12 @@ smgrstartreadv(PgAioHandle *ioh,
        {
                smgrTempTableInfo tti = smgr_lookup_temptable_info(reln);
 
+               elog(DEBUG1, "test jomikk : 2 : smgrstartreadv %u, %u, %u", nblocks, blocknum, tti.tti_real_nblocks);
+
                while (nblocks > 0 &&
                           blocknum + nblocks - 1 >= tti.tti_real_nblocks)
                {
+                       elog(DEBUG1, "test jomikk : 3 : smgrstartreadv %u, %u, %u", nblocks, blocknum, tti.tti_real_nblocks);
                        MemSet(buffers[nblocks-1], 0, BLCKSZ);
                        nblocks--;
                }
$ git diff > ~/task/16534/log.patch
```


```bash
export upstream=origin/16534-ent-18
export repo=~/task/16534/pgpro

test -d ${repo} && (
  git -C ${repo} fetch origin
  echo
  echo "local:"
  git --no-pager -C ${repo} log -n 5 \
      --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  echo
  echo "upstream:"    
  git --no-pager -C ${repo} log ${upstream} -n 5 \
      --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso      
)
```


```bash
# Скрипт подготовки БД.
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16534/
export upstream=origin/16534-ent-18
#export upstream=origin/15685-ent-18-qa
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
    git apply --check ${patch} \
      && (git apply ${patch} && echo -e "\033[32m[Ok] git apply patch:\033[0m${patch}") \
      || echo -e "\033[31m[No] git apply patch:\033[0m${patch}"
    mkdir -p build
    cd build && (
      echo "configure ..."    
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure --with-io-uring --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
      echo "install-world-bin ..."
      make -sj$(nproc) install-world-bin
      make -s -C src/test/modules/test_aio install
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
    )
  )
)

ss -xlp | grep .s.PGSQL.
cd -
```
```sql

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
# Скрипт подготовки БД.
# ----------------------------------------------------------------------------------------------------------------------
mkdir -p ~/task/16534/

cd ~/task/16534/ && (
      
  test -d pgpro || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git pgpro
  
  cd pgpro && (
  
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout origin/16534-ent-18
  
    echo -e "\033[92m repo : $(git remote -v) \033[0m"
    echo -e "\033[92m commit : $(git rev-parse HEAD) \033[0m"
    
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    export PATCH=./../patch/log.patch
    git apply --check ${PATCH} \
      && (git apply ${PATCH} && echo -e "\033[32m[Ok] git apply patch:\033[0m${PATCH}") \
      || echo -e "\033[31m[No] git apply patch:\033[0m${PATCH}"
      
    mkdir -p build
   
    cd build && (
      echo "configure ..."    
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
      
      echo "install-world-bin ..."
      make -sj$(nproc) install-world-bin
      
      make -s -C src/test/modules/test_aio install    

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
        # Версия и список доступных fdw расширений в базе данных     
        ./bin/psql --pset=pager=off -d 'postgres' \
                                    -c "select pg_backend_pid(), version();"
#        ./bin/pg_ctl stop -D ./data
      )
      cd ..
      
      # Сделает все тесты которые по сути директории в src/test 
      # make -s -C src/test check
      
#      export LOG=install/data/postgresql.logfile
     
#      make -s -C src/test/postmaster installcheck 2>&1 | \
#        ts '[%Y-%m-%d %H:%M:%S]' && \
#        xargs -I {} echo -e "\e[1;36m[LOG: $(grep -c 'test jomikk : 1' ${LOG}), $(grep -c 'test jomikk : 2' ${LOG}), $(grep -c 'test jomikk : 3' ${LOG})]\e[0m {}"
#      make -s -C src/test/regress installcheck 2>&1 | \
#        ts '[%Y-%m-%d %H:%M:%S]' | \
#        xargs -I {} echo -e "\e[1;36m[LOG: $(grep -c 'test jomikk : 1' ${LOG}), $(grep -c 'test jomikk : 2' ${LOG}), $(grep -c 'test jomikk : 3' ${LOG})]\e[0m {}"
#      make -s -C src/test/authentication installcheck 2>&1 | \
#        ts '[%Y-%m-%d %H:%M:%S]' | \
#        xargs -I {} echo -e "\e[1;36m[LOG: $(grep -c 'test jomikk : 1' ${LOG}), $(grep -c 'test jomikk : 2' ${LOG}), $(grep -c 'test jomikk : 3' ${LOG})]\e[0m {}"
#      # make -s -C src/test installcheck 2>&1 | ts '[%Y-%m-%d %H:%M:%S]'
#      make -s -C src/test/modules/test_aio installcheck 2>&1 | \
#        ts '[%Y-%m-%d %H:%M:%S]' | \
#        xargs -I {} echo -e "\e[1;36m[LOG: $(grep -c 'test jomikk : 1' ${LOG}), $(grep -c 'test jomikk : 2' ${LOG}), $(grep -c 'test jomikk : 3' ${LOG})]\e[0m {}"
    )
  )
)

ss -xlp | grep .s.PGSQL.
cd -
```


```bash
cd ~/task/16534/pgpro/build/ && ( 
  export LOG=install/data/postgresql.logfile
 
  #  make -s -C src/test/postmaster installcheck 2>&1 | \
  #    ts "[%Y-%m-%d %H:%M:%S] add text [$(date)]"
  
  make -s -C src/test/regress installcheck 2>&1 | \
    while read line; do
      ts1=$(date '+[%Y-%m-%d %H:%M:%S]')
      ts2="\e[1;36m[LOG: $(grep -c 'test jomikk : 1' ${LOG}), $(grep -c 'test jomikk : 2' ${LOG}), $(grep -c 'test jomikk : 3' ${LOG})]\e[0m"
      echo -e "$ts1 with $ts2 - $line"
    done
)
  
cd -
```


```bash
cd ~/task/16534/pgpro/build/ && (  
#      make -s -C src/test/postmaster installcheck 2>&1 | ts '[%Y-%m-%d %H:%M:%S]'
      make -s -C src/test/regress installcheck 2>&1 | ts '[%Y-%m-%d %H:%M:%S]'
#      make -s -C src/test/authentication installcheck 2>&1 | ts '[%Y-%m-%d %H:%M:%S]'
      make -s -C src/test/modules/test_aio installcheck 2>&1 | ts '[%Y-%m-%d %H:%M:%S]'
)
cd -
```


```bash
cd ~/task/16534/pgpro/build/install/ && (  
while true; do
  export LOG=data/postgresql.logfile
  echo -e "\e[1;35mAnalyze by ${LOG}\e[0m" && \
  echo -e "\e[1;36mtest jomikk : 1 : $(grep -c 'test jomikk : 1' ${LOG})\e[0m" && \
  echo -e "\e[1;36mtest jomikk : 2 : $(grep -c 'test jomikk : 2' ${LOG})\e[0m" && \
  echo -e "\e[1;36mtest jomikk : 3 : $(grep -c 'test jomikk : 3' ${LOG})\e[0m"
  sleep 5
done
) 2>&1 | ts '[%Y-%m-%d %H:%M:%S]'
cd -
```



```bash
# start/restart
# ----------------------------------------------------------------------------------------------------------------------
cd ~/task/16534/pgpro/build/install/ && (

  export LOG=./data/postgresql.logfile
  export CONF=./data/postgresql.conf

  echo "Check options - postgresql.conf; $(date)"
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug5/" ${CONF}
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${CONF}
  sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${CONF}
  sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${CONF}
  # for io in 'worker' 'sync' 'io_uring'; do
  sed -i "s/^#\?io_method = .*$/io_method = io_uring/" ${CONF}
  sed -i "s/^#\?io_max_concurrency = .*$/io_max_concurrency = 4/" ${CONF}
  
  
  sed -n '/^log_min_messages/{=;p}' ${CONF}
  sed -n '/^log_min_error_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
  sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
  sed -n '/io_method/{=;p}' ${CONF}
  sed -n '/io_max_concurrency/{=;p}' ${CONF}
   
    
  
  ./bin/pg_ctl $(test -f ./data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./data -l ${LOG}
)
cd -
```

```bash
# stop
# ----------------------------------------------------------------------------------------------------------------------
cd ~/task/16534/pgpro/build/install/ && (

  pwd
  test -f ./data/postmaster.pid && ./bin/pg_ctl stop -D ./data
)
cd -
```



```bash
# stop
# ----------------------------------------------------------------------------------------------------------------------
cd ~/task/16534/pgpro/build/ && (

  make -s -C src/test/modules/test_aio install installcheck
)
cd -
```

```bash
ps aux | grep bin/[p]ostgres
```


```text
код тестов находится в ~/task/16534/pgpro/src/test/modules/test_aio/
запуск с дерева сборки ~/task/16534/pgpro/build/ т.е make -s -C src/test/modules/test_aio [check | installcheck]
результат запуска тестов в ~/task/16534/pgpro/build/src/test/modules/test_aio/tmp_check/log/001_aio_worker.log

check - ok

installcheck - err
2026-01-21 11:25:13.904 MSK [114322] DEBUG:  registering background worker "logical replication launcher"
2026-01-21 11:25:13.904 MSK [114322] DEBUG:  find_in_path: trying "/home/jomikk/task/16534/pgpro/build/install/lib/test_aio"
2026-01-21 11:25:13.904 MSK [114322] DEBUG:  find_in_path: trying "/home/jomikk/task/16534/pgpro/build/install/lib/test_aio.so"
2026-01-21 11:25:13.904 MSK [114322] FATAL:  could not access file "test_aio": No such file or directory

лечение, сделать перед installcheck установку модуля

make -s -C src/test/modules/test_aio install installcheck

```


### Valgrind

```bash
# compile
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16534/
export upstream=origin/16534-ent-18
#export upstream=origin/15685-ent-18-qa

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
 
    echo "configure ... "
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./configure --with-io-uring \
            --disable-cassert \
            --enable-debug --enable-tap-tests \
            --quiet \
            --prefix=$(pwd)/install
            # если поменять префикс на такой, .ci не отработает, это какая-то ерунда.
            # --prefix=$(pwd)/pgsql

    echo "world-bin ..."

    # Version 1
      make -sj$(nproc) install-world-bin
      make -s -C src/test/modules/test_aio install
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
        sed -i "s/^#\?io_method = .*$/io_method = io_uring/" ${CONF}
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
        # ./bin/pg_ctl stop -D ./data
      )
      grep VALGRINDERROR install/data/postgresql.logfile
    
    # Version 2
      # make -sj$(nproc)    
      # PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress
      # PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery
      # grep VALGRINDERROR ci_base/postmaster.log
  )
)
ss -xlp | grep .s.PGSQL.
cd -
```

--with-io-uring
sudo dnf install liburing-devel -y

### 3. Запуск с санитайзерами GCC


```bash
# На собранном /usr/bin/gcc недостает библиотек,, либо ссылок на библиотеки, собираем на /usr/bin/gcc-15

export task=~/task/16534/
export branch=origin/16534-ent-18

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
    git checkout ${branch}
  
    echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  
    export PATCH=./../patch/log.patch
    git apply --check ${PATCH} \
      && (git apply ${PATCH} && echo -e "\033[32m[Ok] git apply patch:\033[0m${PATCH}") \
      || echo -e "\033[31m[No] git apply patch:\033[0m${PATCH}"
   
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
      
    echo "world-bin ..."
    make -sj$(nproc)
#    make -s -k check;
    make -s -C src/test check
  
    LABEL=$(echo ${branch} | sed -n 's/origin\///p')
    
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
coredumpctl list | grep 2025-02-01
```


