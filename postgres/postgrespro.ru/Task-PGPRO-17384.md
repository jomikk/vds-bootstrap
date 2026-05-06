

#### Ent

```bash
# Собираем БД git checkout -f origin/17384-ent-master
# ----------------------------------------------------------------------------------------------------------------------
export repo=~/task/17384/ent-master  up=origin/17384-ent-master  port=5432  patch=~/task/17384/patch/test-v4.patch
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
  
  # git fetch --all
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
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -DWAIT_USE_EPOLL -ggdb -Og" ./../configure \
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
      
      echo "postgresql.conf ..."
      { 
        echo "enable_background_freezer_worker = on"
        # echo "enable_background_freezer = true"
      } >> ${conf}
  
      sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
      sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}
      sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${conf}
      sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${conf}
      # sed -i "s/^#\?unix_socket_directories = .*$/unix_socket_directories = '\/home\/jomikk\/task\/17234\/tmp'/" ${conf} 
      # sed -i "s/^#\?shared_preload_libraries = .*$/shared_preload_libraries = 'pgpro_stats'/" ${conf}
      # sed -i "s/^#\?enable_background_freezer_worker = .*$/enable_background_freezer_worker = off/" ${conf}
      
      sed -n '/^enable_background_freezer/{=;p}' ${conf}      
      sed -n '/^log_min_messages/{=;p}' ${conf}
      sed -n '/^log_min_error_statement/{=;p}' ${conf}
      sed -n '/^log_min_duration_statement/{=;p}' ${conf}
      sed -n '/^log_min_duration_sample/{=;p}' ${conf}
      # sed -n '/^unix_socket_directories/{=;p}' ${conf}
      # sed -n '/^shared_preload_libraries/{=;p}' ${conf}
      sed -n '/^enable_background_freezer_worker/{=;p}' ${conf}
                  
      ./bin/pg_ctl start -D ./data -l ${log}
      ./bin/psql --pset=pager=off \
                 -d "postgres" \
                 -c "select pg_backend_pid(), version();"
      # Не останавливаем для проведения installcheck
      # ./bin/pg_ctl stop -D ./data
    )
    cd ..
    echo "installcheck ..."
    make -s -C contrib/pgpro_gbtree installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
  ) 
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
export repo=~/task/17384/ent-master

cd ${repo}/build/install/ && (
  ./bin/pg_ctl stop -D ./data
)
cd -
ss -xlp | grep .s.PGSQL.
```



## Test 1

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
    
    test -n "$(coredumpctl --no-pager --since="2 minutes ago" 2>/dev/null)" && exit 0;
    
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
# На action 2, ловим сегфолд, есть подозрение что файловый дескриптор меняет номер, утем это
export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    [[ "$( pgrep -f "background freezer" | wc -l)" == 1 ]] && (
      pid=$(pgrep -f "background freezer")
      [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
        fd=$(ls -l /proc/${pid}/fd/ | grep socket | sed -n 's/.* \([0-9]\+\) ->.*/\1/p')
        [[ -n "${fd}" && "${fd}" =~ ^[0-9]+$ ]] && (
          echo "$(date +"%Y-%m-%d, %H:%M:%S.%3N"), fd : ${fd}, pid : ${pid}" >> ~/17384.result
          exec 100<> /proc/${pid}/fd/${fd}
          gdb -p ${pid} -batch -ex "call (int)close((int)${fd})" -ex 'detach' \
          && echo "[Kill] Udp socket fd : ${fd} closed by pid : <${pid}>"
        ) || echo "[None] Udp socket"
      ) || echo "[None] Background freezer"
    ) || echo "[Many] Background freezer (is not one)"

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
# Action 2.2 

export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    [[ "$( pgrep -f "background freezer" | wc -l)" == 1 ]] && (
      pid=$(pgrep -f "background freezer")
      [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
        fd=$(ls -l /proc/${pid}/fd/ | grep socket | sed -n 's/.* \([0-9]\+\) ->.*/\1/p')
        [[ -n "${fd}" && "${fd}" =~ ^[0-9]+$ ]] && (
          echo "$(date +"%Y-%m-%d, %H:%M:%S.%3N"), fd : ${fd}, pid : ${pid}" >> ~/17384.result
          # 2 = SHUT_RDWR
          gdb -p ${pid} -batch -ex "call (int)shutdown((int)${fd}, 2)" -ex 'detach' \
          && echo "[Down] Udp socket fd : ${fd} shutdown by pid : <${pid}>"
        ) || echo "[None] Udp socket"
      ) || echo "[None] Background freezer"
    ) || echo "[Many] Background freezer (is not one)"

    echo "sleep 10s ... "
    sleep 10
        
    test -n "$(coredumpctl --no-pager --since="2 minutes ago" 2>/dev/null)" && exit 0;
 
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
# Action 2.3

export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    [[ "$( pgrep -f "background freezer" | wc -l)" == 1 ]] && (
      pid=$(pgrep -f "background freezer")
      [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
        fd=$(ls -l /proc/${pid}/fd/ | grep socket | sed -n 's/.* \([0-9]\+\) ->.*/\1/p')
        [[ -n "${fd}" && "${fd}" =~ ^[0-9]+$ ]] && (
          echo "$(date +"%Y-%m-%d, %H:%M:%S.%3N"), fd : ${fd}, pid : ${pid}" >> ~/17384.result
          # Перевод сокет в неблокирующий режим
          gdb -p ${pid} -batch \
              -ex "call (int)fcntl((int)${fd}, 4, fcntl((int)${fd}, 3, 0) | 0x800)" \
              -ex 'detach' \
          && echo "[Unlock] Udp socket fd : ${fd} unlock by pid : <${pid}>"
        ) || echo "[None] Udp socket"
      ) || echo "[None] Background freezer"
    ) || echo "[Many] Background freezer (is not one)"

# В этом случае нет ожидания на 
# build/pgpro/src/backend/postmaster/bgfreezer.c:596
#		len = recv(BgFreezerSock, (char *) msgs, sizeof(msgs), 0);
# и постоянно загружен CPU, но падение все равон из за гонки процессов есть 
# jomikk    380125 99.2  0.0 446256  5468 ?        Rs   15:18  13:34 postgres: background freezer

    echo "sleep 10s ... "
    sleep 10

    [[ "$( pgrep -f "background freezer" | wc -l)" == 1 ]] && (
      pid=$(pgrep -f "background freezer")
      [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
        fd=$(ls -l /proc/${pid}/fd/ | grep socket | sed -n 's/.* \([0-9]\+\) ->.*/\1/p')
        [[ -n "${fd}" && "${fd}" =~ ^[0-9]+$ ]] && (
          echo "$(date +"%Y-%m-%d, %H:%M:%S.%3N"), fd : ${fd}, pid : ${pid}" >> ~/17384.result
          gdb -p ${pid} -batch \
              -ex "call (int)shutdown((int)${fd}, 2)" \
              -ex 'detach' \
          && echo "[Down] Udp socket fd : ${fd} shutdown by pid : <${pid}>"
        ) || echo "[None] Udp socket"
      ) || echo "[None] Background freezer"
    ) || echo "[Many] Background freezer (is not one)"

    echo "sleep add 10s ... "
    echo
    sleep 10      
    
    test -n "$(coredumpctl --no-pager --since="2 minutes ago" 2>/dev/null)" && exit 0;
 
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
# Action 2 (грязный хак - стек вызовов будет испорчен вторжением отладчика.)
# На action 2, ловим сегфолд, есть подозрение что файловый дескриптор меняет номер, утем это
export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

