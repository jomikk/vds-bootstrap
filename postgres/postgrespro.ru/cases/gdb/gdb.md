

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


## Help

(gdb) info proc mappings
Start Addr         End Addr           Size               Offset             Perms File
0x000055a870c9a000 0x000055a8712d0000 0x636000           0x0                r-xp  /home/jomikk/issue/18174/ent-master/build/install/bin/postgres
0x000055a8712d0000 0x000055a8716f6000 0x426000           0x636000           r--p  /home/jomikk/issue/18174/ent-master/build/install/bin/postgres
0x000055a8716f6000 0x000055a87171b000 0x25000            0xa5c000           r--p  /home/jomikk/issue/18174/ent-master/build/install/bin/postgres
0x000055a87171b000 0x000055a87173b000 0x20000            0xa81000           rw-p  /home/jomikk/issue/18174/ent-master/build/install/bin/postgres


# Поиск в исполняемом сегменте (rx)
(gdb) find 0x000055a870c9a000, 0x000055a8712d0000, "reference"

# Поиск в read-only данных (r--)
(gdb) find 0x000055a8712d0000, 0x000055a8716f6000, "reference"

# Поиск по всей памяти бинарника
(gdb) find 0x000055a870c9a000, 0x000055a87173b000, "reference"



# Вариант 1: Не нажимать Enter без команды
# Просто ждите приглашения (gdb)

# Вариант 2: Отключить повтор команд
(gdb) set repeat off

# Вариант 3: Всегда давать явную команду
(gdb) continue  # или другую команду





(gdb) break src/backend/access/nbtree/nbtpage.c:3171
Breakpoint 1 at 0x4b1476: file /home/jomikk/issue/18154/ent/build/../src/backend/access/nbtree/nbtpage.c, line 3171.
(gdb)

(gdb) break pg_backend_pid
Breakpoint 5 at 0xb62eea: file /home/jomikk/issue/18154/ent/build/../src/backend/utils/adt/pgstatfuncs.c, line 676.
(gdb) с



(gdb) c
Continuing.

Breakpoint 1, IndexAddBlocks (relation=0x7f9ed8fa4108)
at /home/jomikk/issue/18154/ent/build/../src/backend/access/nbtree/nbtpage.c:3171
3171            if (enable_btree_bulk_extension)
(gdb) print enable_btree_bulk_extension
$1 = true
(gdb) n
3173                    if (!RELATION_IS_LOCAL(relation))
(gdb) print relation
$2 = (Relation) 0x7f9ed8fa4108
(gdb)
$3 = (Relation) 0x7f9ed8fa4108
(gdb) print *relation
$4 = {rd_locator = {spcOid = 1663, dbOid = 5, relNumber = 16395}, rd_smgr = 0x952f218, rd_refcnt = 1, rd_backend = -1,
rd_islocaltemp = false, rd_isnailed = false, rd_isvalid = true, rd_indexvalid = false, rd_statvalid = false, rd_createSubid = 0,
rd_newRelfilelocatorSubid = 0, rd_firstRelfilelocatorSubid = 0, rd_droppedSubid = 0, rd_rel = 0x7f9ed8f9f958,
rd_att = 0x7f9ed8f93558, rd_id = 16395, rd_lockInfo = {lockRelId = {relId = 16395, dbId = 5}}, rd_rules = 0x0, rd_rulescxt = 0x0,
trigdesc = 0x0, rd_rsdesc = 0x0, rd_fkeylist = 0x0, rd_fkeyvalid = false, rd_partkey = 0x0, rd_partkeycxt = 0x0,
rd_partdesc = 0x0, rd_pdcxt = 0x0, rd_partdesc_nodetached = 0x0, rd_pddcxt = 0x0, rd_partdesc_nodetached_xmin = 0,
rd_partcheck = 0x0, rd_partcheckvalid = false, rd_partcheckcxt = 0x0, rd_indexlist = 0x0, rd_pkindex = 0,
rd_ispkdeferrable = false, rd_replidindex = 0, rd_statlist = 0x0, rd_attrsvalid = 0 '\000', rd_keyattr = 0x0, rd_pkattr = 0x0,
rd_idattr = 0x0, rd_hotblockingattr = 0x0, rd_summarizedattr = 0x0, rd_pubdesc = 0x0, rd_options = 0x0, rd_amhandler = 330,
rd_tableam = 0x0, rd_toastcachecxt = 0x0, rd_toastcache = 0x0, rd_index = 0x7f9ed8fa4970, rd_indextuple = 0x7f9ed8fa4928,
rd_indexcxt = 0x9560240, rd_indam = 0x9560360, rd_opfamily = 0x9560470, rd_opcintype = 0x9560488, rd_support = 0x95604a0,
rd_supportinfo = 0x94656a8, rd_indoption = 0x94658d0, rd_indexprs = 0x0, rd_indpred = 0x0, rd_exclops = 0x0, rd_exclprocs = 0x0,
rd_exclstrats = 0x0, rd_indcollation = 0x94658b8, rd_opcoptions = 0x94658e8, rd_amcache = 0x0, rd_fdwroutine = 0x0,
rd_toastoid = 0, pgstat_enabled = true, pgstat_info = 0x9563e28}
(gdb) print *relation.pgstat_info
$5 = {id = 16395, shared = false, trans = 0x0, counts = {numscans = 0, tuples_returned = 0, tuples_fetched = 0,
tuples_inserted = 0, tuples_updated = 0, tuples_deleted = 0, tuples_hot_updated = 0, tuples_newpage_updated = 0,
truncdropped = false, delta_live_tuples = 0, delta_dead_tuples = 0, changed_tuples = 0, blocks_fetched = 2, blocks_hit = 1,
rev_all_visible_pages = 0, rev_all_frozen_pages = 0, vacuum_ext = {total_blks_read = 0, total_blks_hit = 0,
total_blks_dirtied = 0, total_blks_written = 0, blks_fetched = 0, blks_hit = 0, wal_records = 0, wal_fpi = 0, wal_bytes = 0,
blk_read_time = 0, blk_write_time = 0, delay_time = 0, system_time = 0, user_time = 0, total_time = 0, interrupts = 0,
type = PGSTAT_EXTVAC_INVALID, {heap = {pages_scanned = 0, pages_removed = 0, pages_frozen = 0, pages_all_visible = 0,
tuples_deleted = 0, tuples_frozen = 0, dead_tuples = 0, index_vacuum_count = 0}, index = {pages_deleted = 0,
tuples_deleted = 0}}}}, relation = 0x7f9ed8fa4108}
(gdb) print relation->rd_rel
$6 = (Form_pg_class) 0x7f9ed8f9f958
(gdb) print *relation->rd_rel
$7 = {oid = 16395, relname = {data = "idx_test", '\000' <repeats 55 times>}, relnamespace = 2200, reltype = 0, reloftype = 0,
relowner = 10, relam = 403, relfilenode = 16395, reltablespace = 0, relpages = 1, reltuples = 0, relallvisible = 0,
relallfrozen = 0, reltoastrelid = 0, relhasindex = false, relisshared = false, relpersistence = 112 'p', relkind = 105 'i',
relnatts = 1, relchecks = 0, relhasrules = false, relhastriggers = false, relhassubclass = false, relrowsecurity = false,
relforcerowsecurity = false, relispopulated = true, relreplident = 110 'n', relispartition = false, relrewrite = 0,
relfrozenxid = 0, relminmxid = 0}
(gdb) print *relation->rd_rel->relname
❌️ Structure has no component named operator*.
(gdb) print relation->rd_rel->relname
$8 = {data = "idx_test", '\000' <repeats 55 times>}
(gdb) 





