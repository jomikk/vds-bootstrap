





## Check




## Installcheck

Интересные приемы в https://jira.postgrespro.ru/browse/TEST-1008



```bash

  # EXTRA_REGRESS_OPTS='--load-extension=pgpro_stats' - эквивалентно запуску: create extension pgpro_stats;
  #
  # Однако, она работает уже тогда, когда 
  # pgpro_stats как библиотека добавлена в postgresql.conf в shared_preload_libraries = 'pgpro_stats'

  echo "installcheck : src/test/regress ... "
  make -sj$(nproc) -C src/test/regress installcheck EXTRA_REGRESS_OPTS='--load-extension=pgpro_stats'
```

```bash
# Из https://jira.postgrespro.ru/browse/PGPRO-18174 предложение Максима.

cat temp.conf
# enable_part_by_ref = false
TEMP_CONFIG=/home/orlov/proj/18174/build/temp.conf make check
# initializing database system by copying initdb template
```

```bash
make -s installcheck PGUSER=test

for i in $(seq 100);do
  echo; echo; echo "-- ${i}"; echo '------------------------------------------------------------------------------'
  make -s installcheck -C src/bin/pg_upgrade/ PROVE_TESTS=t/002_pg_upgrade.pl
  diff -U3 ../src/test/regress/expected/temp.out src/bin/pg_upgrade/tmp_check/results/temp.out
done;
```

```bash
# Check
export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    make -s -C src/test/recovery installcheck PROVE_TESTS=t/007_sync_rep.pl PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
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


```sql
-- можно упросить sql создания тестовой таблицы. Вместо цикла DO использовать единственный запрос:
INSERT INTO test_xid64_table(i, t) SELECT random()::int, md5(random()::text) FROM generate_series(1, 20); 
```


```bash
$ make check-tests -s TESTS="test_setup create_view atx0 atx1 atx2 atx3 atx4 atx_pt json vacuum_parallel subscription sysviews select_views portals_p2 foreign_key"
# +++ regress check in src/test/regress +++
# using temp instance on port 61709 with PID 14129
ok 1  - test_setup       442 ms
ok 2  - create_view      87 ms
ok 3  - atx0             229 ms
ok 4  - atx1             1436 ms
ok 5  - atx2             746 ms
ok 6  - atx3             1452 ms
ok 7  - atx4             989 ms
ok 8  - atx_pt           148 ms
ok 9  - json             340 ms
ok 10 - vacuum_parallel  359 ms
ok 11 - subscription     179 ms
ok 12 - sysviews         167 ms
ok 13 - select_views     213 ms
ok 14 - portals_p2       76 ms
ok 15 - foreign_key      2550 ms

```


#### Влияние tmpfs на прохождение теста


```bash
{
  export repo=/tmp/ent;
  export branch=origin/ent-master;
  export install=${repo}/install;
  mkdir -p ${repo};
}

git-pg() {
  # $1 - Create a branch by cloning over SSH with the location set to .
  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"

  hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
  (ls -A . 1>/dev/null 2>&1) && (
    test -z "$(ls -A . )" && ( 
      git clone ${hub1} . || git clone ${hub2} . 
    )
  )
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f $1
  git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
}