#  while true; do
    [[ "$( pgrep -f "background freezer" | wc -l)" == 1 ]] && (
      pid=$(pgrep -f "background freezer")
      [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (
        fd=$(ls -l /proc/${pid}/fd/ | grep socket | sed -n 's/.* \([0-9]\+\) ->.*/\1/p')
        [[ -n "${fd}" && "${fd}" =~ ^[0-9]+$ ]] && (
          # Эксклюзивная блокировка для файла на диске, сокет не файл на диске. 
          flock /proc/${pid}/fd/${fd} -x \
            && echo "[Flock] Udp socket fd : ${fd} closed by pid : <${pid}>"
        ) || echo "[None] Udp socket"
      ) || echo "[None] Background freezer"
    ) || echo "[Many] Background freezer (is not one)"

    echo "sleep 10s ... "
    sleep 10
    
    # touch ~/stop2
    test -f ~/stop2 && exit 0;
#  done   
)
cd -  
rm ~/stop2
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


## Test 2

Трассировка событий ядра

```bash
# Action 1

# 1. Включаем трассировку конкретных системных вызовов
sudo bash -c '
cd /sys/kernel/debug/tracing

# 1. Очищаем предыдущее
echo 0 > tracing_on
echo > trace

# 2. Включаем нужные события
echo 1 > events/syscalls/sys_enter_epoll_wait/enable
echo 1 > events/syscalls/sys_exit_epoll_wait/enable
echo 1 > events/syscalls/sys_enter_close/enable
echo 1 > events/syscalls/sys_exit_close/enable
echo 1 > events/syscalls/sys_enter_dup/enable
echo 1 > events/syscalls/sys_enter_dup2/enable
echo 1 > events/syscalls/sys_enter_epoll_ctl/enable
echo 1 > events/syscalls/sys_exit_epoll_ctl/enable

echo 1 > tracing_on
'
```

```bash
# Action 2

# 3. Запускаем сбор в фоне
sudo cat /sys/kernel/debug/tracing/trace_pipe > /tmp/epoll_trace.log &
TRACE_PID=$!

# 4. Запускаем тесты в ПГ
export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"

    echo "sleep 10s ... "
    sleep 10
    
    test -n "$(coredumpctl --no-pager --since="2 minutes ago" 2>/dev/null)" && exit 0;
    
    # touch ~/stop1
    test -f ~/stop1 && exit 0;
  done   
)
cd -

# 6. Останавливаем трассировку
kill $TRACE_PID
echo 0 > /sys/kernel/debug/tracing/events/syscalls/sys_enter_epoll_wait/enable
echo 0 > /sys/kernel/debug/tracing/events/syscalls/sys_enter_close/enable
echo 0 > /sys/kernel/debug/tracing/events/kmem/kmalloc/enable
echo 0 > /sys/kernel/debug/tracing/events/kmem/kfree/enable

rm ~/stop1
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```

```bash
# Action 3
 
# 5. Запускаем атаку
export repo=~/task/17384/ent-master

echo "=== START ATTACK at $(date +%T.%6N) ===" >> /tmp/epoll_trace.log

cd ${repo}/build/ && ( 

  while true; do
    [[ "$( pgrep -f "background freezer" | wc -l)" == 1 ]] && (
      pid=$(pgrep -f "background freezer")
      [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
        fd=$(ls -l /proc/${pid}/fd/ | grep socket | sed -n 's/.* \([0-9]\+\) ->.*/\1/p')
        [[ -n "${fd}" && "${fd}" =~ ^[0-9]+$ ]] && (
          echo "$(date +"%Y-%m-%d, %H:%M:%S.%3N"), fd : ${fd}, pid : ${pid}" >> ~/17384.result
          exec 100<> /proc/${pid}/fd/${fd}
          gdb -p ${pid} -batch -ex "call (int) close((int)${fd})" -ex 'detach' \
          && echo "[Kill] Udp socket fd : ${fd} closed by pid : <${pid}>"
        ) || echo "[None] Udp socket"
      ) || echo "[None] Background freezer"
    ) || echo "[Many] Background freezer (is not one)"

    echo "sleep 10s ... "
    sleep 10
    
    test -n "$(coredumpctl --no-pager --since="2 minutes ago" 2>/dev/null)" && exit 0;
    
    # touch ~/stop2
    test -f ~/stop2 && exit 0;
  done
)
cd -  
echo "=== END ATTACK at $(date +%T.%6N) ===" >> /tmp/epoll_trace.log

rm ~/stop2
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```

```bash
# Action 4

# 6. Выключаем трассировку
sudo bash -c '
cd /sys/kernel/debug/tracing
echo 0 > tracing_on
echo 0 > events/syscalls/sys_enter_epoll_wait/enable
echo 0 > events/syscalls/sys_exit_epoll_wait/enable
echo 0 > events/syscalls/sys_enter_close/enable
echo 0 > events/syscalls/sys_exit_close/enable
echo 0 > events/syscalls/sys_enter_dup/enable
echo 0 > events/syscalls/sys_enter_dup2/enable
echo 0 > events/syscalls/sys_enter_epoll_ctl/enable
echo 0 > events/syscalls/sys_exit_epoll_ctl/enable
echo > events/syscalls/filter
'
```

Трассировка чётко показывает, что произошло.

#### Анализ трассировки

Нормальный цикл (до атаки):
```
epoll_wait(epfd: 6, timeout: -1) → возвращает 1 событие
close(fd: 6)                      ← закрывает САМ epoll fd!
epoll_ctl(epfd: 6, ADD, fd: 3)    ← пересоздаёт epoll с fd=6
epoll_ctl(epfd: 6, ADD, fd: 4)
epoll_ctl(epfd: 6, ADD, fd: 9)    ← fd=9 это сокет
epoll_wait(epfd: 6, ...)          ← ждёт события
```

МОМЕНТ АТАКИ (последние 3 строки):
```
65293: epoll_wait(epfd:6) → 0xfffffffffffffffc  ← ВЕРНУЛ -4 (EINTR)!
Проснулся от сигнала/SIGSTOP
67907: close(fd: 9)                              ← GDB ЗАКРЫЛ fd=9!
67908: close -> 0x0                               ← Успешно закрыт
```

После close(fd:9) — ТИШИНА. Процесс НЕ пересоздал epoll!

```
Нормальный цикл:   epoll_wait → close(epfd) → epoll_ctl(ADD) → epoll_wait
После атаки:       epoll_wait → (GDB close fd=9) → НЕТ ДАЛЬНЕЙШИХ ЗАПИСЕЙ
```

Что произошло

```
1. postgres[138130] спал в epoll_wait(epfd=6, fd=9 внутри)
2. GDB через ptrace остановил процесс (SIGSTOP)
3. epoll_wait вернул EINTR (-4) из-за сигнала
4. GDB выполнил close(9) в контексте процесса
5. GDB продолжил процесс (SIGCONT)
6. Процесс попытался пересоздать epoll: close(6) → epoll_ctl(ADD, fd=3)...
7. НО! При epoll_ctl(ADD, fd=9) — fd=9 уже закрыт GDB
8. epoll_ctl для fd=9 должно было вернуть ошибку EBADF
9. НО В ТРАССИРОВКЕ НЕТ epoll_ctl(ADD, fd=9) после close(fd:9)!
```

Почему нет дальнейших записей — 3 варианта

Вариант 1: Процесс упал при epoll_ctl(ADD, fd=9)
```c
// После GDB close(9):
epoll_ctl(6, EPOLL_CTL_ADD, 9, &event);
// fd=9 уже закрыт → EBADF
// Если код не проверяет ошибку...
// ...или падает при обработке ошибки → SEGFAULT
```

Вариант 2: Процесс упал при следующем epoll_wait
```c
// После пересоздания epoll с fd=9 (который закрыт):
epoll_wait(6, events, 1, -1);
// epoll содержит fd=9 → EBADF внутри ядра → SEGFAULT
```