```bash
# sudo -u postgres - переключиться на пользователя postgres
# Проверить, можно ли установить брекпоинт на бинарный файл с отладочными символами.
# -batch (неинтерактивный режим)
gdb -batch \
    -ex "file /home/jomikk/issue/19468/ent/build/contrib/amcheck/amcheck.so" \
    -ex "directory /home/jomikk/issue/19468/ent/contrib/amcheck" \
    -ex "break verify_nbtree.c:2809" \
    -ex "quit"
    
gdb -batch \
    -ex "file /home/jomikk/issue/19468/ent/build/install/lib/postgresql/amcheck.so" \
    -ex "directory /home/jomikk/issue/19468/ent/contrib/amcheck" \
    -ex "break verify_nbtree.c:2809" \
    -ex "quit"
```

```bash
gdb ${repo} amcheck_core.dump

```


```bash
#!/usr/bin/env bash
set -euo pipefail

# target="atx_reindex_probe_k_idx"
target="atx_reindex_probe_pkey"

psql=("${install}/bin/psql" -X -v ON_ERROR_STOP=1 -d postgres)

run_amcheck_or_stop() {
  echo "amcheck $1: select bt_index_check('${target}', true)"
  set +e

  # Test 1
  #  ${psql[@]} -c "select pg_sleep(10); select bt_index_check('${target}'::regclass, true);"
  #  local rc=$?
  #  set -e
  #  if [[ "$rc" -ne 0 ]]; then
  #    echo "AMCHECK FAILED during $1."
  #    touch /tmp/stop
  #    sleep 1
  #    rm /tmp/stop /tmp/err
  #    exit 1
  #  fi

  # Test 2
  PGAPPNAME="test1234" \
  ${psql[@]} -c "select pg_sleep(10); select bt_index_check('${target}'::regclass, true);" &

  PSQL_PID=$!
  echo "psql PID: $PSQL_PID"

  # Ждём, пока бэкенд создастся
  sleep 2

  # Находим PID бэкенда по application_name
  BACKEND_PID=$(${psql[@]} -t -c "
    SELECT pid FROM pg_stat_activity WHERE application_name = 'test1234' AND pid <> pg_backend_pid();
  " | xargs)

  echo "Backend PID: $BACKEND_PID"

  timeout --foreground --kill-after=5 15 \
    gdb -p "$BACKEND_PID" \
        # Отключает все confirm-вопросы 
        -ex "set confirm off" \
        # Просто добавляет символы из amcheck.so к уже загруженным
        -ex "add-symbol-file ${install}/lib/postgresql/amcheck.so" \
        # directory — команда GDB, которая добавляет путь в список поиска исходных файлов.
        -ex "directory ${repo}/contrib/amcheck" \
        # Установили брекпоинт в ожидаемое место
        -ex "break verify_nbtree.c:2809" \
        # Продолжаем, пока не остановимся на брекпоинте (тут попали там где возникает ошибка)
        -ex "continue" \
        # Делаем кордамп
        -ex "gcore ${repo}/../amcheck_core.dump" \
        -ex "thread apply all bt full" \
        -ex "quit || echo 'GDB exit by timeout...'"

  wait $PSQL_PID
  PSQL_EXIT_CODE=$?

  set -e
  if [[ $PSQL_EXIT_CODE -ne 0 ]]; then
    echo "AMCHECK FAILED during $1."
    touch /tmp/stop
    sleep 1
    rm /tmp/stop
    exit 1
  fi
}

echo "Preparing schema."
${psql[@]} <<'SQL'
create extension if not exists amcheck;

drop table if exists atx_reindex_probe cascade;
create table atx_reindex_probe (i serial primary key, k integer);
create index atx_reindex_probe_k_idx on atx_reindex_probe(k);

create or replace function atx_probe_insert()
    returns void
    language plpgsql
as $$
begin
    begin autonomous
      insert into atx_reindex_probe(k) values (1);
    end;
end;
$$;
SQL

(
 while true; do
   # Increasing the pause slows down the fall
   ${psql[@]} -c "select atx_probe_insert(); -- select pg_sleep(500/1000.0);";
   test -f /tmp/stop && exit 0;
 done;
) &>/dev/null &

for item in $(seq 1 1000); do
  run_amcheck_or_stop "before_reindex_${item}"
    echo "Item ${item}:"
    ${psql[@]} -c "reindex index concurrently ${target};"
  run_amcheck_or_stop "after_reindex_${item}"
done

echo "No error after all REINDEX runs. Stopping writers."
touch /tmp/stop
sleep 1
rm /tmp/stop
exit 0

```


