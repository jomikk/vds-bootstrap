

#### Ent

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export repo=~/task/17384/ent-master2  up=origin/17384-ent-master  port=5432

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
    
  mkdir -p build
  cd build && (
    echo "configure ..."
    # ----------------------------------------------------------------------------------------------------------------
    # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -ggdb -Og" ./../configure \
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
      
  #        sed -i "s/^#\?unix_socket_directories = .*$/unix_socket_directories = '\/home\/jomikk\/task\/17234\/tmp'/" ${conf} 
  #         sed -i "s/^#\?enable_background_freezer = .*$/enable_background_freezer = on/" ${conf}               
  #        sed -i "s/^#\?shared_preload_libraries = .*$/shared_preload_libraries = 'pgpro_stats'/" ${conf}
      { 
        echo "enable_background_freezer = on"
      } >> ${conf}
  #        echo "postgresql.conf :"
  #        sed -n '/^unix_socket_directories/{=;p}' ${conf}
      sed -n '/^enable_background_freezer/{=;p}' ${conf}
  #        sed -n '/^shared_preload_libraries/{=;p}' ${conf}
  #        sed -n '/^pgpro_stats.max/{=;p}' ${conf}
  #        sed -n '/^pgpro_stats.trac/{=;p}' ${conf}          
                  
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


```bash
export repo=~/task/18189/ent

cd ${repo}/build/install/ && (
  ss -xlp | grep .s.PGSQL.
  export PGHOST=localhost  PGPORT=5432  PGUSER=jomikk  PGDATABASE=postgres
  echo "update orders set order_id = order_range where order_id > 10000;" | ./bin/pgbench -n -j$(nproc) -c 1 -t 5 -f - -P 10
  # Отслеживаем потребление памяти , просто смотри:
  # watch -n 1 "ps aux | grep [p]ostgres:"
)
cd -  
coredumpctl list | grep $(date +%Y-%m-%d)
```

#### Test

Запускаем `Action 1` - непрерывное повторение регрессионного теста,
в то же самое (одновременно) время выполняем действии `Action 2` - 
при включенной опции (enable_background_freezer = on) закрываем 
в процессе background freezer его udp сокет.

```bash
# Action 1
export repo=~/task/17384/ent-master2

cd ${repo}/build/ && (

  while true; do
    make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"

    echo "sleep 10s ... "
    sleep 10
    # touch ~/stop1
    test -f ~/stop1 && exit 0;
  done   
)
cd -  
rm ~/stop1
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```

```bash
# Action 2 (грязный хак - стек вызовов будет испорчен вторжением отладчика.)
export repo=~/task/17384/ent-master2

cd ${repo}/build/ && (

  while true; do
    pid=$(pgrep -f "background freezer")
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
      gdb -p $pid -batch -ex 'call (int) close((int)9)' -ex 'detach' \
      && echo "[Kill] Udp socket closed by <${pid}>"
    ) || echo "[None] Background freezer"
      
    echo "sleep 10s ... "
    sleep 10
    # touch ~/stop2
    test -f ~/stop2 && exit 0;
  done   
)
cd -  
rm ~/stop2
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
# Action 3 (тоже грязный хак)
export repo=~/task/17384/ent-master2

cd ${repo}/build/ && (

  while true; do
    pid=$(pgrep -f "background freezer")
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
      gdb -p $pid -batch -ex 'call (int)syscall(436, 9, 9, 0)' -ex 'detach' \
      && echo "[Kill] Udp socket closed by <${pid}>"
    ) || echo "[None] Background freezer"
      
    echo "sleep 10s ... "
    sleep 10
    # touch ~/stop2
    test -f ~/stop2 && exit 0;
  done   
)
cd -
rm ~/stop2
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
sudo dnf install bpftrace -y
```

```bash
# Action 4
export repo=~/task/17384/ent-master2

cd ${repo}/build/ && sudo -s (

  while true; do
    
    pid=$(pgrep -f "background freezer")
    [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (
      sudo bpftrace --unsafe ${notes}/close_fd9.bt ${pid} \
      && echo "[Kill] Udp socket closed by <${pid}>"
    ) || echo "[None] Background freezer"
      
    echo "sleep 10s ... "
    sleep 10
    
    # touch ~/stop2
    test -f ~/stop2 && exit 0;
  done
)
cd -
rm ~/stop2
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```




```text 
Every 1.0s: ps aux | grep [p]ostgres:                                                                   fedora: Wed Apr 22 12:23:29 2026
jomikk    188916  0.0  0.1 446440 43844 ?        Ss   12:21   0:00 postgres: io worker 0
jomikk    188917  0.0  0.0 446292 17032 ?        Ss   12:21   0:00 postgres: io worker 1
jomikk    188918  0.0  0.0 446292 12640 ?        Ss   12:21   0:00 postgres: io worker 2
jomikk    188919  0.8  0.4 448440 133456 ?       Ss   12:21   0:00 postgres: checkpointer
jomikk    188920  0.0  0.0 446292  7516 ?        Ss   12:21   0:00 postgres: background writer
jomikk    188991  0.1  0.0 446292  9920 ?        Ss   12:21   0:00 postgres: walwriter
jomikk    188992  0.0  0.0 447836  9388 ?        Ss   12:21   0:00 postgres: autovacuum launcher
jomikk    188993  0.0  0.0 446572  6904 ?        Ss   12:21   0:00 postgres: cfs gc launcher
jomikk    188995  0.0  0.0 448844  8920 ?        Ss   12:21   0:00 postgres: logical replication launcher
jomikk    188997  0.0  0.0 451808  7176 ?        Ss   12:21   0:00 postgres: cfs-worker-0
jomikk    191000  2.1  0.0 446436 17744 ?        Ss   12:22   0:00 postgres: background freezer
jomikk    191064 50.0  0.1 451460 36068 ?        Rs   12:22   0:00 postgres: jomikk regression [local] SELECT


Every 1.0s: ps aux | grep [p]ostgres:                                                                   fedora: Wed Apr 22 14:10:08 2026

jomikk    280373  0.5  0.4 448672 144520 ?       Ss   14:01   0:02 postgres: checkpointer
jomikk    280374  0.0  0.0 446372 10492 ?        Ss   14:01   0:00 postgres: background writer
jomikk    280376  0.0  0.1 446356 60412 ?        Ss   14:01   0:00 postgres: io worker 0
jomikk    280377  0.0  0.0 446204 14560 ?        Ss   14:01   0:00 postgres: io worker 2
jomikk    280378  0.0  0.0 446204 23452 ?        Ss   14:01   0:00 postgres: io worker 1
jomikk    280379  0.0  0.0 446204  9932 ?        Ss   14:01   0:00 postgres: walwriter
jomikk    280380  0.0  0.0 449840 10232 ?        Ss   14:01   0:00 postgres: autovacuum launcher
jomikk    280381  0.0  0.0 446556  7236 ?        Ss   14:01   0:00 postgres: cfs gc launcher
jomikk    280383  0.0  0.0 448800  9516 ?        Ss   14:01   0:00 postgres: logical replication launcher
jomikk    280384  0.0  0.0 451688  7228 ?        Ss   14:01   0:00 postgres: cfs-worker-0
jomikk    286439  0.5  0.0 447292 21780 ?        Ss   14:10   0:00 postgres: background freezer
jomikk    286547 98.0  0.1 457060 48680 ?        Rs   14:10   0:01 postgres: jomikk regression [local] SELECT


Every 1.0s: ps aux | grep [p]ostgres:                                                                   fedora: Wed Apr 22 16:11:11 2026

jomikk    389247  0.0  0.0 446296  8732 ?        Ss   16:11   0:00 postgres: io worker 0
jomikk    389248  0.0  0.0 446296  5528 ?        Ss   16:11   0:00 postgres: io worker 2
jomikk    389249  0.0  0.0 446296  5892 ?        Ss   16:11   0:00 postgres: io worker 1
jomikk    389250  0.2  0.1 446596 51536 ?        Ss   16:11   0:00 postgres: checkpointer
jomikk    389251  0.0  0.0 446296  6040 ?        Ss   16:11   0:00 postgres: background writer
jomikk    389569  0.0  0.0 446296  9464 ?        Ss   16:11   0:00 postgres: walwriter
jomikk    389571  0.0  0.0 447840  8788 ?        Ss   16:11   0:00 postgres: autovacuum launcher
jomikk    389572  0.0  0.0 446608  6976 ?        Ss   16:11   0:00 postgres: cfs gc launcher
jomikk    389573  1.2  0.0 446832 14936 ?        Ss   16:11   0:00 postgres: background freezer
jomikk    389574  0.0  0.0 447824  8168 ?        Ss   16:11   0:00 postgres: logical replication launcher
jomikk    389575  0.0  0.0 451740  7148 ?        Ss   16:11   0:00 postgres: cfs-worker-0
jomikk    389816 48.9  0.1 452600 33600 ?        Rs   16:11   0:00 postgres: jomikk regression [local] DROP TABLE

```



#### Other

```bash

ps -C postgres -o ppid,pid,cmd

export pid=($pgrep -f "background freezer")

sudo gdb -p ${pid} -batch -ex 'call (int) close((int)9)' -ex 'detach'

# Общая информация о памяти процесса
cat /proc/${pid}/status | grep -E "VmRSS|VmSize|VmPeak"

ls -l /proc/${pid}/fd/ | grep socket
# lrwx------ 1 jomikk jomikk 64 Feb 20 16:33 9 -> socket:[842745]

ps aux | grep  "[b]ackground freezer"
# jomikk     83023  0.0  0.0 445884  5060 ?        Ss   17:13   0:00 postgres: background freezer 

ss -u -a -p | grep 271786
# ESTAB  0      0                                         [::1]:48549                  [::1]:48549  users:(("postgres",pid=238926,fd=9),("postgres",pid=238925,fd=9)
```

####  Add info.

```bash
# Установить отладочные символы для postgres и всех библиотек (для Fedora 42)
sudo dnf debuginfo-install postgresql-server icu zlib-ng

# Или если у вас сборка Postgres Pro из исходников
# Нужно пересобрать с флагом CFLAGS='-ggdb -O0'


# Проверить, загрузились ли отладочные символы
# Запустите GDB на корку ещё раз:

coredumpctl gdb 238512
# Внутри GDB выполните:

(gdb) info sharedlibrary
# Если для libicuuc.so.76 написано No в колонке Symbols Read, значит, дебаг-инфо не подхватилась.
```

```bash
udp=$(lsof -p $(pgrep -f "background freezer") | grep "9u.*UDP" | sed -n 's/.*:\([0-9]*\)->.*/\1/p')

# Блокируем трафик ядром (это вызывает ошибки, но не крашит стек):
# Дропаем ВСЕ пакеты для этого порта (включая localhost)
sudo iptables -A OUTPUT -p udp --sport 54321 -j DROP
sudo iptables -A INPUT -p udp --dport 54321 -j DROP

# Разблокировать:
sudo iptables -D OUTPUT -p udp --sport 54321 -j DROP
sudo iptables -D INPUT -p udp --dport 54321 -j DROP
```





 