## Ключевой вывод

Трассировка **100% доказывает**:

1. **GDB закрыл fd=9** в строке `67907: close(fd: 9) → 0x0`
2. **Процесс был в активном цикле** epoll_wait → пересоздание epoll
3. **После close(fd=9) нет ни одной записи** — процесс умер или завис
4. **Нет нормального epoll_ctl(ADD, fd=9)** после закрытия — процесс не смог продолжить

Это **идеальный баг-репорт** для отправки разработчикам ядра! Сохраните этот лог:

```bash
# Сохранить для баг-репорта
cp /tmp/epoll_trace.log /tmp/epoll_bug_evidence.log
dmesg -T > /tmp/dmesg.log
```

**Причина падения:** После того как GDB закрыл fd=9 в процессе, который активно использует epoll с этим fd, 
процесс не смог корректно обработать ситуацию — либо упал при попытке перерегистрации закрытого fd в epoll, 
либо при следующем вызове epoll_wait с невалидным fd.


```text
epoll_wait — это системный вызов, который ждёт события на группе файловых дескрипторов, зарегистрированных в epoll. 
Проще говоря: процесс говорит ядру "разбуди меня, когда на каком-то из этих сокетов/файлов появятся данные или произойдёт изменение".

epoll_wait — это "диспетчер событий" ядра Linux, который эффективно мультиплексирует тысячи соединений, 
позволяя одному процессу обрабатывать множество клиентов без активного ожидания. 
PostgreSQL использует его для ожидания клиентских запросов, сигналов от других процессов и таймеров — всё в одном цикле.

Почему fcntl не помогает: TOCTOU (Time-of-check to time-of-use)
text
T1: ПРОВЕРКА fcntl(9) → OK, fd валиден
    |
    |   <── ОКНО УЯЗВИМОСТИ ──>
    |   GDB может закрыть fd здесь!
    |
T2: ИСПОЛЬЗОВАНИЕ epoll_wait(..., fd=9, ...) → SEGFAULT


Случай 1: GDB ДО эпилолла (ваш скрипт)
Время →
[Freezer]          [GDB]              [Ядро]
    |                 |                   |
    | epoll_wait()    |                   |
    |-----------------|------------------>|
    |                 |                   | вход в ядро
    |                 |                   | TASK_INTERRUPTIBLE
    |                 |                   | schedule()
    |                 |                   | *** СПИТ ***
    |                 |                   |
    |                 | ptrace_attach()   |
    |                 |------------------>|
    |                 |                   | ОШИБКА: процесс в ядре
    |                 | <---ESRCH--------|
    |                 |                   |
    |                 | (ждет выхода)     |
    |                 |                   |
    | <--------------|                   | выход из epoll_wait
    | данные          |                   |
    |                 |                   |
    |                 | ptrace_attach()   |
    |                 |------------------>|
    |                 |                   | УСПЕХ: процесс в userspace
    |                 | close(9)          |
    |                 |------------------>|
    |                 |                   | дескриптор закрыт
    |                 |                   |
    | epoll_wait()    |                   |
    |-----------------|------------------>|
    |                 |                   | *** SEGFAULT В ЯДРЕ ***
  
Случай 2: GDB ВОВРЕМЯ эпилолла (невозможно)    
Время →
[Freezer]          [GDB]              [Ядро]
    |                 |                   |
    | epoll_wait(-1)  |                   |
    |-----------------|------------------>|
    |                 |                   | вход в ядро
    |                 |                   | TASK_UNINTERRUPTIBLE/INTERRUPTIBLE
    |                 |                   | schedule() → СПИТ
    |                 |                   |
    |                 | ptrace(ATTACH)    |
    |                 |------------------>|
    |                 |                   | ЗАБЛОКИРОВАНО!
    |                 |                   | Нельзя аттачиться к процессу
    |                 |                   | который спит в ядре
    |                 |                   |
    |                 | (ожидание...)     |
    |                 |                   |
    | <--------------|                   | выход из epoll_wait
    | данные          |                   |
    |                 |                   |
    |                 | ptrace(ATTACH)    | ← ТОЛЬКО ТЕПЕРЬ
    |                 |------------------>|   GDB может аттачиться
    
    
    
    # 1. bash открывает /proc/25872/fd/9
#    /proc/25872/fd/9 → это символическая ссылка на сокет
#    Например: /proc/25872/fd/9 -> socket:[151070]

# 2. Ядро видит, что это специальный файл в /proc
#    Вместо открытия самого файла, ядро ДУБЛИРУЕТ fd=9 из процесса 25872

# 3. Ядро создаёт НОВЫЙ fd в процессе bash (например, 100)
#    Но этот fd указывает на ТУ ЖЕ структуру file* в ядре!

# 4. exec 100<> — сохраняет fd в bash (не закрывается после команды)
#    <> означает "открыть для чтения И записи"

упало даже с exec 100<>, значит проблема глубже — дело не в f_count, а в том, что epoll хранит номер fd (int), а не file*,
 и после закрытия этот номер переиспользуется!
 
 Subject: [PATCH v2] epoll: fix race between dup and epoll

The problem occurs when:
1. fd registered in epoll
2. fd is dup()'ed (f_count increased)
3. original fd is close()'d (not freed due to dup)
4. fd number is reused for another file
5. epoll still has epitem with old fd+file pair
6. epoll_wait finds epitem by wrong fd → use-after-free
 
эксперимент демонстрирует известную, но сложную для полного исправления проблему в ядре Linux. 
Даже с защитой f_count, гонка между close() и epoll_wait() может привести к segfault из-за 
переиспользования номера дескриптора и рассогласования в структурах epoll. 
Патчи продолжают выходить до сих пор (ядро 6.x)


Как проверить, исправлено ли в вашем ядре
# Проверка наличия патча
grep -r "ep_remove_safe\|ep_find_safe" /boot/System.map-$(uname -r) 2>/dev/null

# Или проверить версию eventpoll.c в исходниках ядра
modinfo eventpoll 2>/dev/null || echo "Built-in, check kernel version"

# Посмотреть логи ядра при проблеме
dmesg -T | grep -i "epoll\|eventpoll\|use-after-free"

# Включить отладку epoll (если скомпилировано)
echo 1 > /sys/kernel/debug/tracing/events/syscalls/sys_enter_epoll_wait/enable


Проверить через crash dump
bash
# Установить отладчик ядра
dnf install crash kernel-debuginfo

# Настроить сбор дампа при падении
echo 1 > /proc/sys/kernel/panic_on_oops
echo "core.%e.%p" > /proc/sys/kernel/core_pattern

# После падения проанализировать
crash /usr/lib/debug/lib/modules/$(uname -r)/vmlinux /var/crash/vmcore
```


## Tests 3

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


## Test 4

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


## Test 5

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


## Test 6

Запускаем `Action 1` - непрерывное повторение регрессионного теста,
в то же самое (одновременно) время выполняем действии `Action 2` -
при включенной опции (enable_background_freezer = on) закрываем
в процессе background freezer его udp сокет.

```bash
# Action 1

watch -n 1  "ps aux | grep [p]ostgres:"
```

