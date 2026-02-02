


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
export task=~/task/15685/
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
                                    
        
#        ./bin/pg_ctl stop -D ./data
      )
      cd ..
      make -s -C src/test installcheck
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