```text
Временная шкала для 
$ timeout --foreground --kill-after=5 15 \
    gdb -p "$BACKEND_PID" ...

t=0    → Запуск gdb
t=15   → Основной таймаут истёк → timeout посылает SIGTERM gdb
t=15-20 → GDB имеет 5 секунд на корректное завершение (SIGTERM)
t=20   → --kill-after=5 истёк → timeout посылает SIGKILL (безусловное убийство)
```



Для просмотра в реальном времени, 
как и чем заполняется память процесса PostgreSQL при старте и работе, 
в GDB и в самой экосистеме PostgreSQL есть несколько инструментов: 
от расширений, рисующих карты памяти в терминале, до специализированных Python-скриптов для дерева MemoryContext.

1. Универсальные расширения GDB для визуализации памяти (TUI / карты)

Если нужно наглядно видеть дампы адресов, регистры, указатели и границы выделенных блоков 
в виде псевдографики прямо в консоли GDB:
• GEF (GDB Enhanced Features) или pwndbg — самые популярные надстройки над GDB (написаны на Python, ставятся в одну строку в .gdbinit).
• В GEF команда xinfo <адрес> и dereference (или telescope) визуально разворачивают цепочки указателей (показывая, куда ссылается структура, в каком сегменте памяти — heap, stack, mmap / Shared Memory — она лежит и какие строки/значения внутри).
• В pwndbg команда vis_heap_chunks рисует цветную ASCII-карту кучи (heap), наглядно показывая границы чанков, их размеры и чем именно заполнены байты внутри.
• GDB Dashboard — легкий скрипт (один файл .gdbinit), который разбивает окно терминала на панели: исходный код, стек вызовов, переменные и панель дампа памяти (memory watch), которая автоматически перерисовывается на каждом шаге (next/step), подсвечивая изменившиеся байты.

2. Специализированные средства для визуализации памяти именно PostgreSQL

Поскольку PostgreSQL управляет памятью не напрямую через malloc, 
а через собственное дерево контекстов (MemoryContext -> AllocSet -> AllocBlock -> MemoryChunk) 
и сегмент общей памяти (Shmem), стандартные визуализаторы кучи видят только сырые 8-килобайтные блоки. 

Чтобы видеть смысловое заполнение памяти PostgreSQL, используют три инструмента:

А. Встроенный дамп дерева контекстов прямо из GDB (MemoryContextStats)

В любой точке останова (breakpoint) в GDB вы можете вызвать внутреннюю функцию PostgreSQL:

(gdb) call MemoryContextStats(TopMemoryContext)

PostgreSQL мгновенно выведет в stderr (в postgresql.log) полное иерархическое дерево всех контекстов памяти 
на данный момент с точным количеством байт и блоков в каждом узле (TopMemoryContext, PostmasterContext, CacheMemoryContext, MessageContext и т.д.).

Б. Готовый Python-плагин для GDB (pg_gdb / MemoryContext walker)

В сообществе разработчиков PostgreSQL используются Python-скрипты для GDB (например, из репозитория pg_gdb или gdb-pg), которые добавляют в GDB команды для обхода TopMemoryContext и распечатки списков AllocBlockData и AllocSetContext с их именами и размерами прямо в консоли отладчика без записи в лог сервера.

В. Просмотр Shared Memory (ShmemIndex) при старте postmaster