```bash
# Action 2

export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"

    echo "sleep 10s ... "
    sleep 10
    
    test -n "$(coredumpctl --no-pager --since="2 minutes ago" 2>/dev/null)" && exit 0;
    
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
# Action 3

export repo=~/task/17384/ent-master

ps aux | grep [p]ostgres:
cd ${repo}/build/ && (

  while true; do
    [[ "$( pgrep -f "background freezer" | wc -l)" == 1 ]] && (
      pid=$(pgrep -f "background freezer")
      [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
        kill -9 ${pid} \
          && echo "[Kill] background freezer by pid : <${pid}>"
      ) || echo "[None] Background freezer"
    ) || echo "[Many] Background freezer (is not one)"

    echo "sleep 10s ... "
    sleep 10
    
    ps aux | grep [p]ostgres:
    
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
jomikk     22676  0.4  0.4 448056 131256 ?       Ss   08:26   0:00 postgres: checkpointer 
jomikk     22677  0.0  0.0 446384  7700 ?        Ss   08:26   0:00 postgres: background writer 
jomikk     22679  0.0  0.0 446340 29704 ?        Ss   08:26   0:00 postgres: io worker 0
jomikk     22680  0.0  0.0 446204 11116 ?        Ss   08:26   0:00 postgres: io worker 1
jomikk     22681  0.0  0.0 446204  9312 ?        Ss   08:26   0:00 postgres: io worker 2
jomikk     22682  0.0  0.0 446204  9792 ?        Ss   08:26   0:00 postgres: walwriter 
jomikk     22683  0.0  0.0 447800  9344 ?        Ss   08:26   0:00 postgres: autovacuum launcher 
jomikk     22684  0.0  0.0 446568  7200 ?        Ss   08:26   0:00 postgres: cfs gc launcher 
jomikk     22685  1.1  0.3 447440 100148 ?       Ss   08:26   0:01 postgres: background freezer 
jomikk     22686  0.0  0.0 447784  8368 ?        Ss   08:26   0:00 postgres: logical replication launcher 
jomikk     22687  0.0  0.0 451700  7152 ?        Ss   08:26   0:00 postgres: cfs-worker-0 
jomikk     23529 15.5  0.3 453192 103572 ?       Ss   08:28   0:01 postgres: jomikk statistic_vacuum_database_regression [local] SELECT
[Kill] background freezer by pid : <22685>
sleep 10s ... 
jomikk     23604  0.0  0.0 446256  7844 ?        Ss   08:28   0:00 postgres: io worker 1
jomikk     23605  0.3  0.0 446392 20772 ?        Ss   08:28   0:00 postgres: io worker 0
jomikk     23606  0.0  0.0 446256  7524 ?        Ss   08:28   0:00 postgres: io worker 2
jomikk     23607  1.2  0.2 446720 69864 ?        Ss   08:28   0:00 postgres: checkpointer 
jomikk     23608  0.0  0.0 446256  6204 ?        Ss   08:28   0:00 postgres: background writer 
jomikk     23837  0.0  0.0 446256  9640 ?        Ss   08:28   0:00 postgres: walwriter 
jomikk     23838  0.0  0.0 447804  8792 ?        Ss   08:28   0:00 postgres: autovacuum launcher 
jomikk     23839  0.0  0.0 446568  7256 ?        Ss   08:28   0:00 postgres: cfs gc launcher 
jomikk     23840  2.8  0.0 448360 19604 ?        Ss   08:28   0:00 postgres: background freezer 
jomikk     23841  0.0  0.0 447788  8208 ?        Ss   08:28   0:00 postgres: logical replication launcher 
jomikk     23843  0.0  0.0 451700  7216 ?        Ss   08:28   0:00 postgres: cfs-worker-0 
jomikk     23977 60.7  0.1 452708 36960 ?        Rs   08:28   0:00 postgres: jomikk regression [local] CREATE TYPE
[Kill] background freezer by pid : <23840>
sleep 10s ... 
jomikk     24660  0.1  0.0 446256 14372 ?        Ss   08:28   0:00 postgres: io worker 0
jomikk     24661  0.0  0.0 446256  6248 ?        Ss   08:28   0:00 postgres: io worker 1
jomikk     24662  0.0  0.0 446256  5808 ?        Ss   08:28   0:00 postgres: io worker 2
jomikk     24663  1.5  0.1 446828 47556 ?        Ss   08:28   0:00 postgres: checkpointer 
jomikk     24664  0.0  0.0 446256  6280 ?        Ss   08:28   0:00 postgres: background writer 
jomikk     24668  0.0  0.0 446256  9716 ?        Ss   08:28   0:00 postgres: walwriter 
jomikk     24669  0.0  0.0 447804  8684 ?        Ss   08:28   0:00 postgres: autovacuum launcher 
jomikk     24670  0.0  0.0 446568  7268 ?        Ss   08:28   0:00 postgres: cfs gc launcher 
jomikk     24671  3.6  0.0 446500 19856 ?        Ss   08:28   0:00 postgres: background freezer 
jomikk     24672  0.0  0.0 447824  8124 ?        Ss   08:28   0:00 postgres: logical replication launcher 
jomikk     24673  0.0  0.0 451700  7288 ?        Ss   08:28   0:00 postgres: cfs-worker-0 
jomikk     25004 61.3  0.1 454408 52536 ?        Ds   08:29   0:00 postgres: jomikk regression [local] REINDEX
[Kill] background freezer by pid : <24671>
sleep 10s ... 
jomikk     25016  0.0  0.0 446256  6756 ?        Ss   08:29   0:00 postgres: io worker 1
jomikk     25017  0.0  0.0 446256 13328 ?        Ss   08:29   0:00 postgres: io worker 0
jomikk     25018  0.0  0.0 446256  6044 ?        Ss   08:29   0:00 postgres: io worker 2
jomikk     25019  2.5  0.0 447260 25904 ?        Ss   08:29   0:00 postgres: checkpointer 
jomikk     25020  0.0  0.0 446256  6220 ?        Ss   08:29   0:00 postgres: background writer 
jomikk     26082  0.0  0.0 446256  9716 ?        Ss   08:29   0:00 postgres: walwriter 
jomikk     26083  0.0  0.0 447804  8928 ?        Ss   08:29   0:00 postgres: autovacuum launcher 
jomikk     26084  0.0  0.0 446568  7264 ?        Ss   08:29   0:00 postgres: cfs gc launcher 
jomikk     26085  3.5  0.0 446832 24624 ?        Ss   08:29   0:00 postgres: background freezer 
jomikk     26086  0.0  0.0 447824  8128 ?        Ss   08:29   0:00 postgres: logical replication launcher 
jomikk     26087  0.0  0.0 451700  7236 ?        Ss   08:29   0:00 postgres: cfs-worker-0 
jomikk     26256 50.0  0.0 450316 30492 ?        Ds   08:29   0:00 postgres: jomikk regression [local] ALTER TABLE
[Kill] background freezer by pid : <26085>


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


Корка на была раз: 1 + 
```text
ok 134       + generated_stored                          554 ms
ok 135       + join_hash                                 696 ms
# parallel group (2 tests, in groups of 1):  brin_bloom brin_multi
ok 136       + brin_bloom                                 79 ms
ok 137       + brin_multi                                329 ms
# parallel group (6 tests, in groups of 1):  atx0 atx1 atx2 atx3 atx4 atx_pt
ok 138       + atx0                                      288 ms
ok 139       + atx1                                     1237 ms
not ok 140   + atx2                                     1616 ms
# (test process exited with exit code 2)
not ok 141   + atx3                                       21 ms
# (test process exited with exit code 2)
not ok 142   + atx4                                        3 ms
# (test process exited with exit code 2)
not ok 143   + atx_pt                                      3 ms
# (test process exited with exit code 2)
# parallel group (20 tests, in groups of 1):  create_table_like alter_generic alter_operator misc async dbsize merge misc_functions sysviews tsrf tid tidscan tidrangescan collate.utf8 collate.icu.utf8 incremental_sort create_role create_package without_overlaps generated_virtual
not ok 144   + create_table_like                           3 ms
# (test process exited with exit code 2)
not ok 145   + alter_generic                               3 ms
# (test process exited with exit code 2)
not ok 146   + alter_operator                              3 ms
# (test process exited with exit code 2)
not ok 147   + misc                                        3 ms

