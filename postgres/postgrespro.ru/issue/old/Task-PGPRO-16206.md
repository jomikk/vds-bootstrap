

#### Ent

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export repo=~/task/18189/ent  up=origin/18189-ent-master  port=5432 patch=~/task/17384/patch/test-v1.patch

mkdir -p ${repo} 
cd ${repo} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
    kill -9 $pid \
    && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}"
  ) || echo "[None] <pid> by socket .s.PGSQL.${port}"

  echo "PWD : $(pwd)"
  # (ls -A ./false 1>/dev/null 2>&1) - проверка на директории которой не существует.
  (ls -A . 1>/dev/null 2>&1) && \
    (test -z "$(ls -A . )" && (git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git . ))
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${up} && echo -e "[Ok] git checkout -f ${up}"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
   
  git apply --check ${patch} \
      && (git apply  ${patch} && echo "[Ok] git apply patch: ${patch}" ) || echo "[No] git apply patch: ${patch}"
    
  mkdir -p build
  cd build && (
    echo "configure ..."
    # ----------------------------------------------------------------------------------------------------------------
    # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
      --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
      --prefix=$(pwd)/install --with-pgport=${port} \
      --quiet
    # ----------------------------------------------------------------------------------------------------------------
    # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
    # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
    #   --enable-debug --enable-tap-tests --enable-cassert \
    #   --without-readline --without-zlib --without-icu \
    #   --prefix=$(pwd)/install --with-pgport=${port} \
    #   --quiet
    
    echo "install ..."
    make -sj$(nproc) install-world-bin
    make -sj$(nproc) -C src/test/modules/injection_points install
    # make -sj$(nproc) -C contrib/partition_key_as_fraction install
    
    cd install && (
      test -d ./data || ./bin/initdb -D ./data -k
      
      export log=./data/postgresql.logfile
      export conf=./data/postgresql.conf

      ./bin/pg_ctl start -D ./data -l ${log}
      ./bin/psql --pset=pager=off \
                 -d "postgres" \
                 -c "select pg_backend_pid(), version();"
      # Не останавливаем для проведения installcheck
      # ./bin/pg_ctl stop -D ./data
    )
    cd ..
    echo "installcheck .. "
    make -s -C contrib/pgpro_gbtree installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
  ) 
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
export repo=~/task/16206/ent-17 

item=0
cd ${repo}/build/ && (
  while true; do
    item=$((item + 1))
    echo "date test: $(date +%Y-%m-%d), item : ${item}"
    make -s -C contrib/pgpro_gbtree installcheck PG_TEST_NOCLEAN=1
    echo "sleep 10s ... "
    sleep 10
    # touch ~/stop
    test -f ~/stop && exit 0;
  done   
)
cd -  
rm ~/stop
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```

```bash
export repo=~/task/18189/ent

cd ${repo}/build/install/ && (
  export log=./data/postgresql.logfile
  ./bin/pg_ctl restart -D ./data -l ${log}
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```

#### Test 1

```sql
select pg_backend_pid() as pid, version();


-- set test.rows = 7_000_000;
-- set test.rows = 14_000_000;
set test.rows = 14_000;

create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders (
    order_id int,
    order_range int,
    constraint orders_pk primary key(order_range)
) partition by range(order_range);

create table p1 partition of orders for values from (1) to (1_000_000);
create table p2 partition of orders for values from (1_000_000) to (10_000_000);
create table p3 partition of orders for values from (10_000_000) to (100_000_000);
create table p4 partition of orders for values from (100_000_000) to (1_000_000_000);

insert into orders(order_id, order_range)
select g.item, g.item
from  generate_series(1, current_setting('test.rows', true)::int) g(item);

-- Action 1
create unique index orders_gidx on orders using gbtree (order_id);

```

```bash
export repo=~/task/18189/ent

cd ${repo}/build/install/ && (
  ss -xlp | grep .s.PGSQL.
  export PGHOST=localhost  PGPORT=5432  PGUSER=jomikk  PGDATABASE=postgres
  echo "update orders set order_id = order_range where order_id > 10000;" | ./bin/pgbench -n -j$(nproc) -c 10 -t 5 -f - -P 10
  # Отслеживаем потребление памяти , просто смотри:
  # watch -n 1 "ps aux | grep [p]ostgres:"
)
cd -  
coredumpctl list | grep $(date +%Y-%m-%d)
```




