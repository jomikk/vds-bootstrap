In Nomine Patris, et Filii, et Spiritus Sancti



### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ss -xlp | grep pid=238916
```

```bash
pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
[[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
  && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.5432") || echo "[None] <pid> by socket .s.PGSQL.5432"
```


```bash
ps aux | grep bin/[p]ostgres
```
```bash
# Принудительное переключение (потеряет изменения!)
git fetch --all
git checkout -f origin/17234-ent-master

# commit of before changes
git checkout -f 4aa924185aabae942982b603c2f009c9ed1bdc84
```

```bash
# (stdout)           (stdin)
# git -----pipe----> cat -----> (stdout терминала)
git remote -v | echo "Output what was passed into the pipe: $(cat)"

# xargs данные из пайпа (stdin) от git remote -v разбивает на аргументы (по умолчанию по пробелам/переводам строк) и добавляет их в конец команды echo
git remote -v | xargs echo "Output what was passed into the pipe: "
# 
git remote -v | xargs -I {} echo "Output what was passed into the pipe: {}"
# 
git remote -v | sed 's/^/Output what was passed into the pipe: /'
```



```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/17234/ 
# export patch=./../patch/empty.patch
export patch=./../patch/test-v2.patch

export pgpro=ent-17
export pgpro_upstream=origin/17234-ent-17
# export pgpro_upstream=4aa924185aabae942982b603c2f009c9ed1bdc84
export contrib=pgpro_stats contrib_upstream=origin/master

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.5432") || echo "[None] <pid> by socket .s.PGSQL.5432"

  test -d ${pgpro} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${pgpro}
  
  cd ${pgpro} && (
    # ! Need UDP for: git fetch 
    # git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${pgpro_upstream}
    git remote -v | echo "repo : $(cat)"
    git rev-parse HEAD | echo "commit : $(cat)"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
#    cd contrib && (
#      rm -rf ${contrib}
#      git clone git@git.postgrespro.ru:pgpro-dev/pgpro_stats.git ${contrib}
#      git -C ${contrib} checkout -f ${contrib_upstream}
#      git -C ${contrib} --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
#    )
#    cd ..
    
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} 
      echo -e "\033[32m[Ok] git apply patch:\033[0m${patch}" 
      
      mkdir -p build
      cd build && (
        echo "configure ..."
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
        CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
          --enable-debug --enable-tap-tests --enable-cassert \
          --quiet --prefix=$(pwd)/install
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
        # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
        #   --enable-debug --enable-tap-tests \
        #   --without-readline --without-zlib --without-icu \
        #   --quiet --prefix=$(pwd)/install
        
        echo "install ..."
        make -sj$(nproc) install-world-bin
        make -sj$(nproc) -C contrib/pgpro_stats install
        # make -sj$(nproc) -C src/test/modules/injection_points install
        
        cd install && (
          ./bin/initdb -D ./data -k
     
          export LOG=./data/postgresql.logfile
          export CONF=./data/postgresql.conf
  #        sed -i "s/^#\?unix_socket_directories = .*$/unix_socket_directories = '\/home\/jomikk\/task\/17234\/tmp'/" ${CONF} 
  #         sed -i "s/^#\?enable_background_freezer = .*$/enable_background_freezer = on/" ${CONF}               
  #        sed -i "s/^#\?shared_preload_libraries = .*$/shared_preload_libraries = 'pgpro_stats'/" ${CONF}
          { 
             echo "enable_background_freezer = on"
          } >> ${CONF}
  #        echo "postgresql.conf :"
  #        sed -n '/^unix_socket_directories/{=;p}' ${CONF}
          sed -n '/^enable_background_freezer/{=;p}' ${CONF}
  #        sed -n '/^shared_preload_libraries/{=;p}' ${CONF}
  #        sed -n '/^pgpro_stats.max/{=;p}' ${CONF}
  #        sed -n '/^pgpro_stats.trac/{=;p}' ${CONF}          
                    
          ./bin/pg_ctl start -D ./data -l ${LOG}
          # -h /home/jomikk/task/17234/tmp \
          ./bin/psql --pset=pager=off -d 'postgres' \
                                      -c "select pg_backend_pid(), version(); 
                                          select name, setting from pg_settings where name = 'unix_socket_directories'; "
          # Не останавливаем для проведения installcheck
          # ./bin/pg_ctl stop -D ./data
        )
        cd ..
        # make -s -C src/test installcheck || echo "-- [TEST ERR] --"
        make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
  
      ) 
    ) || echo -e "\033[31m[No] git apply patch:\033[0m${patch}" 
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep 2026-02-19
```

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/17234/
export pgpro=ent-17

mkdir -p ${task}
cd ${task} && (
  cd ${pgpro} && (
    cd build && (
      cd install && (
        export LOG=./data/postgresql.logfile
        ./bin/pg_ctl start -D ./data -l ${LOG}
        # ./bin/pg_ctl stop -D ./data
      )
    )
  )
)
cd -
ps ax -o pid,cmd | grep  "[b]ackground freezer"
```

```bash
export task=~/task/17234/
export pgpro=ent-17

cd ${task}/${pgpro}/build/ && (

# Сбор данных в CSV для построения графиков
while true; do
    make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    sleep 10
done
)
```


```bash
# Если патч был наложен, то всегда можем посмотреть как отрабатывает БД на измененном коде.
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/17234/
export pgpro=ent-17

cd ${task}/${pgpro}/build/ && 
(
  
  tokens=(
    'background freezer recv - enter'
    'background freezer recv - end'
    'background freezer could not read info message:'
    'cannot wait on socket event without a socket'
    'background freezer cannot process message with size'
    'background freezer cannot process message with type'
  );
    
  logs=(
    'install/data/postgresql.logfile'
  );
    
    
  pwd
  
  for log in "${logs[@]}"; do
    echo "log : ${log}"
    for token in "${tokens[@]}"; do grep "${token}" ${log} | echo "${token} = $(wc -l)"; done   
  done
)
cd -
```

```sql
-- задать Postgres кастомную директорию для сокета
-- # Можно указать одну директорию
-- unix_socket_directories = '/path/to/your/custom/directory'
-- # Или несколько через запятую
-- unix_socket_directories = '/path/to/your/dir, /tmp'
select name, setting, * from pg_settings where name = 'unix_socket_directories';
```


#### UDP

```bash
# Список правил для UDP
sudo nft -a list ruleset | grep "udp"
```
```bash
# Запрет UDP, add table
sudo nft add table inet block_udp;
```
```bash
# Запрет UDP, add chain
sudo nft "add chain inet block_udp input { type filter hook input priority 0; policy accept; }"
```
```bash
# Запрет UDP, add rule
sudo nft add rule inet block_udp input meta l4proto udp drop
```
```bash
# Посмотреть все правила таблицы inet block_udp с handles
sudo nft -a list table inet block_udp
```

```bash
# Проверить реальную блокировку
# В одном терминале:
nc -ul 8888  # слушаем UDP порт

# В другом терминале:
echo "test" | nc -u localhost 8888  # Должно "подвиснуть" или отказать
```

```bash
# удалить всю таблицу со всеми созданными правилами целиком
sudo nft delete table inet block_udp
```


#### Memory

```bash
ps ax -o pid,cmd | grep  "[b]ackground freezer"
```
```bash
ps ax -o pid,cmd | grep  "[b]ackground freezer" | sed 's/^ *\([0-9]*\).*/\1/' | xargs -I {} sh -c 'echo "PID: {}"; ls -l /proc/{}/fd/'
```
```bash
ps ax -o pid,cmd | grep  "[b]ackground freezer" | sed 's/^ *\([0-9]*\).*/\1/' | xargs -I {} sh -c 'echo "PID: {}"; cat /proc/{}/status'
```
```bash
ps ax -o pid,cmd | grep  "[b]ackground freezer" | sed 's/^ *\([0-9]*\).*/\1/' | xargs -I {} sh -c 'echo "PID: {}"; cat /proc/{}/status | grep -E "VmRSS|VmSize|VmPeak"'
```

```bash
ps ax -o pid,cmd | grep  "[b]ackground freezer" | sed 's/^ *\([0-9]*\).*/\1/' | xargs -I {} sh -c 'echo "PID: {}"; cat /proc/{}/status | grep -E "VmRSS|VmSize|VmPeak"' | awk -v date=$(date +%s) '{print date","$1","$2","$3}' 
```

```bash
export task=~/task/17234/
cd ${task}

# Сбор данных в CSV для построения графиков
while true; do
    ps -o rss,vsz,pcpu -p $(pgrep -f "background freezer") --no-headers \
        | awk -v date=$(date +%s) '{print date","$1","$2","$3}' >> freezer_mem.csv
    sleep 10
done
```



#### Other

```bash
ps aux | grep [p]ostgres:

ps aux | grep  "[b]ackground freezer"
# jomikk    271786  0.0  0.0 445884  5060 ?        Ss   17:13   0:00 postgres: background freezer 

ps -C postgres -o pid,cmd 

ls -l /proc/271786/fd/ | grep socket
# lrwx------ 1 jomikk jomikk 64 Feb 20 16:33 9 -> socket:[842745]

# Общая информация о памяти процесса
cat /proc/271786/status | grep -E "VmRSS|VmSize|VmPeak"

ss -u -a -p | grep 271786
# ESTAB  0      0                                         [::1]:48549                  [::1]:48549  users:(("postgres",pid=238926,fd=9),("postgres",pid=238925,fd=9)

sudo iptables -A OUTPUT -p udp --sport 48549  -j DROP
sudo iptables -A INPUT -p udp --sport 48549  -j DROP

sudo gdb -p 271786 -batch -ex 'call (int) close((int)9)' -ex 'detach'

```