```

Корка на была раз: 1 +
```text
ok 53        + xid64                                      13 ms
ok 54        + mvcc                                       39 ms
not ok 55    + database                                 2459 ms
# (test process exited with exit code 2)
not ok 56    + stats_import                                2 ms
# (test process exited with exit code 2)
# parallel group (7 tests, in groups of 1):  copy copyselect copydml copyencoding insert insert_conflict replan
not ok 57    + copy                                        3 ms
# (test process exited with exit code 2)
not ok 58    + copyselect                                  3 ms
# (test process exited with exit code 2)
not ok 59    + copydml                                     2 ms
# (test process exited with exit code 2)
not ok 60    + copyencoding                                3 ms
# (test process exited with exit code 2)
not ok 61    + insert                                      3 ms
# (test process exited with exit code 2)
not ok 62    + insert_conflict                             2 ms
# (test process exited with exit code 2)
not ok 63    + replan                                      3 ms
# (test process exited with exit code 2)
# parallel group (7 tests, in groups of 1):  create_function_c create_misc create_operator create_procedure create_table create_type create_schema
not ok 64    + create_function_c                           3 ms
# (test process exited with exit code 2)
not ok 65    + create_misc                                 2 ms
# (test process exited with exit code 2)
not ok 66    + create_operator                             3 ms
# (test process exited with exit code 2)
not ok 67    + create_procedure                            3 ms
# (test process exited with exit code 2)
not ok 68    + create_table                                3 ms
# (test process exited with exit code 2)
not ok 69    + create_type                                 3 ms
# (test process exited with exit code 2)
not ok 70    + create_schema                               3 ms
# (test process exited with exit code 2)
# parallel group (
```

Причем если закрыть fd после завершения тестов, то BF не переоткрывает сокет UDP, запуск тестов заставляет
BF переподнять сокет и снова начать закрывать их с интервалом 10 секунд.


cp /home/jomikk/task/17384/ent-master/build/src/test/regress/regression.diffs  /home/jomikk/task/17384/upload/regression"$(date +"%Y-%m-%d-%H-%M-%S.%3N")".diffs

#### En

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



ИИ 1

**Ключевой вывод из регистров:** RIP указывает на **стек** (`0x7ffe14d0574f`), а там `int3` — это **не валидный код**, а мусор/ловушка. Это классический **стековый segfault** из-за перехода по битому адресу возврата.

## Анализ регистров

```
rip = 0x7ffe14d0574f  ← в стеке (0x7ffe...)
rsp = 0x7ffe14d05740  ← рядом
rdi = 0x9             ← возможно, номер fd (9)
rcx = 0x3090d530      ← похож на адрес кучи
r12 = 0x3090d540      ← рядом с rcx (+0x10)
```

**Это НЕ случайное падение.** Процесс выполнял код, который привёл к переходу в стек через испорченный указатель функции.

## Что произошло

```c
/* Типичный сценарий в freezer */
typedef struct FreezerSharedState {
    /* ... */
    void (*error_callback)(int fd, void *data);  // Указатель на функцию
    void *callback_data;                          // Данные для callback
} FreezerSharedState;

/* В старом процессе */
state->error_callback = &handle_socket_error;
state->callback_data = palloc(...);

/* После закрытия fd и перезапуска — новый процесс */
void freezer_main() {
    FreezerSharedState *state = get_shared_state();
    
    /* state->error_callback всё ещё указывает на код старого процесса */
    /* Но старый процесс уже мёртв, его код выгружен */
    
    /* При ошибке: */
    state->error_callback(some_fd, state->callback_data);
    // ↑ Переход по адресу из state->error_callback
    // Адрес = 0x7ffe14d0574f (в стеке старого процесса!)
    // Там уже не код, а мусор → int3 → SIGSEGV
}
```

## Проверить через core dump

```bash
# Получить backtrace (хоть символов и нет)
(gdb) bt
# Покажет цепочку вызовов, даже без символов

# Посмотреть что вокруг rsp (стек)
(gdb) x/20gx $rsp
# Найти адрес возврата и предыдущие фреймы

# Проверить, куда указывал r12 (похож на указатель структуры)
(gdb) x/16gx $r12
(gdb) x/16gx $r12-0x10

# Посмотреть содержимое по адресу в rcx
(gdb) x/s $rcx
# Возможно, там строка или данные

# Проверить все регистры на предмет указателей в стек
(gdb) info registers
# Если любой регистр содержит 0x7ffe... → указатель в стек

# Попробовать найти границы shared memory
(gdb) info proc mappings
# Смотрим, какие адреса относятся к shared memory
# Если rcx/r12 не в shared memory → висячий указатель
```

## Анализ без символов

```bash
# В GDB можно посмотреть raw стек
(gdb) x/64gx $rsp-32

# Найти потенциальный адрес возврата
(gdb) x/i *($rsp-8)
# Может показать, откуда был вызов

# Проверить, не является ли rdi (9) номером fd
(gdb) call fcntl(9, 1)  # F_GETFD
# Если вернёт -1 с errno EBADF → подтверждение что это закрытый fd

# Посмотреть, есть ли в памяти следы структуры
(gdb) x/32gx 0x3090d530-32
# rcx часто указывает на начало структуры
```

## Что доказывает теорию shared memory

Из ваших данных:

1. **`rdi = 0x9`** — похож на fd=9, который был закрыт в другом процессе
2. **`rcx = 0x3090d530`, `r12 = 0x3090d540`** — адреса кучи (не shared memory, не стек)
3. **`rip = 0x7ffe14d0574f`** — в стеке

```c
/* Восстановление логики */
int closed_fd = 9;  // rdi
SomeStruct *obj = (SomeStruct *)0x3090d530;  // rcx — адрес в куче
SomeStruct *obj2 = (SomeStruct *)0x3090d540; // r12 — рядом

/* Где-то в коде: */
void process_socket(int fd, SomeStruct *data) {
    // ...
    int ret = read(fd, data->buffer, data->size);
    // fd=9 уже закрыт → EBADF
    // data указывает на память старого процесса
    // → при обращении к data->buffer → SIGSEGV
}
```

## Как найти точное место падения

```bash
# В GDB
(gdb) info proc mappings
# Найти, какому модулю принадлежал код рядом с rip

# Если есть bed-файл с символами (даже stripped):
(gdb) info symbol 0x7ffe14d0574f
# Может показать имя функции

# Поискать адрес возврата на стеке
(gdb) x/32gx $rsp
# Самый верхний ненулевой адрес, похожий на код — адрес возврата
(gdb) x/i 0x00007fd3ff812345
```

## Практический вывод

У вас в shared memory хранится:
```c
struct FreezerSharedState {
    // ...
    int epoll_fd;           // ← устарел (закрыт)
    void *callback;         // ← указывает на код/данные старого процесса
    int *fd_array;          // ← указывает на palloc() старого процесса
    // ...
};
```

**Решение:** Нужно сбрасывать эти поля при инициализации нового процесса:
```c
void freezer_init_new_process() {
    FreezerSharedState *state = get_shared_state();
    
    state->epoll_fd = -1;
    state->callback = NULL;
    state->fd_array = NULL;
    state->fd_count = 0;
    /* сбросить все указатели */
}
```

**Ответ на ваш вопрос:** Да, новый процесс форкается и получает копию указателей на локальную память старого процесса. При попытке обратиться по этим указателям (через `rdi=9` — закрытый fd, `rcx=0x3090d530` — адрес в куче) происходит переход в стек и segfault.



ИИ 2


Вот что происходит в этой строке и почему она может вызывать segfault:

## Анализ проблемной строки

```c
elog(LOG, "check background freezer socket");
len = recv(BgFreezerSock, (char *) msgs, sizeof(msgs), MSG_PEEK);
```

### Ключевые проблемы:

## 1. **BgFreezerSock — глобальная переменная из shared memory**

```c
/* Где-то в заголовках */
static int BgFreezerSock = -1;  // Глобальная переменная

