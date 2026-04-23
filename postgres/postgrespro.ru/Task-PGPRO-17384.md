

#### Ent

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export repo=~/task/17384/ent-master  up=origin/17384-ent-master  port=5432
# export repo=~/task/17384/ent-master  up=7006ad32639ef1b4fcd3b51d2deb8be01cc6f472  port=5432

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

#### Test 1

Запускаем `Action 1` - непрерывное повторение регрессионного теста,
в то же самое (одновременно) время выполняем действии `Action 2` - 
при включенной опции (enable_background_freezer = on) закрываем 
в процессе background freezer его udp сокет.

```bash
# Action 1
export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"

    echo "sleep 10s ... "
    sleep 10
    
    test -n "$(coredumpctl --no-pager --since="3 hour ago" 2>/dev/null)" && exit 0;
    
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
# Action 3 (грязный хак - стек вызовов будет испорчен вторжением отладчика.)
# На action 2, ловим сегфолд, есть подозрение что файловый дескриптор меняет номер, утем это
export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    pid=$(pgrep -f "background freezer")
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
      fd=$(ls -l /proc/${pid}/fd/ | grep socket | sed -n 's/.* \([0-9]\+\) ->.*/\1/p')
      [[ -n "${fd}" && "${fd}" =~ ^[0-9]+$ ]] && (
        echo "$(date +"%Y-%m-%d, %H:%M:%S.%3N"), fd : ${fd}, pid : ${pid}" >> ~/17384.result
        gdb -p ${pid} -batch -ex "call (int) close((int)${fd})" -ex 'detach' \
        && echo "[Kill] Udp socket fd : ${fd} closed by pid : <${pid}>"
      ) || echo "[None] Udp socket"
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
# Action 4 (тоже грязный хак)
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


#### Test 2

Запускаем `Action 1` - непрерывное повторение регрессионного теста,
в то же самое (одновременно) время выполняем действии `Action 2` -
при включенной опции (enable_background_freezer = on) закрываем
в процессе background freezer его udp сокет.

```bash
# Action 1
export repo=~/task/17384/ent-master

cd ${repo}/build/install/ && (

  # Этап 1: Инициализация (создание таблиц)
  ./bin/pgbench -i postgres --fillfactor=10
  
  # Этап 2: Запуск теста
  # ./bin/pgbench -j$(nproc) -c 10 -t 50 -P 10 postgres
  ./bin/pgbench -j$(nproc) -c 10 -T 3600 -P 60 postgres
)
cd -  
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
# Action 2 (грязный хак - стек вызовов будет испорчен вторжением отладчика.)
export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    pid=$(pgrep -f "background freezer")
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
      fd=$(ls -l /proc/${pid}/fd/ | grep socket | sed -n 's/.* \([0-9]\+\) ->.*/\1/p')
      [[ -n "${fd}" && "${fd}" =~ ^[0-9]+$ ]] && (
        echo "$(date +"%Y-%m-%d, %H:%M:%S.%3N"), fd : ${fd}, pid : ${pid}" >> ~/17384.result
        gdb -p ${pid} -batch -ex "call (int) close((int)${fd})" -ex 'detach' \
        && echo "[Kill] Udp socket fd : ${fd} closed by pid : <${pid}>"
      ) || echo "[None] Udp socket"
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
Every 1.0s: ps aux | grep [p]ostgres:                                                                       fedora: Thu Apr 23 14:33:02 2026