Если нужно увидеть, чем заполняется общая память (Shared Memory) внутри функции CreateSharedMemoryAndSemaphores():

1. Поставьте брейкпоинт на ShmemInitStruct (b ShmemInitStruct).
2. На каждом срабатывании смотрите аргументы name и size (p name, p size) — вы вживую увидите, 
   как по очереди создаются и заполняются Buffer Descriptors, Buffer Blocks, Lock Table, ProcArray, WAL Buffers и структуры расширений (pgpro_ofi_replication).
3. Внешние визуализаторы (если хочется графиков во времени, а не пошагово в GDB)

Если цель — увидеть динамику роста и структуру памяти при старте и под нагрузкой на красивых графиках (FlameGraph / диаграммы):
• heaptrack (heaptrack postgres ... + heaptrack_gui) — лучшая утилита для Linux. Запускает процесс без перекомпиляции, перехватывает все аллокации, строит графики потребления памяти во времени и FlameGraph по стекам вызовов (видно, какая именно функция в C-коде заняла каждый мегабайт).
• Функция pg_backend_memory_contexts (встроенное системное представление PostgreSQL) — позволяет прямо через SQL (SELECT * FROM pg_backend_memory_contexts ORDER BY used_bytes DESC;) в реальном времени смотреть, сколько памяти занято каждым контекстом внутри работающего бэкенда.
Что именно вам удобнее настроить сейчас: консольную панель дампа памяти в GDB (через GDB Dashboard / pwndbg) или трассировку вызовов MemoryContext / ShmemInitStruct при старте PostgreSQL?


## GDB Dashboard

GDB Dashboard — это один конфигурационный файл .gdbinit, который превращает стандартный консольный GDB в визуальную панель отладки с окнами исходного кода, переменных, стека и живого дампа памяти (с подсветкой изменившихся байтов на каждом шаге).

1. Установка (одной командой)

Скачайте файл .gdbinit в вашу домашнюю директорию (для подсветки синтаксиса желательно также установить пакет pygments в Python):
bash
wget -P ~ https://githubusercontent.com

# Опционально: подсветка синтаксиса в панели исходного кода
pip install --user pygments
Use code with caution.
(Примечание: чтобы GDB разрешил автозагрузку файлов .gdbinit из директорий проектов PostgreSQL, добавьте в конец ~/.gdbinit строку set auto-load safe-path /).

2. Настройка панелей под наблюдение за памятью PostgreSQL

По умолчанию GDB Dashboard выводит много модулей (регистры, ассемблер, потоки). Чтобы на экране остались только исходный код, локальные переменные и панель памяти, выполните в консоли GDB после запуска:
gdb
# Оставляем только нужные панели: исходный код, переменные, стек и память
dashboard -layout source variables stack memory

# Настраиваем высоту панели исходного кода (15 строк)
dashboard source -style height 15
Use code with caution.

3. Как смотреть, чем заполняется память на каждом шаге

В GDB Dashboard есть встроенный модуль memory, который позволяет следить за любым участком памяти по адресу или указателю из кода Си. На каждом шаге (next / step) байты, которые изменились с прошлого шага, подсвечиваются цветом.

Пример: следим за выделением блока AllocSet в aset.c

1. Запустите postgres под GDB (в одиночном режиме или на старте postmaster):bash
   gdb --args "${install}/bin/postgres" -D "${PGDATA}"
   Use code with caution.
2. Поставьте брейкпоинт на функцию создания контекста памяти или инициализации общей памяти:gdb
   (gdb) b AllocSetContextCreateInternal
   (gdb) run
   Use code with caution.
3. Когда выполнение остановится внутри AllocSetContextCreateInternal (после строки set = (AllocSet) malloc(firstBlockSize);), добавьте указатель set в панель мониторинга памяти:gdb
# Показать 128 байт начиная с адреса set
(gdb) dashboard memory watch set 128
Use code with caution.
4. Теперь нажимайте n (next) и смотрите, как на панели memory в реальном времени заполняются поля структуры AllocSetData (имя контекста, указатели blocks, freelist, размеры блоков).

Полезные команды модуля memory

• dashboard memory watch <адрес_или_переменная> [размер_в_байтах] — добавить область памяти в панель наблюдения (например, dashboard memory watch CurrentMemoryContext 96).
• dashboard memory unwatch <адрес_или_переменная> — убрать область из наблюдения.
• dashboard memory clear — очистить все наблюдаемые области памяти.

4. Вывод дашборда в отдельное окно терминала (konsole) — самый удобный режим

Чтобы панель памяти и исходного кода не смешивалась с вашими командами GDB, откройте второе окно konsole (или вкладку tmux) и перенаправьте туда вывод дашборда:
1. Во втором окне konsole узнайте имя его псевдотерминала:bash
   tty
# Например, выведет: /dev/pts/3
Use code with caution.
(Чтобы шелл во втором окне не перехватывал ввод, запустите там sleep infinity).
2. В первом окне (где запущен GDB) направьте визуальный дашборд во второе окно:gdb
   (gdb) dashboard -output /dev/pts/3
   Use code with caution.
   Теперь в первом окне вы спокойно вводите команды GDB (n, s, p, bt), а во втором окне у вас на весь экран отрисовывается цветная панель с кодом и живой картой памяти.
   Нужно ли подсказать, как автоматически сохранить эту раскладку (source variables stack memory) в файл ~/.gdbinit.d/pg_mem, чтобы не вводить настройки панелей при каждом запуске GDB?