/* При инициализации старого процесса */
BgFreezerSock = socket(AF_UNIX, SOCK_DGRAM, 0);  // fd=9

/* Новый процесс после fork() */
void freezer_init() {
    /* BgFreezerSock ВСЁ ЕЩЁ содержит 9 из shared memory */
    /* Но fd=9 в этом процессе либо:
     * - не существует (закрыт)
     * - указывает на другой файл/сокет
     */
    
    elog(LOG, "check background freezer socket");  // ← это печатается
    
    /* А здесь ПАДАЕТ */
    len = recv(BgFreezerSock, (char *) msgs, sizeof(msgs), MSG_PEEK);
    //         ↑
    // BgFreezerSock = 9 (унаследован)
    // recv() с невалидным fd → EBADF или SIGSEGV
}
```

## 2. **msgs — указатель на память старого процесса**

```c
/* В старом процессе */
struct FreezerMessage {
    int type;
    char data[256];
};

struct FreezerMessage *msgs = palloc(sizeof(struct FreezerMessage) * 10);

/* В shared memory сохраняется указатель */
state->msgs_buffer = msgs;  // Адрес в куче старого процесса

/* Новый процесс: */
struct FreezerMessage *msgs = state->msgs_buffer;  // 0x3090d530 (как ваш rcx)

/* recv() пытается писать по этому адресу */
len = recv(BgFreezerSock, msgs, sizeof(msgs), MSG_PEEK);
//                          ↑
// msgs указывает на память, которая:
// - либо освобождена → SIGSEGV при записи
// - либо принадлежит другому объекту → повреждение данных
```

## 3. **Нет проверки валидности перед recv()**

```c
/* Что ДОЛЖНО быть: */
elog(LOG, "check background freezer socket");

/* Проверка 1: Валиден ли fd */
if (BgFreezerSock < 0 || fcntl(BgFreezerSock, F_GETFD) == -1) {
    elog(WARNING, "background freezer socket is invalid");
    restart_freezer();
    return;
}

/* Проверка 2: Является ли fd сокетом */
struct stat statbuf;
if (fstat(BgFreezerSock, &statbuf) < 0 || !S_ISSOCK(statbuf.st_mode)) {
    elog(WARNING, "background freezer socket is not a socket");
    restart_freezer();
    return;
}

/* Проверка 3: msgs указывает на валидную память */
if (msgs == NULL) {
    elog(WARNING, "message buffer is NULL");
    restart_freezer();
    return;
}

/* Только теперь безопасно */
len = recv(BgFreezerSock, msgs, sizeof(*msgs) * 10, MSG_PEEK);
```

## Почему `MSG_PEEK` особенно опасен

```c
/* MSG_PEEK читает данные НЕ удаляя их из буфера сокета */
len = recv(BgFreezerSock, msgs, sizeof(msgs), MSG_PEEK);

/* Если BgFreezerSock указывает на:
 * 1. ЗАКРЫТЫЙ сокет → EBADF (может обработаться)
 * 2. ФАЙЛ (не сокет) → ENOTSOCK (может обработаться)
 * 3. ПЕРЕИСПОЛЬЗОВАННЫЙ fd (другой сокет) → ЧУЖИЕ данные
 *    MSG_PEEK прочитает чужие данные → повреждение логики
 * 4. Освобождённый fd (use-after-free в ядре) → Kernel panic или SIGSEGV
 */
```

## Почему падает без логов

```c
void check_freezer_socket() {
    /* 1. Этот elog выполняется */
    elog(LOG, "check background freezer socket");
    
    /* 2. Здесь segfault ДО того как recv() вернёт ошибку */
    len = recv(BgFreezerSock, (char *) msgs, sizeof(msgs), MSG_PEEK);
    
    /* До сюда НЕ ДОХОДИТ */
    if (len < 0) {
        elog(WARNING, "background freezer could not read info message: %m");
        // %m печатает errno (Bad file descriptor)
    }
}
```

**Порядок событий:**
1. Процесс вызывает `recv(fd=9, buffer=0x3090d530, ...)`
2. Ядро проверяет fd=9 → находит, что file* указывает на освобождённую структуру
3. Ядро пытается скопировать данные в `buffer=0x3090d530`
4. Адрес `0x3090d530` не принадлежит процессу (память старого процесса освобождена)
5. **Page fault → SIGSEGV** на инструкции копирования внутри ядра
6. Процесс убивается, не успев вернуть `-1` и установить `errno`

## Что показывают ваши регистры

```
rdi = 0x9          → BgFreezerSock = 9
rcx = 0x3090d530   → msgs (указатель на буфер)
r12 = 0x3090d540   → возможно, msgs + 0x10 (следующая структура)
rip = 0x7ffe14d0574f → стек (не код!)
```

Это означает что в момент `recv()`:
1. fd=9 указывает на **освобождённый** сокет (use-after-free)
2. Ядро внутри `recv()` разыменовывает освобождённый `struct socket*`
3. Происходит переход по битому указателю внутри ядра
4. Возврат в userspace по испорченному адресу → `rip` в стеке

## Решение

```c
void safe_check_freezer_socket() {
    FreezerSharedState *state = get_shared_state();
    
    /* Всегда сбрасывать при старте нового процесса */
    if (BgFreezerSock >= 0 && getpid() != state->last_worker_pid) {
        elog(LOG, "new freezer process, resetting socket");
        BgFreezerSock = -1;
    }
    
    /* Создавать новый сокет при необходимости */
    if (BgFreezerSock < 0) {
        BgFreezerSock = create_freezer_socket();
        if (BgFreezerSock < 0) {
            elog(ERROR, "cannot create freezer socket");
            return;
        }
        state->freezer_sock = BgFreezerSock;  // Сохранить в shared memory
    }
    
    /* Проверить валидность */
    if (fcntl(BgFreezerSock, F_GETFD) == -1) {
        elog(WARNING, "freezer socket %d invalid: %m", BgFreezerSock);
        BgFreezerSock = -1;
        restart_freezer();
        return;
    }
    
    /* Выделить НОВЫЙ буфер в ЛОКАЛЬНОЙ памяти */
    struct FreezerMessage *local_msgs = palloc(sizeof(struct FreezerMessage) * 10);
    
    /* Не использовать msgs из shared memory */
    elog(LOG, "check background freezer socket");
    len = recv(BgFreezerSock, local_msgs, sizeof(*local_msgs) * 10, MSG_PEEK);
    
    if (len < 0) {
        elog(WARNING, "background freezer could not read: %m");
        restart_freezer();
    }
}
```

**Краткий ответ:** `BgFreezerSock` (fd=9) и `msgs` (указатель 0x3090d530) унаследованы из shared memory старого процесса. При вызове `recv()` fd уже закрыт/переиспользован, а буфер указывает на освобождённую память. Ядро падает при попытке записи в невалидный буфер, процесс получает SIGSEGV до возврата из `recv()` и установки `errno`.



### Примечание 3: использование GUC-переменная enable_background_freezer_worker

 + 1) С помощью строки "enable_background_freezer_worker = off" в файле postgresql.conf 
можно запретить запуск процесса (worker-а) *background freezer*.

Action: Собираем с enable_background_freezer_worker = off и смотрим что BF не запущен и ошибок при тестах нет.


 + 2) В функции инициализации UDP-сокета для *background freezer* (BgFreezerInit) в случае ошибки добавлено 
выставление переменной enable_background_freezer_worker=false. 
Это означает, что если мы не смогли нормально инициализировать UDP-сокет, 
то нам не нужно стартовать worker для background freezer, поскольку он всё равно не сможет корректно работать.

Action: Устанавливаем запрет на использование UDP в OS

```bash
# Список правил для UDP
sudo nft -a list ruleset | grep "udp"
```

```bash
# Запрет UDP, add table
sudo nft add table inet block_udp &
wait