jomikk     84431  0.1  0.2 447344 66604 ?        Ss   14:27   0:00 postgres: checkpointer
jomikk     84432  0.0  0.0 446368  7140 ?        Ss   14:27   0:00 postgres: background writer
jomikk     84434  0.0  0.0 446352 16364 ?        Ss   14:27   0:00 postgres: io worker 0
jomikk     84435  0.0  0.0 446200  6244 ?        Ss   14:27   0:00 postgres: io worker 1
jomikk     84436  0.0  0.0 446200  5652 ?        Ss   14:27   0:00 postgres: io worker 2
jomikk     84437  0.0  0.0 446200  9504 ?        Ss   14:27   0:00 postgres: walwriter
jomikk     84438  0.0  0.0 447788  8868 ?        Ss   14:27   0:00 postgres: autovacuum launcher
jomikk     84439  0.0  0.0 446552  6948 ?        Ss   14:27   0:00 postgres: cfs gc launcher
jomikk     84440  0.0  0.0 446776 24168 ?        Ss   14:27   0:00 postgres: background freezer
jomikk     84441  0.0  0.0 447772  8280 ?        Ss   14:27   0:00 postgres: logical replication launcher
jomikk     84442  0.0  0.0 451684  7156 ?        Ss   14:27   0:00 postgres: cfs-worker-0
jomikk     86816 54.3  0.1 452356 35940 ?        Rs   14:33   0:00 postgres: jomikk regression [local] SELECT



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

ls -l /proc/$(pgrep -f "background freezer")/fd/ | grep socket
# lrwx------ 1 jomikk jomikk 64 Feb 20 16:33 9 -> socket:[842745]

fd=$( ls -l /proc/$(pgrep -f "background freezer")/fd/ | grep socket | sed -n 's/.* \([0-9]\+\) ->.*/\1/p')

postmaster=$(ps -C postgres -o pid,cmd | grep /bin/postgres | sed -n 's/.* \([0-9]\+\).*/\1/p')

test -n "$(coredumpctl --no-pager --since="5 hour ago" 2>/dev/null)" && echo "None" || echo "Exists"

ps aux | grep  "[b]ackground freezer"
# jomikk     83023  0.0  0.0 445884  5060 ?        Ss   17:13   0:00 postgres: background freezer 

ss -u -a -p | grep 271786
# ESTAB  0      0                                         [::1]:48549                  [::1]:48549  users:(("postgres",pid=238926,fd=9),("postgres",pid=238925,fd=9)
```

####  Add info.

```bash
test -n "$(coredumpctl --no-pager --since="5 hour ago" 2>/dev/null)" && echo "Exists" || echo "None"

```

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





Спросить почему что и что разные 
What is interesting is that the kitchen is always small.
Что интересно, что кухня всегда маленькая


My son said:
It snowed at night

My son tell me that said:
It snowed last night.

#### Info 

```text
Все допустимые опции для -i (инициализация)
bash
# Только эти опции работают с -i:
./bin/pgbench -i postgres \
    --scale=10              # Масштаб (количество строк = scale * 100000)
    --fillfactor=10          # Fillfactor для таблиц
    --foreign-keys           # Создать внешние ключи
    --index-tablespace=NAME  # Табличное пространство для индексов
    --tablespace=NAME        # Табличное пространство для таблиц
    --partition-method=NAME  # Метод партицирования (range/hash)
    --partitions=NUM         # Количество партиций
    --unlogged-tables        # Создать UNLOGGED таблицы
Все допустимые опции для тестирования (без -i)
bash
# Эти опции работают БЕЗ -i:
./bin/pgbench -j$(nproc) -c 10 -t 5 -P 10 postgres \
    --client=10             # Количество клиентов (-c)
    --jobs=$(nproc)         # Потоков (-j)
    --transactions=5        # Транзакций на клиента (-t)
    --time=60               # Или время теста (-T)
    --progress=10           # Отчет каждые N секунд (-P)
    --report-latencies      # Показать задержки
    --rate=100              # Ограничение скорости
    --latency-limit=100     # Максимальная задержка
    --file=script.sql       # Пользовательский скрипт (-f)
    --builtin=NAME          # Встроенный скрипт (-b)
    --mode=prepared         # Режим запросов (simple/extended/prepared)
    --sampling-rate=0.01    # Частота семплирования логов
    --aggregate-interval=1  # Агрегация задержек
```
