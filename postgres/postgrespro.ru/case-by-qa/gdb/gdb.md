

(gdb) info proc mappings
Start Addr         End Addr           Size               Offset             Perms File
0x000055a870c9a000 0x000055a8712d0000 0x636000           0x0                r-xp  /home/jomikk/issue/18174/ent-master/build/install/bin/postgres
0x000055a8712d0000 0x000055a8716f6000 0x426000           0x636000           r--p  /home/jomikk/issue/18174/ent-master/build/install/bin/postgres
0x000055a8716f6000 0x000055a87171b000 0x25000            0xa5c000           r--p  /home/jomikk/issue/18174/ent-master/build/install/bin/postgres
0x000055a87171b000 0x000055a87173b000 0x20000            0xa81000           rw-p  /home/jomikk/issue/18174/ent-master/build/install/bin/postgres
...


```text
Важно! 
При проведении манипуляций через gdb, блокировать сигнал SIGUSR1 от postmaster, 
добавив `-ex "handle SIGUSR1 noprint nostop pass"` в цепочку действий.

Иначе будет Segfault из-за того, что -ex "действия" в GDB может быть прерван сигналом SIGUSR1 (ProcSignalBarrier от postmaster), 
в результате возникает неопределённое состояние. Последующий висячие указатели 
из shared memory -> SIGSEGV.

В PostgreSQL SIGUSR1 используется для ProcSignalBarrier — синхронизация между процессами, уведомления от других backend-процессов

```
```bash
(
  ppid=$(ps -o ppid= -p $(pgrep -f "[p]ostgres:") | sed -n 's/^[[:space:]]*//p' | sort -u)
  echo "$(ps -o pid,cmd -p ${ppid})"
  [[ -n "${ppid}" && "${ppid}" =~ ^[0-9]+$ ]] && (
    echo "gdb -p ${ppid} -batch -ex ... "
    gdb -p ${ppid} -batch -ex "print enable_part_by_ref"
  )
  for pid in $(ps -o pid= -p $(pgrep -f "[p]ostgres:") | sed -n 's/^[[:space:]]*//p'); do
    echo "$(ps -o pid,cmd -p ${pid})"
    [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (
      echo "gdb -p ${pid} -batch -ex ... "
      gdb -p ${pid} -batch \
          -ex "handle SIGUSR1 noprint nostop pass" \
          -ex "print enable_part_by_ref" \
          -ex "set enable_part_by_ref=1" \
          -ex 'detach'
    )
  done
)
```
Если собрать без отладочных символов gdb, то стратегия немного поменяется:
CFLAGS="-std=gnu17 -O2" ./configure --disable-debug

```text
(gdb) info variables enable_part_by_ref
All variables matching regular expression "enable_part_by_ref":

Non-debugging symbols:
0x0000000000e362f4  enable_part_by_ref
(gdb) x/b 0x0000000000e362f4
0xe362f4 <enable_part_by_ref>:  0
(gdb) set {char}0x0000000000e362f4=1
(gdb) x/b 0x0000000000e362f4
0xe362f4 <enable_part_by_ref>:  1


$ gdb -p 298154
(gdb) info inferior
  Num  Description       Connection           Executable        
* 1    process 298154    1 (native)           /home/jomikk/issue/18174/ent-master/build/install/bin/postgres 
(gdb) 
```



## Test 1

См. `postgrespro.ru/Task-PGPRO-17384.md`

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
          gdb -p ${pid} -batch \
              -ex "handle SIGUSR1 noprint nostop pass" \
              -ex "call (int)close((int)${fd})" -ex 'detach' \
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