Если хотите сразу закрепить и удобную раскладку панелей для отладки памяти (чтобы каждый раз не вводить её вручную), можете добавить прямо перед python Dashboard.start() две строки:
gdb
dashboard -layout source variables stack memory
dashboard source -style height 15
Use code with caution.
После этого всё готово: при запуске gdb --args "${install}/bin/postgres" -D "${PGDATA}" дашборд сразу откроется в нужном виде.
Нужна ли помощь в настройке автоматического вывода дашборда в соседнее окно konsole при запуске GDB (через небольшой bash-алиас или функцию)?

Ошибка запуска
Type "apropos word" to search for commands related to "word"...
❌️ /home/jomikk/.gdbinit:2376: Error in sourced command file:

Ошибка произошла из-за того, что команды dashboard -layout ... и dashboard source -style ... были добавлены до запуска самого дашборда (python Dashboard.start()), когда команда dashboard еще не зарегистрирована в GDB.
Переместите эти две строки после python Dashboard.start().

Как должен выглядеть конец файла ~/.gdbinit:

gdb
# Start ------------------------------------------------------------------------

python Dashboard.start()

# Custom layout ----------------------------------------------------------------

dashboard -layout source variables stack memory
dashboard source -style height 15
set auto-load safe-path /

# Fixes ------------------------------------------------------------------------

# workaround for the GDB readline issue, see #325
python import sys; sys.modules['readline'] = None
Use code with caution.
(Примечание: чтобы увидеть точный текст ошибки в будущем, запустите gdb без тихого режима или посмотрите строку 2376 в ~/.gdbinit через sed -n '2370,2385p' ~/.gdbinit).
Нужна ли помощь в проверке запуска GDB после переноса этих строк или в настройке автоматического открытия второго окна konsole под панель дашборда?

вопрос
итак мой инит
# Better GDB defaults ----------------------------------------------------------

set history save
set verbose off
set print pretty on
set print array off
set print array-indexes on
set python print-stack full

# Start ------------------------------------------------------------------------

python Dashboard.start()

# Custom layout ----------------------------------------------------------------

dashboard -layout source variables stack memory
dashboard source -style height 15
dashboard -output /dev/pts/5
set auto-load safe-path /

# Fixes ------------------------------------------------------------------------

# workaround for the GDB readline issue, see #325
python import sys; sys.modules['readline'] = None

# File variables ---------------------------------------------------------------

# vim: filetype=python
# Local Variables:
# mode: python
# End:
что вижу
$ gdb --args ${install}/bin/postgres -D ${data} -l ${log}
GNU gdb (Fedora Linux) 17.2-4.fc44
Copyright (C) 2025 Free Software Foundation, Inc.
License GPLv3+: GNU GPL version 3 or later <http://gnu.org/licenses/gpl.html>
This is free software: you are free to change and redistribute it.
There is NO WARRANTY, to the extent permitted by law.
Type "show copying" and "show warranty" for details.
This GDB was configured as "x86_64-redhat-linux-gnu".
Type "show configuration" for configuration details.
For bug reporting instructions, please see:
<https://www.gnu.org/software/gdb/bugs/>.
Find the GDB manual and other documentation resources online at:
<http://www.gnu.org/software/gdb/documentation/>.

For help, type "help".
Type "apropos word" to search for commands related to "word"...
Reading symbols from /home/jomikk/issues/20249/ent/build/install/bin/postgres...
>>>
>>>
но тут тишина
$ tty
/dev/pts/5

Тишина в /dev/pts/5 на старте GDB — это нормальное поведение: GDB Dashboard отрисовывает панели только в момент остановки целевой программы (когда она дошла до брейкпоинта, шага next/step или упала по сигналу), а до команды run или start процесс ещё не запущен.

Как запустить и сразу увидеть картинку в /dev/pts/5

1. Уберите неподдерживаемый флаг -l ${log} из аргументов postgres:
   Утилита pg_ctl принимает -l, а сам бинарник postgres не имеет ключа -l (он упадет с ошибкой postgres: invalid option -- 'l'). Перенаправляйте лог средствами шелла (2> "${log}") или уберите -l:bash
   gdb --args "${install}/bin/postgres" -D "${data}"
   Use code with caution.
2. Поставьте стартовый брейкпоинт и запустите программу:
   В окне GDB (>>> ) введите:gdb
   (gdb) b main
   (gdb) run
   Use code with caution.
   Как только выполнение остановится на входе в main(), GDB Dashboard мгновенно отрисует исходный код, переменные и стек в окне /dev/pts/5.
3. Если хочется, чтобы в /dev/pts/5 не мигал курсор и не срабатывал ввод оболочки:
   Выполните в окне /dev/pts/5 команду sleep infinity (перед или после запуска GDB).
   (Примечание: имейте в виду, что номер псевдотерминала /dev/pts/5 может меняться при закрытии и открытии новых вкладок/окон konsole, поэтому перед запуском GDB всегда сверяйте tty или создавайте симлинк, например ln -sf "$(tty)" /tmp/gdb_tty, а в ~/.gdbinit пропишите dashboard -output /tmp/gdb_tty).
   Нужна ли помощь в настройке симлинка /tmp/gdb_tty или в отладке конкретного места в issue 20249?