kill-pg () {
  pid=$(ss -xlp | grep .s.PGSQL.$1 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
}

cd ${repo} && (
  kill-pg 5432
  git-pg ${branch}
  df -h /tmp
  echo "configure ..."
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
  ./configure --enable-tap-tests --prefix=${install} --quiet
  echo "install ..."
  make -s install
  make -s check -C src/test/cfs || df -h /tmp
)

df -h /tmp
coredumpctl --no-pager --since="2 minutes ago"
```


```text
# +++ tap check in src/test/cfs +++
t/001_cfs.pl ...................... ok     
t/002_freespacemap.pl ............. ok   
t/003_movedb.pl ................... ok   
t/004_dbsize.pl ................... ok   
t/005_start_gc.pl ................. ok   
t/006_gc_ftruncate.pl ............. ok   
t/007_db_in_ts.pl ................. ok   
t/008_gc_respond_time.pl .......... ok   
t/009_correct_on_quick_extend.pl .. ok   
t/010_cfs_pg_rewind.pl ............ ok     
t/011_cfs_pg_rewind_gc.pl ......... 3/7 
#   Failed test 'pg_rewind remote'
#   at t/011_cfs_pg_rewind_gc.pl line 214.

#   Failed test 'Data segment '/tmp/ent/src/test/cfs/tmp_check/t_011_cfs_pg_rewind_gc_master_data/pgdata/pg_tblspc/16384/PG_19_202511021/16385/16391' after CFS GC should be smaller. Original size is 1890Mb, after CFS GC size is 1890Mb'
#   at t/011_cfs_pg_rewind_gc.pl line 232.
# Looks like your test exited with 29 just after 4.
t/011_cfs_pg_rewind_gc.pl ......... Dubious, test returned 29 (wstat 7424, 0x1d00)
Failed 5/7 subtests 
t/012_cfs_single_user.pl .......... Bailout called.  Further testing stopped:  failed to execute command "cp -RPp /tmp/ent/tmp_install/initdb-template /tmp/ent/src/test/cfs/tmp_check/t_012_cfs_single_user_node_data/pgdata": 256
t/012_cfs_single_user.pl .......... Dubious, test returned 255 (wstat 65280, 0xff00)
Failed 4/4 subtests 

Test run interrupted!

Test Summary Report
-------------------
t/011_cfs_pg_rewind_gc.pl       (Wstat: 7424 (exited 29) Tests: 4 Failed: 2)
  Failed tests:  3-4
  Non-zero exit status: 29
  Parse errors: Bad plan.  You planned 7 tests but ran 4.
t/012_cfs_single_user.pl        (Wstat: 65280 (exited 255) Tests: 0 Failed: 0)
  Non-zero exit status: 255
  Parse errors: Bad plan.  You planned 4 tests but ran 0.
Files=12, Tests=78, 129 wallclock secs ( 0.04 usr  0.01 sys + 14.59 cusr  4.24 csys = 18.88 CPU)
Result: FAIL
FAILED--Further testing stopped: failed to execute command "cp -RPp /tmp/ent/tmp_install/initdb-template /tmp/ent/src/test/cfs/tmp_check/t_012_cfs_single_user_node_data/pgdata": 256
make: *** [Makefile:8: check] Error 255
```

корки не появляется, так как 

```text
$ df -h /tmp
Filesystem      Size  Used Avail Use% Mounted on
tmpfs            16G   13G  3.1G  80% /tmp

```

заполним временный большой файл, в моем случае так

sudo dd if=/dev/zero of=/tmp/bigfile bs=1M count=3000  # 3GB

тогда после повторения теста уже можно увидеть
```text
$ df -h /tmp
Filesystem      Size  Used Avail Use% Mounted on
tmpfs            16G   16G  161M  99% /tmp
```

но система еще не дает корки, tmpfs еще заполнена артефактами от теста,
увеличим большой временный файл

sudo dd if=/dev/zero of=/tmp/bigfile bs=1M count=4000  # 4GB

но файл будет не 4ГБ а 3.3ГБ и при этом 


```text
$ df -h /tmp
Filesystem      Size  Used Avail Use% Mounted on
tmpfs            16G   16G   16K 100% /tmp
```

повторение теста дает coredumpctl

```text
Reading symbols from /tmp/ent/tmp_install/tmp/ent/install/bin/postgres...
[New LWP 372121]
[Thread debugging using libthread_db enabled]
Using host libthread_db library "/lib64/libthread_db.so.1".
Core was generated by `/tmp/ent/tmp_install/tmp/ent/install/bin/postgres '' '' '''.
Program terminated with signal SIGABRT, Aborted.
#0  __pthread_kill_implementation (threadid=<optimized out>, signo=signo@entry=6, no_tid=no_tid@entry=0) at pthread_kill.c:44
44            return INTERNAL_SYSCALL_ERROR_P (ret) ? INTERNAL_SYSCALL_ERRNO (ret) : 0;
(gdb) bt
#0  __pthread_kill_implementation (threadid=<optimized out>, signo=signo@entry=6, no_tid=no_tid@entry=0) at pthread_kill.c:44
#1  0x00007fd52667a8d3 in __pthread_kill_internal (threadid=<optimized out>, signo=6) at pthread_kill.c:89
#2  0x00007fd52661f48e in __GI_raise (sig=sig@entry=6) at ../sysdeps/posix/raise.c:26
#3  0x00007fd5266067b3 in __GI_abort () at abort.c:77
#4  0x0000000000bae10e in errfinish (filename=0xce4d8c "xlog.c", lineno=3612, funcname=0xce70c0 <__func__.53> "XLogFileInitInternal") at elog.c:601
#5  0x00000000004f0aad in XLogFileInitInternal (logsegno=440, logtli=1, added=0x7fff9c77e38b, path=0x7fff9c77df80 "pg_wal/0000000100000001000000B8")
    at xlog.c:3612
#6  0x00000000004f0cdc in XLogFileInit (logsegno=440, logtli=1) at xlog.c:3698
#7  0x00000000004ef4a1 in XLogWrite (WriteRqst=..., tli=1, flexible=false) at xlog.c:2635
#8  0x00000000004eebd5 in AdvanceXLInsertBuffer (upto=7382040576, tli=1, opportunistic=false) at xlog.c:2220
#9  0x00000000004ee038 in GetXLogBuffer (ptr=7382040576, tli=1) at xlog.c:1760
#10 0x00000000004ed686 in CopyXLogRecordToWAL (write_len=214, isLogSwitch=false, rdata=0x1086950 <hdr_rdt>, StartPos=7382040568, EndPos=7382040808, 
    tli=1) at xlog.c:1320
#11 0x00000000004ed0ad in XLogInsertRecord (rdata=0x1086950 <hdr_rdt>, fpw_lsn=7382040568, flags=1 '\001', num_fpi=0, topxid_included=false)
    at xlog.c:960
#12 0x00000000004ff64c in XLogInsert (rmid=10 '\n', info=64 '@') at xloginsert.c:528
#13 0x0000000000470cff in log_heap_update (reln=0x7fd52706c628, oldbuf=76, newbuf=76, oldtup=0x7fff9c77e890, newtup=0x25ddb330, old_key_tuple=0x0, 
    all_visible_cleared=false, new_all_visible_cleared=false) at heapam.c:10497
#14 0x000000000046a1e0 in heap_update_ext (relation=0x7fd52706c628, otid=0x7fff9c77ec8a, newtup=0x25ddb330, cid=0, crosscheck=0x0, wait=true, 
    tmfd=0x7fff9c77ecb0, lockmode=0x7fff9c77ebf4, update_indexes=0x7fff9c77ebf0, heap_update_cb=0x0, arg=0x0) at heapam.c:5376
#15 0x000000000047254c in heapam_tuple_update_ext (relation=0x7fd52706c628, otid=0x7fff9c77ec8a, slot=0x25ddac10, cid=0, snapshot=0x25d65020, 
    crosscheck=0x0, wait=true, tmfd=0x7fff9c77ecb0, lockmode=0x7fff9c77ebf4, update_indexes=0x7fff9c77ebf0, heap_update_cb=0x0, arg=0x0)
    at heapam_handler.c:360
#16 0x00000000004724b5 in heapam_tuple_update (relation=0x7fd52706c628, otid=0x7fff9c77ec8a, slot=0x25ddac10, cid=0, snapshot=0x25d65020, 
    crosscheck=0x0, wait=true, tmfd=0x7fff9c77ecb0, lockmode=0x7fff9c77ebf4, update_indexes=0x7fff9c77ebf0) at heapam_handler.c:340
#17 0x0000000000733092 in table_tuple_update (rel=0x7fd52706c628, otid=0x7fff9c77ec8a, slot=0x25ddac10, cid=0, snapshot=0x25d65020, crosscheck=0x0, 
    wait=true, tmfd=0x7fff9c77ecb0, lockmode=0x7fff9c77ebf4, update_indexes=0x7fff9c77ebf0) at ../../../src/include/access/tableam.h:1548
#18 0x000000000073697f in ExecUpdateAct (context=0x7fff9c77ec90, resultRelInfo=0x25dd6148, tupleid=0x7fff9c77ec8a, oldtuple=0x0, slot=0x25ddac10, 
    canSetTag=true, updateCxt=0x7fff9c77ebec) at nodeModifyTable.c:2482
#19 0x0000000000736ee7 in ExecUpdate (context=0x7fff9c77ec90, resultRelInfo=0x25dd6148, tupleid=0x7fff9c77ec8a, oldtuple=0x0, oldSlot=0x25ddab08, 
    slot=0x25ddac10, canSetTag=true) at nodeModifyTable.c:2712
#20 0x000000000073a249 in ExecModifyTable (pstate=0x25dd5f40) at nodeModifyTable.c:4808
#21 0x00000000006fc365 in ExecProcNodeFirst (node=0x25dd5f40) at execProcnode.c:482
#22 0x00000000006ecab8 in ExecProcNode (node=0x25dd5f40) at ../../../src/include/executor/executor.h:338
#23 0x00000000006ef719 in ExecutePlan (queryDesc=0x25ceb9b8, operation=CMD_UPDATE, sendTuples=false, numberTuples=0, direction=ForwardScanDirection, 
    dest=0x25cc1358) at execMain.c:1885
#24 0x00000000006ed22c in standard_ExecutorRun (queryDesc=0x25ceb9b8, direction=ForwardScanDirection, count=0) at execMain.c:471
#25 0x00000000006ed078 in ExecutorRun (queryDesc=0x25ceb9b8, direction=ForwardScanDirection, count=0) at execMain.c:392
#26 0x00000000009ced17 in ProcessQuery (plan=0x25cc1250, sourceText=0x25cbf528 "UPDATE y SET t1=substr(t1, 1, length(t1)-2)", params=0x0, 
    queryEnv=0x0, dest=0x25cc1358, qc=0x7fff9c77f2b0) at pquery.c:162
#27 0x00000000009d0848 in PortalRunMulti (portal=0x25d4edf8, isTopLevel=true, setHoldSnapshot=false, dest=0x25cc1358, altdest=0x25cc1358, 
    qc=0x7fff9c77f2b0) at pquery.c:1359
#28 0x00000000009cfc73 in PortalRun (portal=0x25d4edf8, count=9223372036854775807, isTopLevel=true, dest=0x25cc1358, altdest=0x25cc1358, 
    qc=0x7fff9c77f2b0) at pquery.c:826
#29 0x00000000009c5884 in exec_simple_query (query_string=0x25cbf528 "UPDATE y SET t1=substr(t1, 1, length(t1)-2)") at postgres.c:1553
#30 0x00000000009cbe3e in PostgresMain (dbname=0x25cfb9a8 "xxx", username=0x25cfb998 "jomikk") at postgres.c:5800
#31 0x00000000009c15f6 in BackendMain (startup_data=0x7fff9c77f710, startup_data_len=24) at backend_startup.c:135
#32 0x00000000008d071d in postmaster_child_launch (child_type=B_BACKEND, child_slot=2, startup_data=0x7fff9c77f710, startup_data_len=24, 
    client_sock=0x7fff9c77f760) at launch_backend.c:312
#33 0x00000000008d6899 in BackendStartup (client_sock=0x7fff9c77f760) at postmaster.c:3830
#34 0x00000000008d416c in ServerLoop () at postmaster.c:1822
#35 0x00000000008d3ad5 in PostmasterMain (argc=4, argv=0x25cb9860) at postmaster.c:1495
#36 0x0000000000772f89 in main (argc=4, argv=0x25cb9860) at main.c:232
(gdb) 



```

```text
# +++ tap check in src/test/cfs +++
t/001_cfs.pl ...................... ok     
t/002_freespacemap.pl ............. ok   
t/003_movedb.pl ................... ok   
t/004_dbsize.pl ................... ok   
t/005_start_gc.pl ................. ok   
t/006_gc_ftruncate.pl ............. ok   
t/007_db_in_ts.pl ................. ok   
t/008_gc_respond_time.pl .......... ok   
t/009_correct_on_quick_extend.pl .. ok   
t/010_cfs_pg_rewind.pl ............ ok     
t/011_cfs_pg_rewind_gc.pl ......... 1/7 # Looks like your test exited with 29 just after 1.
t/011_cfs_pg_rewind_gc.pl ......... Dubious, test returned 29 (wstat 7424, 0x1d00)
Failed 6/7 subtests 
t/012_cfs_single_user.pl .......... Bailout called.  Further testing stopped:  could not create data directory "/tmp/ent/src/test/cfs/tmp_check/t_012_cfs_single_user_node_data": File exists
t/012_cfs_single_user.pl .......... Dubious, test returned 255 (wstat 65280, 0xff00)
Failed 4/4 subtests 

Test run interrupted!

Test Summary Report
-------------------
t/011_cfs_pg_rewind_gc.pl       (Wstat: 7424 (exited 29) Tests: 1 Failed: 0)
  Non-zero exit status: 29
  Parse errors: Bad plan.  You planned 7 tests but ran 1.
t/012_cfs_single_user.pl        (Wstat: 65280 (exited 255) Tests: 0 Failed: 0)
  Non-zero exit status: 255
  Parse errors: Bad plan.  You planned 4 tests but ran 0.
Files=12, Tests=75, 96 wallclock secs ( 0.04 usr  0.01 sys +  1.62 cusr  1.89 csys =  3.56 CPU)
Result: FAIL
FAILED--Further testing stopped: could not create data directory "/tmp/ent/src/test/cfs/tmp_check/t_012_cfs_single_user_node_data": File exists
make: *** [Makefile:8: check] Error 255
Filesystem      Size  Used Avail Use% Mounted on
tmpfs            16G   16G   16K 100% /tmp

```


##

```bash
export PATH=/path/to/postgres/bin:$PATH

  PORT=55542
  DATA=/tmp/pgws_repro_data
  LOG=/tmp/pgws_repro.log

  rm -rf "$DATA" "$LOG"

  initdb -D "$DATA" --no-locale -A trust

  cat >> "$DATA/postgresql.conf" <<EOF
  port = $PORT
  listen_addresses = '127.0.0.1'
  shared_preload_libraries = 'pg_wait_sampling'
  pg_wait_sampling.profile_period = 10
  pg_wait_sampling.history_period = 10
  log_min_messages = debug1
  log_error_verbosity = verbose
  EOF

  pg_ctl -D "$DATA" -l "$LOG" start

  psql -p "$PORT" -d postgres -v ON_ERROR_STOP=1 \
    -c 'CREATE EXTENSION pg_wait_sampling;'

  for w in 1 2 3 4; do
    (
      for i in $(seq 1 3000); do
        psql -XAt -p "$PORT" -d postgres \
          -c 'SELECT count(*) FROM pg_wait_sampling_profile;' \
          >/dev/null 2>&1 || true
      done
    ) &
  done

  wait
  sleep 1

  grep -n 'failed Assert\|terminated by signal' "$LOG"

  pg_ctl -D "$DATA" stop -m fast
```


by-ref- интересное падение, еще одна мысль за то, чтобы проверять конструкции 
https://jira.postgrespro.ru/browse/PGPRO-19108


```bash
#!/bin/bash

# https://jira.postgrespro.ru/browse/PGPRO-19148

set -ex
export PGUSER=postgres
export PGPRO_TUNE=false
p2=/pgpro/builds/ent-18/inst/bin
p1=/pgpro/builds/std-13/inst/bin

$p2/initdb -U postgres -D data_new
$p2/pg_upgrade -D ./data_new -B $p2 -d ./data_old -b $p1
$p2/pg_ctl -D data_new -l logfile start

for f in ./reindex*.sql;do $p2/psql -f $f > /dev/null; done
$p2/psql -f update_extensions.sql postgres

for i in $(seq 5); do 
$p2/vacuumdb --all --analyze-in-stages || true; done
coredumpctl --no-pager


```

```text
Сделал стенд
ssh -p22001 test@tstfrm5.l.postgrespro.ru
TestPass1
полное воспроизведение, повторение полного сценария из pg-tests
cd /home/test/pg-tests.local_test && ./run_local.sh
```

```bash
# Первый раз войти, принять ключ , потом можно копировать данные.
ssh -p22001 test@tstfrm5.l.postgrespro.ru
# Копирование файла с ВМ на хост
sshpass -p 'TestPass1' scp -P 22001 test@tstfrm5.l.postgrespro.ru:/home/test/pg-tests.local_test/run_local.sh ${notes}/bash
```

```bash
# Делаем файл pgpro-build.sh на ВМ исполняемым 
sshpass -p 'TestPass1' ssh -T -p22001 test@tstfrm5.l.postgrespro.ru "ls -la /home/test/pg-tests.local_test;"
```
```bash
sshpass -p 'TestPass1' scp -P 22001 test@tstfrm5.l.postgrespro.ru:/home/test/pg-tests.local_test/local_pg_upgrade.py ${notes}/bash
```


```bash
source ${notes}/bash/func-pg.sh

killall postgres

{
  # User options by issue : 19148
  export repo1=~/task/19148/std;
  export repo2=~/task/19148/ent;
  export branch1=origin/1c-17.10;
  export branch2=origin/19148-ent-18; # ent-18.4; # 
  export dump=~/task/19148/upload/dump-postgrespro-std-13-by19148.sql
}

env-pg ${repo1}
git-pg ${branch1}
ins-pg 50432
export b1=${install}/bin d1=${data} l1=${log}
 
env-pg ${repo2}
git-pg ${branch2}  
ins-pg
export b2=${install}/bin d2=${data} l2=${log}

{
  ${b1}/initdb -D ${d1} -k 2> initdb.log;
  ${b1}/pg_ctl start -D ${d1} -l ${l1};
  ${b1}/psql --pset=pager=off -d postgres -c "
  CREATE UNLOGGED TABLE public.test_gist (
          p point,
          t text,
 i integer
  );
  insert into test_gist select point(i,i), i::text, i from generate_series(1, 1000) as i;
  CREATE INDEX test_gist_btree ON public.test_gist USING btree (t);
  "
  #${b1}/psql --pset=pager=off -d postgres -c "CREATE ROLE postgres WITH SUPERUSER LOGIN CREATEDB CREATEROLE;"
  # ${b1}/psql -d postgres -f ${dump} -v ON_ERROR_STOP=0
  ${b1}/pg_ctl stop -D ${d1};
  ${b2}/initdb -D ${d2} -k 2> initdb.log;
  ${b2}/pg_upgrade -B ${b2} -b ${b1} -D ${d2} -d ${d1};
  # Run with Valgrind
  # export SRC=${repo2}
  # export BIN=${b2}
  # ${b2}/pg_ctl start -D ${d2} -l ${l2} -p ${repo2}/.ci/pg_valgrind
  # Run without Valgrind
  ${b2}/pg_ctl start -D ${d2} -l ${l2};
  ${b2}/pg_amcheck --all --install-missing
  ss -xlp | grep ".s.PGSQL.";
}

# for i in $(seq 250); do 
#  ${b2}/vacuumdb --all --analyze-in-stages || true; 
# done

# grep VALGRINDERROR $l2
coredumpctl --no-pager --since="2 minutes ago"
```



```bash
source ${notes}/bash/func-pg.sh
# source ~/func-pg.sh

killall postgres

{
  export repo1=~/upd/pg-old;
  export repo2=~/upd/pg-new;
  export branch1=origin/std-14; #1c-17.10;
  export branch2=origin/19190-ent-18; 
}

env-pg ${repo1}
git-pg ${branch1}
ins-pg 50432
export b1=${install}/bin d1=${data} l1=${log} m1=${build}

env-pg ${repo2}
git-pg ${branch2}  
ins-pg
export b2=${install}/bin d2=${data} l2=${log}

{
  ${b1}/initdb -D ${d1} -k 2> initdb.log;
  ${b1}/pg_ctl start -D ${d1} -l ${l1};
  # T1
  # cd ${m1} && make -s -C src/test/recovery installcheck PG_TEST_NOCLEAN=1
  # T2
  # gunzip -c "~/Documents/Education/demodb/demo-20250901-3m.sql.gz" | ${b1}/psql -d postgres
  # T3  
  # ${b1}/psql --pset=pager=off -d postgres -c "
  #   create unlogged table test_gist (p point, t text, i integer);
  #   insert into test_gist select point(i,i), i::text, i from generate_series(1, 1000) as i;
  #   create index test_gist_btree on test_gist using btree (t);
  # "  
  # T4
  # ${b1}/psql --pset=pager=off -d postgres -c "
  #   create unlogged table p as select 123::int t;
  #   create index idx on p using btree (t);
  # "
  # T5
  # ${b1}/psql --pset=pager=off -d postgres -f ${notes}/case-by-qa/python/create_table_all.sql
  ${b1}/psql --pset=pager=off -d postgres -f ${notes}/case-by-qa/python/create_table_random.sql
  # ${b1}/psql --pset=pager=off -d postgres -f ${notes}/case-by-qa/python/test.sql
  ${b1}/pg_ctl stop -D ${d1};
  ${b2}/initdb -D ${d2} -k 2> initdb.log;
  ${b2}/pg_upgrade -B ${b2} -b ${b1} -D ${d2} -d ${d1};
  ${b2}/pg_ctl start -D ${d2} -l ${l2};
  ${b2}/pg_amcheck --all --install-missing
}
cd ${home}
coredumpctl --no-pager --since="2 minutes ago"

```

```text
# std-18.0;
# 19148-ent-18; # origin/16750-ent-18; # 4210c50194b54dabc8f35bc00ba582fa42810414; # ent-18.4; # 19148-ent-18; # 

```


```bash
source ${notes}/bash/func-pg.sh
# source ~/func-pg.sh

killall postgres

{
  export repo1=~/upd/pg-old;
  export repo2=~/upd/pg-new;
  export branch1=origin/std-14; #1c-17.10;
  export branch2=origin/19190-ent-18; 
}

env-pg ${repo1}
git-pg ${branch1}
ins-pg
export b1=${install}/bin d1=${data} l1=${log} m1=${build}

{
  ${b1}/initdb -D ${d1} -k 2> initdb.log;
  ${b1}/pg_ctl start -D ${d1} -l ${l1};
  ${b1}/psql --pset=pager=off -d postgres -f ${notes}/case-by-qa/python/test.sql
}
cd ${home}
coredumpctl --no-pager --since="2 minutes ago"

```


```text
на origin/ent-18
==1333589== VALGRINDERROR-BEGIN
==1333589== Invalid write of size 2
==1333589==    at 0x484F1B3: memmove (vg_replace_strmem.c:1429)
==1333589==    by 0x9E2F36: repack_heap_tuples (heap_convert.c:652)
==1333589==    by 0x200C60001FFFF: ???
==1333589==    by 0x180901: ???
==1333589==    by 0x33E00003804: ???
==1333589==  Address 0x1fff001000 is not stack'd, malloc'd or (recently) free'd
==1333589== 
==1333589== VALGRINDERROR-END
{
   <insert_a_suppression_name_here>
   Memcheck:Addr2
   fun:memmove
   fun:repack_heap_tuples
   obj:*
   obj:*
   obj:*
}
==1333589== 
==1333589== Process terminating with default action of signal 11 (SIGSEGV): dumping core
==1333589==  Access not within mapped region at address 0x1FFF001000
==1333589==    at 0x484F1B3: memmove (vg_replace_strmem.c:1429)
==1333589==    by 0x9E2F36: repack_heap_tuples (heap_convert.c:652)
==1333589==    by 0x200C60001FFFF: ???
==1333589==    by 0x180901: ???
==1333589==    by 0x33E00003804: ???
==1333589==  If you believe this happened as a result of a stack
==1333589==  overflow in your program's main thread (unlikely but
==1333589==  possible), you can try to increase the size of the
==1333589==  main thread stack using the --main-stacksize= flag.
==1333589==  The main thread stack size used in this run was 8388608.
2026-06-10 21:42:03.604 MSK [1332276] LOG:  client backend (PID 1333589) was terminated by signal 11: Segmentation fault
2026-06-10 21:42:03.604 MSK [1332276] DETAIL:  Failed process was running: ANALYZE pg_catalog.pg_collation;
2026-06-10 21:42:03.606 MSK [1332276] LOG:  terminating any other active server processes
```



```bash
env-pg() {
  export repo=$1;
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  export patch=~/upload/empty.patch
  export home=$(pwd);
  mkdir -p ${repo};
}

git-pg() {
  cd ${repo} && (

    # $1 - Create a branch by cloning over SSH with the location set to .
    tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
    echo "repo : $(pwd)"
    hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
    hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
    (ls -A . 1>/dev/null 2>&1) && (
      test -z "$(ls -A . )" && ( 
        git clone ${hub1} . || git clone ${hub2} . 
      )
    )
    # git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f $1
    git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
    mkdir -p ${build}
  )
}

ins-pg(){
  export port="${1:-5432}"
  # export port=$([[ -z "$1" ]] && 5432 || $1)
  cd ${build} && (
    echo "build : $(pwd), port : ${port}"
    echo "configure ..."
    CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
    CPPFLAGS="-DUSE_VALGRIND" \
    $(realpath --relative-to=$(pwd) ${repo})/configure \
      --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
      --prefix=${install} --with-icu --with-openssl --with-pgport=${port} \
      --quiet
    #        
    echo "install ..."
    make -sj$(nproc) install-world-bin
    make -sj$(nproc) install -C contrib/postgres_fdw
    # make -sj$(nproc) install -C src/test/modules/injection_points
  )  
}

kill-pg() {
  pid=$(ss -xlp | grep ".s.PGSQL.$1" | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
}

{
  # Issue : 18976
  export repo=~/task/18976/ent;
}

killall postgres

{
  # Issue : 19148
  export repo1=~/task/19148/std-13;
  export repo2=~/task/19148/ent-18;
}

env-pg ${repo1}
git-pg origin/std-13;
ins-pg 50432
export b1=${install}/bin d1=${data} l1=${log}
 
env-pg ${repo2}
git-pg origin/ent-18;
ins-pg
export b2=${install}/bin d2=${data} l2=${log}
echo $b1
echo $b2

{
  ${b1}/initdb -D $d1 -k 2> initdb.log;
  ${b1}/pg_ctl start -D $d1 -l $l1;
  ${b1}/psql --pset=pager=off -d postgres -c "CREATE ROLE postgres WITH SUPERUSER LOGIN CREATEDB CREATEROLE;"
  ${b1}/psql -d postgres -f ~/task/19148/upload/dump-postgrespro-std-13-v1.sql -v ON_ERROR_STOP=0
  ${b1}/pg_ctl stop -D $d1;
  ${b2}/initdb -D $d2 -k 2> initdb.log;
  ${b2}/pg_upgrade -B $b2 -b $b1 -D $d2 -d $d1;
  ${b2}/pg_ctl start -D $d2 -l $l2;
  
#  mkdir -p ${d1}
#  tar -xzf ~/task/19148/upload/data_old.tar.gz -C ${d1}/ --strip-components=1;
#  chmod 0700 ${d1}
#  chown -R jomikk:jomikk $d1
#  # можно проверить что дамп стартует
#   ${b1}/pg_ctl start -D $d1 -l $l1; 
#   ${b1}/psql --pset=pager=off -U postgres -d postgres -c "CREATE ROLE jomikk WITH SUPERUSER LOGIN CREATEDB CREATEROLE;"
#   ${b1}/pg_ctl stop -D $d1;
#  
#  # ALTER COLLATION pg_catalog."default" REFRESH VERSION
# 
#  
##  ${b1}/psql --pset=pager=off -d postgres -U postgres -c "
#
##  SELECT collname, collversion, collencoding, nspname
##FROM pg_collation c
##JOIN pg_namespace n ON n.oid = c.collnamespace
##WHERE collname = 'default' AND nspname = 'pg_catalog';"
#
##   
#  ${b2}/initdb -D $d2 -k 2> initdb.log;
##  ${b2}/pg_ctl start -D $d2 -l $l2;
##  # от имени $(whome)
## ${b2}/psql --pset=pager=off -d postgres -c "CREATE ROLE postgres WITH SUPERUSER LOGIN CREATEDB CREATEROLE;"
##  ${b2}/pg_ctl stop -D $d2;
#
#  ${b2}/pg_upgrade -U postgres -B $b2 -b $b1 -D $d2 -d $d1;
##  ${b2}/pg_ctl start -D $d2 -l $l2;
  ss -xlp | grep ".s.PGSQL.";
}

#cd ~/task/19148/upload/ && (
#  for f in ./reindex*.sql;do ${b2}/psql --pset=pager=off -d postgres -f $f > /dev/null; done
#  #${b2}/psql --pset=pager=off -d postgres -f update_extensions.sql postgres
#)
#  
for i in $(seq 5); do 
 ${b2}/vacuumdb --all --analyze-in-stages || true; 
done
#
coredumpctl --no-pager --since="2 minutes ago"
```


```bash

  sudo useradd -r -s /bin/bash -m postgres

# Или для Ubuntu/Debian
sudo adduser --system --group postgres

# Затем сменить владельца
sudo chown -R postgres:postgres $d2

# Запустить upgrade
sudo -u postgres ${b2}/pg_upgrade -U postgres -B $b2 -b $b1 -D $d2 -d $d1

# https://jira.postgrespro.ru/browse/PGPRO-19148

set -ex
export PGUSER=postgres
export PGPRO_TUNE=false
p2=~/pgpro/builds/ent-18/inst/bin
p1=~/pgpro/builds/std-13/inst/bin

$p2/initdb -U postgres -D data_new
$p2/pg_upgrade -D ./data_new -B $p2 -d ./data_old -b $p1
$p2/pg_ctl -D data_new -l logfile start

for f in ./reindex*.sql;do $p2/psql -f $f > /dev/null; done
$p2/psql -f update_extensions.sql postgres

for i in $(seq 5); do 
$p2/vacuumdb --all --analyze-in-stages || true; done
coredumpctl --no-pager
```
FSM страниц (Page Free Space Map) — это механизм в СУБД PostgreSQL, который отслеживает свободное место на страницах данных (обычно размером 8 КБ), чтобы эффективно находить место для вставки новых стро
В PostgreSQL эта информация доступна через расширение pg_freespacemap:
CREATE EXTENSION pg_freespacemap;
SELECT * FROM pg_freespacemap_relations('ваша_таблица');

```bash
time PROVE_TESTS=t/008_vacuum.pl make check -C src/test/xid-64
```






