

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

