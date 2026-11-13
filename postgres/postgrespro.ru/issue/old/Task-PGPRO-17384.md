
#### Для отчета на Jira

Вместо ```bash ... ``` используем:

{code:bash}
{code}



#### Скрипты действий.

```bash
# Build
# ----------------------------------------------------------------------------------------------------------------------
export repo=~/task/17384/ent-master  up=origin/17384-ent-master  port=5432  patch=~/task/17384/patch/test-v4.patch
# ----------------------------------------------------------------------------------------------------------------------

mkdir -p ${repo}
cd ${repo} && (
  echo "repo : $(pwd)"
  
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && \
    (kill -9 ${pid} && echo "kill pid [${pid}] by socket .s.PGSQL.${port}")
    
  (ls -A . 1>/dev/null 2>&1) && \
    (test -z "$(ls -A . )" && (git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git . ))
  
  # git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${up}
  git --no-pager log -n 5 --date=iso --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
    
  git apply --check ${patch} && (git apply ${patch} && echo "git apply ${patch}") || exit 0
    
  mkdir -p build
  cd build && (
    echo "configure ..."
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-ggdb -Og" ./../configure \
      --enable-debug --enable-tap-tests --enable-cassert \
      --prefix=$(pwd)/install --with-pgport=${port} \
      --quiet
    
    echo "install ..."
    make -sj$(nproc) install-world-bin
  
    cd install && (
      test -d ./data || ./bin/initdb -D ./data -k
      
      export log=./data/postgresql.log
      export conf=./data/postgresql.conf
      
      echo "postgresql.conf ..."
      { 
        echo "enable_background_freezer_worker = on"
      } >> ${conf}
  
      sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
      sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}
     
      sed -n '/^log_min_messages/{=;p}' ${conf}
      sed -n '/^log_min_error_statement/{=;p}' ${conf}
      sed -n '/^enable_background_freezer_worker/{=;p}' ${conf}
                  
      ./bin/pg_ctl start -D ./data -l ${log}
      ./bin/psql --pset=pager=off \
                 -d "postgres" \
                 -c "select pg_backend_pid(), version();"
      # Не останавливаем для проведения installcheck
      # ./bin/pg_ctl stop -D ./data
    )
  ) 
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```

```bash
# Check
export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    echo "sleep 10s ... "
    sleep 10
    test -n "$(coredumpctl --no-pager --since="2 minutes ago" 2>/dev/null)" && exit 0;
    test -f ~/stop1 && exit 0;
  done   
)
cd -
rm ~/stop1
coredumpctl --no-pager --since="2 minutes ago"
```

```bash
# Restart
export repo=~/task/17384/ent-master

cd ${repo}/build/install/ && (
  export log=./data/postgresql.log
  ./bin/pg_ctl restart -D ./data -l ${log}
)
cd -
ss -xlp | grep .s.PGSQL.
```

```bash
# Stop
export repo=~/task/17384/ent-master

cd ${repo}/build/install/ && (./bin/pg_ctl stop -D ./data)
cd -
```


```bash
# Pipe
mkfifo /tmp/test-pipe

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

```text
# Patch
diff --git a/src/backend/postmaster/bgfreezer.c b/src/backend/postmaster/bgfreezer.c
index d675db7562e..eee7cde4f61 100644
--- a/src/backend/postmaster/bgfreezer.c
+++ b/src/backend/postmaster/bgfreezer.c
@@ -590,9 +590,18 @@ BgFreezerMain(const void *startup_data, size_t startup_data_len)
 #ifdef WIN32
                        pgwin32_noblock = 1;
 #endif
+                       elog(LOG, "BgFreezerMain: 1, BgFreezerSock=%d", BgFreezerSock);
 
-                       len = recv(BgFreezerSock, (char *) msgs, sizeof(msgs), 0);
+                       FILE*f;
+                       f=popen("echo 'background freezer' > /tmp/test-pipe && cat /tmp/test-pipe", "r");
+                       char b[128];
+                       fgets(b,128,f);
+                       elog(LOG, "BgFreezerMain: answer from /tmp/test-pipe: %s", b);
+                       pclose(f);
 
+                       len = recv(BgFreezerSock, (char *) msgs, sizeof(msgs), 0);
+                       int saved_errno = errno;
+                       elog(LOG, "BgFreezerMain: 2, len = %d, errno = %d", len, saved_errno);
 #ifdef WIN32
                        pgwin32_noblock = 0;
 #endif

```


#### Тест кейсы

Выполнены по Примечание 3: использование GUC-переменная enable_background_freezer_worker

1) С помощью строки "enable_background_freezer_worker = off" в файле postgresql.conf
   можно запретить запуск процесса (worker-а) *background freezer*.

Action: Выполняем `#Build` с `enable_background_freezer_worker = off`, запускаем `#Check`
Check: BF не запущен, ошибок в тестах нет.

2) В функции инициализации UDP-сокета для *background freezer* (BgFreezerInit) в случае ошибки добавлено
   выставление переменной enable_background_freezer_worker=false.
   Это означает, что если мы не смогли нормально инициализировать UDP-сокет,
   то нам не нужно стартовать worker для background freezer, поскольку он всё равно не сможет корректно работать.

Action: Устанавливаем запрет на использование UDP в OS