!!!!! Ok
$ gdb --args ${install}/bin/postgres -D ${data}
GNU gdb (Fedora Linux) 17.2-4.fc44
Copyright (C) 2025 Free Software Foundation, Inc.
License GPLv3+: GNU GPL version 3 or later <http://gnu.org/licenses/gpl.html>
This is free software: you are free to change and redistribute it.
There is NO WARRANTY, to the extent permitted by law.
Type "show copying" and "show warranty" for details.
This GDB was configured as "x86_64-redhat-linux-gnu".
Type "show configuration" for configuration details.
For bug reporting instructions, please see:
<https://www.gnu.org/software/gdb/bugs/>.
Find the GDB manual and other documentation resources online at:
<http://www.gnu.org/software/gdb/documentation/>.

For help, type "help".
Type "apropos word" to search for commands related to "word"...
Reading symbols from /home/jomikk/issues/20249/ent/build/install/bin/postgres...
>>> b main
Breakpoint 1 at 0x8015c3: file /home/jomikk/issues/20249/ent/build/../src/backend/main/main.c, line 75.
>>> run
Starting program: /home/jomikk/issues/20249/ent/build/install/bin/postgres -D /home/jomikk/issues/20249/ent/build/install/data

This GDB supports auto-downloading debuginfo from the following URLs:
<ima:enforcing>
<https://debuginfod.fedoraproject.org/>
<ima:ignore>
Enable debuginfod for this session? (y or [n]) y
Debuginfod has been enabled.
To make this setting permanent, add 'set debuginfod enabled on' to .gdbinit.
[Thread debugging using libthread_db enabled]
Using host libthread_db library "/lib64/libthread_db.so.1".

Breakpoint 1, main (argc=3, argv=0x7fffffffce28) at /home/jomikk/issues/20249/ent/build/../src/backend/main/main.c:75
75              bool            do_check_root = true;
>>> n
76              DispatchOption dispatch_option = DISPATCH_POSTMASTER;
>>>
78              reached_main = true;
>>>
88              progname = get_progname(argv[0]);


Вы уже проскочили этап инициализации и находитесь в главном цикле ожидания (ServerLoop → epoll_wait), где GDB периодически прерывается по системным сигналам (si_signo = 10, то есть SIGUSR1 от фоновых процессов), поэтому на панели Memory пусто — в простое postmaster память не выделяет.

Как поймать и увидеть выделение памяти при старте

Перезапустите процесс с брейкпоинтами на функции аллокации и добавьте адрес в dashboard memory watch:
1. Поставьте брейкпоинт на создание контекстов или выделение общей памяти:gdb
   (gdb) b AllocSetContextCreateInternal
   (gdb) b ShmemInitStruct
   (gdb) run
   Use code with caution.
2. Когда сработает брейкпоинт, подпишитесь на память в дашборде:
   • В AllocSetContextCreateInternal (после строки set = (AllocSet) malloc(firstBlockSize);):gdb
   (gdb) n
   (gdb) dashboard memory watch set 128
   Use code with caution.
   • В ShmemInitStruct (после возврата указателя structPtr из hash_search):gdb
   (gdb) finish
   (gdb) dashboard memory watch $rax 128
   Use code with caution.
3. Игнорируйте SIGUSR1, чтобы не сбиваться на цикл ServerLoop:gdb
   (gdb) handle SIGUSR1 nostop noprint pass
   Use code with caution.
   (Примечание: если вы хотите отлаживать не главный postmaster, а клиентский бэкенд при выполнении SQL-запросов, добавьте перед run команду set follow-fork-mode child и поставьте брейкпоинт b exec_simple_query — тогда при подключении psql GDB переключится на дочерний процесс и покажет выделение памяти под разбор и выполнение запроса).
   Вы хотите проследить выделение памяти при старте postmaster (ShmemInitStruct / PostmasterContext) или выделение памяти внутри клиентского бэкенда при выполнении SQL-запроса (exec_simple_query)?