# Запрет UDP, add chain
sudo nft "add chain inet block_udp input { type filter hook input priority 0; policy accept; }" &
wait

sudo nft "add chain inet block_udp output { type filter hook output priority 0; policy accept; }" &
wait

# Запрет UDP, add rule
sudo nft add rule inet block_udp input meta l4proto udp drop &
wait

sudo nft add rule inet block_udp output meta l4proto udp drop &
wait

# Посмотреть все правила таблицы inet block_udp с handles
sudo nft -a list table inet block_udp
```

```bash
# Проверить что блокировка UDP установлена
(
  # Слушаем UDP порт
  nc -ul 8888 & 
  pid=$!
  echo "pid : ${pid}"

  # Должно "подвиснуть" или отказать
  echo "test" | nc -u localhost 8888
  
  echo "sleep 10s ... "
  sleep 10
  kill -9 ${pid} && echo "[Kill] by pid : ${pid}"
)
ps aux | grep [8]888
```

Action: Собираем ПГ с enable_background_freezer_worker = on и запускаем тесты

```bash
# Action 1
export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"

    echo "sleep 10s ... "
    sleep 10
    
    test -n "$(coredumpctl --no-pager --since="2 minutes ago" 2>/dev/null)" && exit 0;
    
    # touch ~/stop1
    test -f ~/stop1 && exit 0;
  done   
)
cd -

rm ~/stop1
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```

Action: Тесты проходят успешно несколько итераций, не останавливая installcheck возвращаем доступность UDP

```bash
# удалить всю таблицу со всеми созданными правилами целиком
sudo nft delete table inet block_udp
```

Action: Тесты проходят успешно несколько итераций, не останавливая installcheck делаем рестарт сервера в паузу

```bash
export repo=~/task/17384/ent-master

cd ${repo}/build/install/ && (
  export log=./data/postgresql.logfile
  ./bin/pg_ctl restart -D ./data -l ${log}
)
cd -
ss -xlp | grep .s.PGSQL.
```

Action: Тесты проходят успешно несколько итераций

3) В случае, если в процессе работы worker-а возникает одна из трёх ошибок:
EBADF ("Bad File Descriptor") - закрыт, никогда не открывался, или принадлежит другому процессу, 
ENOTSOCK ("Socket operation on non-socket") - указывает на объект, который не является сокетом (файл, pipe, каталог, устройство и т.д.), 
EINVAL ("Invalid Argument")) - аргументы системного вызова некорректны (невалидный указатель буфера, отрицательный размер, неподдерживаемые флаги, или сокет не в том состоянии), 
то значение статической переменной socket_error выставляется в true и считается, что существует проблема с UDP-сокетом. 
И затем, при обработке ошибки в секции "if (sigsetjmp(local_sigjmp_buf, 1) != 0)" 
выполняется корректное закрытие worker-а с помощью вызова "proc_exit(0);".


Типы ошибок и способы их вызвать через GDB:

1. EBADF (9) — "Bad File Descriptor"
> Файловый дескриптор невалиден — закрыт, никогда не открывался, или принадлежит другому процессу.

**Как вызвать через GDB:**

```bash
# Закрыть fd до вызова recv()
gdb -p $PID -batch -ex "call (int)close(9)"