```bash
# Посмотреть список существующих правил для UDP
sudo nft -a list ruleset | grep "udp"
```

```bash
# Запрет UDP
sudo nft add table inet block_udp &
wait
sudo nft "add chain inet block_udp input { type filter hook input priority 0; policy accept; }" &
wait
sudo nft "add chain inet block_udp output { type filter hook output priority 0; policy accept; }" &
wait
sudo nft add rule inet block_udp input meta l4proto udp drop &
wait
sudo nft add rule inet block_udp output meta l4proto udp drop &
wait

# Посмотреть все правила таблицы inet block_udp
sudo nft -a list table inet block_udp
```

```bash
# Проверить что блокировка UDP установлена
(
  # Слушаем UDP порт
  nc -ul 8888 & 
  pid=$!
  echo "pid : ${pid}"
  echo "test message" | nc -u localhost 8888
  echo "sleep 10s ... "
  sleep 10
  kill -9 ${pid} && echo "kill by pid : ${pid}"
)
ps aux | grep [8]888
```

Action: Выполняем `#Build` с `enable_background_freezer_worker = on`, запускаем `#Check`
Check: BF не запущен `ps aux | grep "[b]ackground freezer"`, ошибок в тестах нет несколько итераций.

Action: Не останавливая `#Check` возвращаем доступность UDP:
```bash
# удалить таблицу со всеми созданными правилами целиком
sudo nft delete table inet block_udp
```
Check: BF не запущен `ps aux | grep "[b]ackground freezer"`, ошибок в тестах нет несколько итераций.

Action: Не останавливая `#Check` в паузу делаем рестарт сервера `#Restart`.
Check: BF запускается `ps aux | grep "[b]ackground freezer"` и ошибок в тестах нет несколько итераций


3) В случае, если в процессе работы worker-а возникает одна из трёх ошибок:
   EBADF ("Bad File Descriptor") - закрыт, никогда не открывался, или принадлежит другому процессу,
   ENOTSOCK ("Socket operation on non-socket") - указывает на объект, который не является сокетом (файл, pipe, каталог, устройство и т.д.),
   EINVAL ("Invalid Argument")) - аргументы системного вызова некорректны (невалидный указатель буфера, отрицательный размер, неподдерживаемые флаги, или сокет не в том состоянии),
   то значение статической переменной socket_error выставляется в true и считается, что существует проблема с UDP-сокетом.
   И затем, при обработке ошибки в секции "if (sigsetjmp(local_sigjmp_buf, 1) != 0)"
   выполняется корректное закрытие worker-а с помощью вызова "proc_exit(0);".

Action: Запускаем `#Pipe` обработки сообщений, выполняем `#Build` с `enable_background_freezer_worker = on` 
        и примененным `#Patch`, запускаем `#Check`
Check: BF запускается `ps aux | grep "[b]ackground freezer"` и ошибок в тестах нет несколько итераций

Action: Посылаем в /tmp/test-pipe сигнал запуска процесса по изменению работоспособности сокета

```bash
echo 'start' > /tmp/test-pipe && cat /tmp/test-pipe
```

Check: BF многократно перезапускается `ps aux | grep "[b]ackground freezer"` и ошибок в тестах нет несколько итераций

Основные стратегии создания ошибок на сокете:

**EBADF** `call (int)close(9)` - fd удаляется из таблицы процесса
**ENOTSOCK** `call (int)dup2(open("/dev/null", 0), 9)` - fd указывает на файл вместо сокета,
**EINVAL** `call (int)recv(9, (void*)0, 1024, 0x2)` - буфер NULL, ядро не может записать данные

```text
Важно! 
При проведении манипуляций с файловым дескриптором через gdb, блокировать сигнал SIGUSR1 от postmaster, 
добавив `-ex "handle SIGUSR1 noprint nostop pass"` в цепочку действий.

Иначе будет Segfault из-за того, что close(9) в GDB может быть прерван сигналом SIGUSR1 (ProcSignalBarrier от postmaster), 
в результате fd=9 остается в неопределённом состоянии. Последующий dup2() и recv() на повреждённом fd + висячие указатели 
из shared memory -> SIGSEGV.

В PostgreSQL SIGUSR1 используется для ProcSignalBarrier — синхронизация между процессами, уведомления от других backend-процессов

Цепочка segfault
text
1. PID BF висит в popen()
2. Postmaster отправляет ProcSignalBarrier → SIGUSR1
3. SIGUSR1 доставлен процессу
4. Но процесс под ptrace (GDB), сигнал перехвачен GDB
5. GDB в этот момент выполняет close(9)
6. close() прерван SIGUSR1
7. fd=9 в неопределённом состоянии
8. GDB продолжает: dup2(open("/dev/null", 0), 9)
   -> dup2() на повреждённый fd → состояние гонки в ядре
9. GDB detach
10. Процесс возвращается из popen()
11. recv(9, msgs, ...) -> fd=9 повреждён + msgs из shared memory -> SIGSEGV
```

Пункты 4) и 5) вариации с размещением кода `#Patch` в функциях BgFreezerReInit, BgFreezerInit.





EINVAL (22) — "Invalid Argument"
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
    test -f ~/stop1 && exit 0;
  done   
)
cd -
rm ~/stop1
coredumpctl --no-pager --since="2 minutes ago"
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