почему 128 в  dashboard memory watch set 128
вот у меня
446      set = (AllocSet) malloc_and_count(firstBlockSize);
447      if (set == NULL)
448      {
449          if (TopMemoryContext)
450              MemoryContextStats(TopMemoryContext);
451          ereport(ERROR,
452                  (errcode(ERRCODE_OUT_OF_MEMORY),
453                   errmsg("out of memory"),
─── Variables ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
arg parent = 0x0, name = 0x108c316 "TopMemoryContext": 84 'T', minContextSize = 0, initBlockSize = 8192, maxBlockSize = 8388608
loc freeListIndex = 0, firstBlockSize = 8192, set = 0x3ffffce28, block = 0x1313690
─── Stack ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
[0] from 0x0000000000cfe93a in AllocSetContextCreateInternal+521 at /home/jomikk/issues/20249/ent/build/../src/backend/utils/mmgr/aset.c:446
[1] from 0x0000000000d0b4af in MemoryContextInit+67 at /home/jomikk/issues/20249/ent/build/../src/backend/utils/mmgr/mcxt.c:369
[2] from 0x000000000080161f in main+107 at /home/jomikk/issues/20249/ent/build/../src/backend/main/main.c:116

Число 128 — это просто произвольный размер в байтах, который мы просим GDB Dashboard показать на экране (примерно 8 строк по 16 байт в hex-дампе), чтобы не забивать весь терминал выводом всех 8192 байт.

Почему сейчас в set лежит 0x3ffffce28 (мусор)

Обратите внимание на строку с курсором:
446 set = (AllocSet) malloc_and_count(firstBlockSize);
Строка 446 ещё не выполнилась (вы стоите прямо перед ней), поэтому в локальной переменной set сейчас лежит случайный стековый мусор (0x3ffffce28).

Что нужно сделать прямо сейчас

1. Сделайте один шаг n (next), чтобы выполнился вызов malloc_and_count(8192) и в переменную set записался реальный адрес выделенной кучи (например, 0x13...).
2. Теперь посмотрите реальный размер заголовка структуры AllocSetContext и подпишитесь на него:gdb
   (gdb) n
   (gdb) p sizeof(*set)
   (gdb) dashboard memory watch set sizeof(*set)
   Use code with caution.
   (Обычно sizeof(*set) составляет около 200–216 байт — туда входят базовый заголовок MemoryContextData, списки свободных чанков freelist[11], указатели на блоки и размеры).
3. Продолжайте нажимать n, и вы увидите в панели Memory, как строчки за строчкой заполняются поля создаваемого контекста TopMemoryContext!
   (Примечание: на вашей ветке ent используется обертка malloc_and_count(firstBlockSize) вместо голого malloc — это механизм учета лимитов памяти в Postgres Pro).
   Хотите посмотреть, как дальше в MemoryContextInit() сразу после TopMemoryContext создается аварийный ErrorContext на 8192 байта?


377      CurrentMemoryContext = TopMemoryContext;
378  
379      /*
380       * Initialize ErrorContext as an AllocSetContext with slow growth rate ---
381       * we don't really expect much to be allocated in it. More to the point,
382       * require it to contain at least 8K at all times. This is the only case
383       * where retained memory in a context is *essential* --- we want to be
384       * sure ErrorContext still has some memory even if we've run out
─── Variables ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
─── Stack ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
[0] from 0x0000000000d0b4b6 in MemoryContextInit+74 at /home/jomikk/issues/20249/ent/build/../src/backend/utils/mmgr/mcxt.c:377
[1] from 0x000000000080161f in main+107 at /home/jomikk/issues/20249/ent/build/../src/backend/main/main.c:116
─── Memory ────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
─── set ───────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
Cannot access 200 bytes starting at set: No symbol "set" in current context.

---
видел заполнение, но теперь
377      CurrentMemoryContext = TopMemoryContext;
378  
379      /*
380       * Initialize ErrorContext as an AllocSetContext with slow growth rate ---
381       * we don't really expect much to be allocated in it. More to the point,
382       * require it to contain at least 8K at all times. This is the only case
383       * where retained memory in a context is *essential* --- we want to be
384       * sure ErrorContext still has some memory even if we've run out
─── Variables ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
─── Stack ─────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
[0] from 0x0000000000d0b4b6 in MemoryContextInit+74 at /home/jomikk/issues/20249/ent/build/../src/backend/utils/mmgr/mcxt.c:377
[1] from 0x000000000080161f in main+107 at /home/jomikk/issues/20249/ent/build/../src/backend/main/main.c:116
─── Memory ────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
─── set ───────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────────
Cannot access 200 bytes starting at set: No symbol "set" in current context.


Сообщение No symbol "set" in current context появилось потому, что вы вышли из функции AllocSetContextCreateInternal обратно в MemoryContextInit, где локальная переменная set уже не существует.
Чтобы продолжать следить за той же областью памяти после выхода из функции, передавайте в dashboard memory watch глобальную переменную (например, TopMemoryContext) или числовой адрес, а не имя локальной переменной:
gdb
# Убираем наблюдение за несуществующей локальной переменной set
(gdb) dashboard memory unwatch set

# Подписываемся на глобальную переменную TopMemoryContext (она видна из любого места)
(gdb) dashboard memory watch TopMemoryContext 200
Use code with caution.
Теперь TopMemoryContext будет отображаться на панели Memory в любой функции. На следующем шаге (ErrorContext = AllocSetContextCreate(...)) вы увидите, как в поле firstchild внутри TopMemoryContext запишется адрес нового дочернего контекста ErrorContext.
Хотите продолжить пошаговый разбор инициализации ErrorContext и PostmasterContext в GDB или перейти к другому участку кода?

---
видно по 200 байт, если сделать больше, все уезжает ни кода ничего не видно, нет скрола, как лучше навигировать по заполняемой памяти?

В GDB Dashboard панель Memory жестко выводит заданное количество байт без полосы прокрутки, поэтому при увеличении размера она выталкивает остальные панели за верхний край экрана.
Чтобы удобно навигировать по большим кускам памяти (например, по всему 8-килобайтному блоку AllocBlockData), не ломая раскладку экрана, используйте следующие 4 приема:

1. Сдвиг «окна» просмотра (скользящее окно 128–160 байт)

Вместо того чтобы пытаться вывести весь блок целиком, держите в панели Memory фиксированное компактное окно (например, 128 байт = 8 строк) и двигайте его по мере заполнения блока:
• Следите за указателем block->freeptr — это точная граница, куда palloc() пишет прямо сейчас!gdb
# Убираем старый адрес и ставим окно ровно на текущую позицию записи freeptr
(gdb) dashboard memory clear
(gdb) dashboard memory watch ((AllocSet)TopMemoryContext)->blocks->freeptr 128
Use code with caution.
• Когда freeptr уйдет за пределы этих 128 байт, просто повторите эти две команды — окно сдвинется вперед к свежим данным.

2. Разделение экранов по двум окнам konsole (или tmux)

Если на одном экране тесно, выведите панель Memory в третье окно/вкладку терминала, а source + variables + stack оставьте во втором:
1. В третьей вкладке konsole выполните tty && sleep infinity (допустим, получите /dev/pts/6).
2. В GDB направьте только модуль memory в /dev/pts/6:gdb
   (gdb) dashboard memory -output /dev/pts/6
   (gdb) dashboard memory watch TopMemoryContext 1024
   Use code with caution.
   Теперь в одном окне у вас на весь экран код и стек, а в соседнем — огромная карта памяти на 1–2 КБ без какого-либо перекрытия.

3. Осмысленный просмотр структур вместо сырых байтов (p *ptr)

Сырой hex-дамп хорош, чтобы видеть сам факт перезаписи байтов, но для навигации по конкретным структурам PostgreSQL гораздо удобнее печатать их поля в самой консоли GDB (включенный у вас set print pretty on красиво отформатирует вывод):
gdb
# Посмотреть заголовок самого контекста
(gdb) p *(AllocSet)TopMemoryContext

# Посмотреть текущий блок памяти (сколько занято и сколько осталось до endptr)
(gdb) p *((AllocSet)TopMemoryContext)->blocks

# Посмотреть уже выделенную структуру по адресу (например, узел плана или строку)
(gdb) p *(Node *)ptr
Use code with caution.

4. Ручной скроллинг больших кусков через команду x с пайпом в less

Если нужно пролистать все 8192 байта блока со скроллом, поском и возвратом назад, в GDB можно пропустить вывод команды x (examine) через системный пейджер less:
gdb
# Вывести 2048 слов (8 КБ) в hex+ASCII с удобной прокруткой в less (выход: клавиша q)
(gdb) pipe x/2048wx TopMemoryContext | less
Use code with caution.
Нужна ли помощь в настройке пользовательской GDB-команды (макроса define pg_mem_win в ~/.gdbinit), которая одной короткой командой будет сама переставлять окно dashboard memory на текущий freeptr?






Вывод текста в псевдотерминал (/dev/pts/N) через перенаправление > отправляет символы напрямую в экранный буфер соседнего окна (как stdout), а не в поток ввода команд (stdin) его оболочки.
Ниже приведены способы использования /dev/pts/5 в зависимости от вашей задачи.

1. Правильная печать текста (с переносом строки и возвратом каретки)

При прямой записи в PTY из скрипта обычного \n часто недостаточно — курсор спускается вниз, но не возвращается в левый край экрана (получается «лесенка»). Чтобы текст печатался ровно, используйте \r\n или перенаправляйте целый блок:
bash
# Ровный вывод строки с возвратом каретки
printf "=== Status: OK ===\r\n" > /dev/pts/5

# Перенаправление вывода всей команды или цикла в соседнее окно
tail -f /tmp/postgres.log > /dev/pts/5 &
Use code with caution.

2. Вывод GDB Dashboard в /dev/pts/5 (чтобы соседнее окно не мешало)

Чтобы во втором окне konsole (где вы узнали /dev/pts/5) приглашение bash не перехватывало нажатия клавиш и не сбивало картинку:
1. В самом окне /dev/pts/5 усыпите оболочку:bash
   tty && sleep infinity
   Use code with caution.
2. В окне с GDB направьте туда дашборд:gdb
   (gdb) dashboard -output /dev/pts/5
   Use code with caution.

3. Выполнение команды в соседнем окне (если нужно именно запустить там процесс)

Стандартная запись echo "ls" > /dev/pts/5 только нарисует буквы ls на экране, но не выполнит команду (из соображений безопасности ядра Linux TIOCSTI заблокирован).
Чтобы запустить реальную команду в соседнем окне konsole, используйте один из двух приемов:
• Через именованный канал (FIFO) — работает в любом окружении:
1. В окне /dev/pts/5 запустите слушатель команд:bash
mkfifo /tmp/term_cmd && while true; do eval "$(cat /tmp/term_cmd)"; done
Use code with caution.
2. Из первого окна отправляйте туда любые команды на выполнение:bash
echo "ls -la" > /tmp/term_cmd
Use code with caution.
• Через tmux (если работаете внутри сессии tmux):bash
# Отправить команду и нажать Enter (C-m) в соседнюю панель
tmux send-keys -t 1 "ls -la" C-m
Use code with caution.
Вы хотите использовать /dev/pts/5 для вывода логов и GDB Dashboard или для удаленного запуска команд в соседнем окне konsole?