# Или закрыть все копии (если dup'ировался)
gdb -p $PID -batch -ex "
call (int)close(9)
call (int)close(10)
"
```

**Механика:** После `close(9)` ядро освобождает запись в файловой таблице процесса. 
Следующий `recv(9, ...)` находит пустую ячейку → `EBADF`.

---

2. ENOTSOCK (88) — "Socket operation on non-socket"
> Файловый дескриптор указывает на объект, который не является сокетом (файл, pipe, каталог, устройство и т.д.).

**Как вызвать через GDB:**

```bash
# Метод А: Подменить fd файлом
gdb -p $PID -batch -ex "
call (int)close(9)
call (int)dup2(open(\"/dev/null\", 0), 9)
"

# Метод Б: Открыть файл, который займёт fd=9
gdb -p $PID -batch -ex "
call (int)close(9)
set \$fd = (int)open(\"/etc/hostname\", 0)
"
# Если \$fd != 9, сделать dup2
gdb -p $PID -batch -ex "
if (\$fd != 9)
  call (int)dup2(\$fd, 9)
end
"

# Метод В: Через pipe (создаёт два fd)
gdb -p $PID -batch -ex "
call (int)close(9)
set \$pipefd = (int[2]){0, 0}
call (int)pipe(\$pipefd)
call (int)dup2(\$pipefd[0], 9)
call (int)close(\$pipefd[0])
call (int)close(\$pipefd[1])
"
```

**Механика:** `recv()` вызывает `sock->ops->recvmsg()`. Если `filp->f_op` не содержит сокетных операций → ядро проверяет тип → возвращает `ENOTSOCK`.

---

3. EINVAL (22) — "Invalid Argument"
> Аргументы системного вызова некорректны — невалидный указатель буфера, отрицательный размер, неподдерживаемые флаги, или сокет не в том состоянии.

**Как вызвать через GDB:**

```bash
# Метод А: Передать NULL как буфер
gdb -p $PID -batch -ex "call (int)recv(9, (void*)0, 1024, 0x2)"

# Метод Б: Передать невалидный адрес (например, 0x1)
gdb -p $PID -batch -ex "call (int)recv(9, (void*)0x1, 1024, 0x2)"

# Метод В: Передать отрицательный размер
gdb -p $PID -batch -ex "call (int)recv(9, buffer, -1, 0x2)"

# Метод Г: Невалидные флаги (неподдерживаемая комбинация)
gdb -p $PID -batch -ex "call (int)recv(9, buffer, 1024, 0xFFFFFFFF)"

# Метод Д: MSG_OOB без поддержки OOB данных
gdb -p $PID -batch -ex "call (int)recv(9, buffer, 1024, 0x1)"

# Метод Е: Записать -1 в BgFreezerSock (если глобальная переменная)
gdb -p $PID -batch -ex "call (int)memset(&BgFreezerSock, 0xFF, 4)"
```

**Механика:**
- `NULL` буфер → ядро проверяет `access_ok(VERIFY_WRITE, buf, len)` → `EINVAL`
- `len < 0` → валидация параметров → `EINVAL`
- Неподдерживаемые флаги → проверка `flags & ~(MSG_PEEK | MSG_OOB | ...)` → `EINVAL`

---

## Сводная таблица

| Ошибка | GDB команда | Что происходит |
|--------|------------|----------------|
| **EBADF** | `call (int)close(9)` | fd удаляется из таблицы процесса |
| **ENOTSOCK** | `call (int)dup2(open("/dev/null", 0), 9)` | fd указывает на файл вместо сокета |
| **EINVAL** | `call (int)recv(9, 0, 1024, 2)` | Буфер NULL, ядро не может записать данные |

## Проверка через переменные GDB

```bash
# Перед вызовом ошибки проверить текущее состояние
gdb -p $PID -batch -ex "
printf \"fd=9 valid: %d\\n\", (int)fcntl(9, 1)
printf \"fd=9 type: %d\\n\", (int)getsockopt(9, 1, 15, &type, &optlen)
"

# После вызова ошибки проверить errno
gdb -p $PID -batch -ex "
call (int)close(9)
call (int)recv(9, buffer, 1024, 0x2)
printf \"errno: %d\\n\", (int)__errno_location()[0]
"
```

**Примечание:** `MSG_PEEK` имеет значение `2` в Linux. Для вызова `recv()` с флагом `MSG_PEEK` используйте третий аргумент `0x2` (или `2`).


#### test 

```c++
/* 
   Патч для build/pgpro/src/backend/postmaster/bgfreezer.c 
   git diff > ~/task/17384/patch/test-v4.patch
*/

			elog(LOG, "BgFreezerMain: about to recv, BgFreezerSock=%d", BgFreezerSock);

			FILE*f;
			f=popen("echo 'background freezer' > /tmp/test-pipe && cat /tmp/test-pipe", "r");
			char b[32];
			fgets(b,32,f);
			elog(LOG, "BgFreezerMain: answer from /tmp/test-pipe: %s", b);
			/*fprintf(stdout, "Answer: %s", b);
			fflush(stdout);*/
			pclose(f);

            /* build/pgpro/src/backend/postmaster/bgfreezer.c:594 */
			len = recv(BgFreezerSock, (char *) msgs, sizeof(msgs), 0);
			
			int saved_errno = errno;
            elog(LOG, "BgFreezerMain: fcntl=%d, len = %d, errno = %d", fcntl(BgFreezerSock, F_GETFD), len, saved_errno);
}

```

Action: запускаем скрипт обработки сообщений /tmp/test-pipe

```bash
# Создаём именованный pipe
mkfifo /tmp/test-pipe

# Bash скрипт-обработчик
action='off'
while true; do
  if read line < /tmp/test-pipe; then
    echo "[Received] $(date +%Y-%m-%d) $(date +%T.%6N) : ${line}"
    
    # echo 'start' > /tmp/test-pipe && cat /tmp/test-pipe
    [[ ${line} == 'start' ]] && { action='on'; echo "Set action as : ${action}" > /tmp/test-pipe; }
    # echo 'stop' > /tmp/test-pipe && cat /tmp/test-pipe
    [[ ${line} == 'stop' ]] && { action='off'; echo "Set action as : ${action}" > /tmp/test-pipe; }
    # echo 'exit' > /tmp/test-pipe && cat /tmp/test-pipe
    [[ ${line} == 'exit' ]] && { action='off'; echo "Set action as : ${action} and [EXIT]" > /tmp/test-pipe; break; }
    
      
    [[ ${line} == 'background freezer' && ${action} == 'on' ]] && (
      [[ "$( pgrep -f "background freezer" | wc -l)" == 1 ]] && (
        pid=$(pgrep -f "background freezer")
        [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
          fd=$(ls -l /proc/${pid}/fd/ | grep socket | sed -n 's/.* \([0-9]\+\) ->.*/\1/p')
          [[ -n "${fd}" && "${fd}" =~ ^[0-9]+$ ]] && (
            echo "$(date +"%Y-%m-%d, %H:%M:%S.%3N"), fd : ${fd}, pid : ${pid}" >> ~/17384.result
            # 2 = SHUT_RDWR
            gdb -p ${pid} -batch \
                -ex "handle SIGUSR1 noprint nostop pass" \
                -ex "call (int)close((int)${fd})" \
                -ex "call (int)dup2(open(\"/dev/null\", 0), (int)${fd})" \
                -ex 'detach' \
            && echo "[Down] Udp socket fd : ${fd} shutdown by pid : <${pid}>"
          ) || echo "[None] Udp socket"
        ) || echo "[None] Background freezer"
      ) || echo "[Many] Background freezer (is not one)"
        
      # Отправить ответ обратно
      echo -e "Action [ON] : $(date +%Y-%m-%d) $(date +%T.%6N) \n" > /tmp/test-pipe
      
      echo "sleep 10s ... "
      sleep 10
    )
    [[ ${line} == 'background freezer' && ${action} == 'off' ]] && { 
        echo -e "Action [OFF] : $(date +%Y-%m-%d) $(date +%T.%6N) \n" > /tmp/test-pipe; 
      }
  fi
done
rm /tmp/test-pipe && echo "rm /tmp/test-pipe"
```

Action: Собираем ПГ с enable_background_freezer_worker = on и запускаем тесты


```bash
# Action 1
export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"

    echo "sleep 10s ... "
    sleep 10
    
    test -n "$(coredumpctl --no-pager --since="2 minutes ago" 2>/dev/null)" && exit 0;
    
    # touch ~/stop1
    test -f ~/stop1 && exit 0;
  done   
)
cd -

rm ~/stop1
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```

Action: Посылаем в /tmp/test-pipe сигнал запуска процесса по изменению работоспособности сокета, ждем сегфолд

```bash
echo 'start' > /tmp/test-pipe && cat /tmp/test-pipe
```

```text
Кратко: Segfault из-за того, что close(9) в GDB был прерван сигналом SIGUSR1 (ProcSignalBarrier от postmaster), 
в результате fd=9 остался в неопределённом состоянии. Последующий dup2() и recv() на повреждённом fd + висячие указатели 
из shared memory → SIGSEGV.

В PostgreSQL SIGUSR1 используется для:

ProcSignalBarrier — синхронизация между процессами, уведомления от других backend-процессов

В логе было:

text
09:53:04.971 - still waiting for backend with PID 34389 to accept ProcSignalBarrier
Postmaster ждал, пока freezer примет ProcSignalBarrier (через SIGUSR1). 
Freezer висел в popen() → не обрабатывал сигнал → postmaster отправил SIGUSR1 принудительно.

Цепочка segfault
text
1. PID 34478 висит в popen()
2. Postmaster отправляет ProcSignalBarrier → SIGUSR1
3. SIGUSR1 доставлен процессу
4. Но процесс под ptrace (GDB), сигнал перехвачен GDB
5. GDB в этот момент выполняет close(9)
6. close() прерван SIGUSR1
7. fd=9 в неопределённом состоянии
8. GDB продолжает: dup2(open("/dev/null", 0), 9)
   → dup2() на повреждённый fd → состояние гонки в ядре
9. GDB detach
10. Процесс возвращается из popen()
11. recv(9, msgs, ...) → fd=9 повреждён + msgs из shared memory → SIGSEGV

Блокировать SIGUSR1 на время GDB, добавив

-ex "handle SIGUSR1 noprint nostop pass" 

Результат: ENOTSOCK будет вызываться контролируемо, без гонки сигналов и segfault.

Проверяем гипотезу ....
```




4) После закрытия worker-а в postmaster осуществляется перезапуск worker-а с помощью вызова "StartChildProcess(B_BG_FREEZER)".
   Но если сокет действительно повреждён, то простой перезапуск worker-а ничего не даст, 
   worker всё равно не сможет работать с повреждённым UDP-сокетом. 
   Поэтому вызов "StartChildProcess(B_BG_FREEZER)" делается из функции StartChildBgfreezerProcess, 
   в которой также проверяется (и при необходимости - исправляется) состояние UDP-сокета в функции BgFreezerReInit.

5) Функция BgFreezerReInit делает следующее:
вначале мы тестируем сокет BgFreezerSock с помощью вызова recv(..., MSG_PEEK), где флаг MSG_PEEK запрещает реальное чтение из сокета. 
Если при этом ошибки нет, то далее просто запускается worker background freezer-а. 
Если же возникает одна из трёх ошибок, которые перечислены в п. 3, 
то выполняется попытка закрыть и заново инициализировать UDP-сокет с помощью вызова BgFreezerInit(). 
И, как отмечалось в п. 2, в случае неудачи выставляется enable_background_freezer_worker=false 
и мы больше не будем пытаться запускать worker. 
Если же BgFreezerInit() отработает корректно, worker будет запущен.


```bash
watch -n 1 "ps aux | grep [p]ostgres:"
```

```bash
# Дата и время запуска по pid
date -d @$(stat -c %Y /proc/74766/cmdline) +%Y-%m-%d\T%T.%6N
```


