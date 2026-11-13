
```bash
source ${notes}/bash/func-pg.sh

killall postgres

{
  # User options by issue : 18463
  export repo=~/task/18463/ent;
  export branch=origin/18463-ent-master;
}

env-pg ${repo}
git-pg ${branch}
ins-pg

cd ${install} && (
  echo "install : $(pwd)"
  ./bin/initdb -D ${data} -k 2> initdb.log
 
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d postgres \
              -c "select pg_backend_pid(), version();
                  select * from pg_extension;"
)
  
#cd ${build} && (
#  echo "build : $(pwd)"
#  make -s -C src/test installcheck
#)  
  
#cd ${install} && (
#  # Запуск ПГ под Valgrind
#  export SRC=${repo}
#  export BIN=${install}/bin
#  ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
#)
#  
#cd ${build} && (
#  echo "build : $(pwd)"
#  make -C src/test/regress installcheck
#  # make -s -C src/pl/plpython installcheck
#)
  
cd ${home}
ps aux | grep [p]ostgres:

# grep VALGRINDERROR $l2
coredumpctl --no-pager --since="2 minutes ago"
```


```bash
source ${notes}/bash/func-pg.sh
killall postgres

{
  # User options by issue : 18463
  export repo=~/task/18463/ent;
  export branch=origin/18463-ent-master;
  declare -A gucs=(
    [0]="postmaster:enable_background_freezer:on"
    [1]="postmaster:bgfreezer_max_msg_size:65536"
    [2]="postmaster:bgfreezer_min_send_size:65040"
    [3]="sighup:bgfreezer_pages_per_rel_to_clean:0"
    [4]="sighup:bgfreezer_log:0"
  )
}
#  ${notes}/patch/task/19065-v-test.patch
env-pg ${repo}
git-pg ${branch} ${notes}/patch/task/18463.patch
ins-v-pg

echo "install : ${install}"
init-pg
start-pg
set-guc 0 1
valg-pg
psql-c "select pg_backend_pid(), version(); select * from pg_extension;"
log-pg
#psql-c "ALTER SYSTEM SET bgfreezer_log = 1;SELECT pg_reload_conf();SET enable_background_freezer = 'on';SET test.rows = 20_000; DROP TABLE if exists test;"
#psql-f ${notes}/sql-by-tasks/18463-c-CFT-v2.sql

cd ${build} && (
  echo "build : $(pwd)"
  make -s -C src/test installcheck
)
log-pg
  
#cd ${install} && (
#  # Запуск ПГ под Valgrind
#  export SRC=${repo}
#  export BIN=${install}/bin
#  ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
#)
#  
#cd ${build} && (
#  echo "build : $(pwd)"
#  make -C src/test/regress installcheck
#  # make -s -C src/pl/plpython installcheck
#)
  
cd ${home}
ps aux | grep [p]ostgres:

# grep VALGRINDERROR $l2
coredumpctl --no-pager --since="2 minutes ago"
```


```bash
source ${notes}/bash/func-pg.sh
# source ~/func-pg.sh

killall postgres
kill-pg 5432

{
  export repo1=~/upd/pg-old;
  export repo2=~/upd/pg-new;
  export branch1=origin/std-14; #1c-17.10;
  export branch2=origin/18463-ent-master; 
  declare -A gucs=(
    [0]="postmaster:enable_background_freezer:on"
    [1]="postmaster:bgfreezer_max_msg_size:65536"
    [2]="postmaster:bgfreezer_min_send_size:65040"
    [3]="sighup:bgfreezer_pages_per_rel_to_clean:0"
    [4]="sighup:bgfreezer_log:0"
  )
}

env-pg ${repo1}
git-pg ${branch1}
ins-pg 50432
init-pg
start-pg
psql-f ${notes}/sql-by-tasks/18463-c-CFT-v2.sql
stop-pg
export b1=${install}/bin d1=${data} l1=${log} m1=${build}

env-pg ${repo2}
git-pg ${branch2} ${notes}/patch/task/18463.patch
ins-pg
init-pg
export b2=${install}/bin d2=${data} l2=${log}

{
  ${b2}/pg_upgrade -B ${b2} -b ${b1} -D ${d2} -d ${d1};
  ${b2}/pg_ctl start -D ${d2} -l ${l2};
  log-pg
  (
    set-guc 0 1
  )
  echo "-----------------------------------------------"
  ${b2}/pg_amcheck --all --install-missing
}

cd ${home}
coredumpctl --no-pager --since="2 minutes ago"

```



```bash
{
  source ${notes}/bash/func-pg.sh
  env-pg ~/task/18463/ent
  # psql-f ${notes}/sql-by-tasks/18463-c-CFT.sql
  # ${install}/bin/pg_amcheck --all --install-missing
  log-pg
}
```

```bash
source ${notes}/bash/func-pg.sh
env-pg ~/task/18463/ent
cd ${build} && (
  echo "build : $(pwd)"
  make -s -C src/test installcheck
) 
cd ${home}
```

```bash
# Если патч или макрос исполнен, то всегда можем посмотреть как отрабатывает БД на измененном коде.
# ----------------------------------------------------------------------------------------------------------------------
source ${notes}/bash/func-pg.sh
env-pg ~/task/18463/ent

cd ${data} && (
  
  tokens=(
    'background freezer'
    'background freezer, BgFreezerMain'
    'background freezer, skip'
    'background freezer, send'
    '_bf_cleanupPage reloid'
    '_bf_cleanupPage(finish)'
    '_bf_processCollectionsOfRelations'
    'background freezer, process page'
    'VALGRINDERROR'
  );
    
  logs=(
    ${log}
  );
    
  for log_item in "${logs[@]}"; do
    echo "log : ${log_item}"
    for token in "${tokens[@]}"; do grep "${token}" ${log_item} | echo "${token} = $(wc -l)"; done   
  done
)
cd ${home}
```



```text
2026-06-17 10:59:11.786 MSK [138607] LOG:  Start CFS version 0.55 supported compression algorithms pglz,zlib GC enabled
2026-06-17 10:59:11.813 MSK [138607] LOG:  starting PostgreSQL 19devel on x86_64-pc-linux-gnu, compiled by gcc (GCC) 16.1.1 20260501 (Red Hat 16.1.1-1), 64-bit
2026-06-17 10:59:11.874 MSK [138607] LOG:  listening on IPv6 address "::1", port 5432
2026-06-17 10:59:11.875 MSK [138607] LOG:  listening on IPv4 address "127.0.0.1", port 5432
2026-06-17 10:59:11.891 MSK [138607] LOG:  listening on Unix socket "/tmp/.s.PGSQL.5432"
2026-06-17 10:59:11.985 MSK [138620] LOG:  database system was shut down at 2026-06-17 10:59:03 MSK
2026-06-17 10:59:12.317 MSK [138607] LOG:  database system is ready to accept connections
2026-06-17 10:59:12.380 MSK [138627] LOG:  starting background freezer (worker: enabled, backends: enabled)
2026-06-17 10:59:14.935 MSK [138607] LOG:  received SIGHUP, reloading configuration files
2026-06-17 10:59:14.954 MSK [138607] LOG:  parameter "bgfreezer_log" changed to "1"
--138656-- warning: evaluate_Dwarf3_Expr: unhandled DW_OP_ 0x9b
--138656-- warning: evaluate_Dwarf3_Expr: unhandled DW_OP_ 0x9b
--138656-- warning: evaluate_Dwarf3_Expr: unhandled DW_OP_ 0x9b
--138656-- warning: evaluate_Dwarf3_Expr: unhandled DW_OP_ 0x9b
--138656-- warning: evaluate_Dwarf3_Expr: unhandled DW_OP_ 0x9b
--138656-- warning: evaluate_Dwarf3_Expr: unhandled DW_OP_ 0x9b
--138656-- warning: evaluate_Dwarf3_Expr: unhandled DW_OP_ 0x9b
--138656-- warning: evaluate_Dwarf3_Expr: unhandled DW_OP_ 0x9b
--138656-- warning: evaluate_Dwarf3_Expr: unhandled DW_OP_ 0x9b
--138656-- warning: evaluate_Dwarf3_Expr: unhandled DW_OP_ 0x9b
==138627== VALGRINDERROR-BEGIN
==138627== Conditional jump or move depends on uninitialised value(s)
==138627==    at 0xCBCB7A: adjust_sign (snprintf.c:1502)
==138627==    by 0xCBC128: fmtint (snprintf.c:1091)
==138627==    by 0xCBB143: dopr (snprintf.c:628)
==138627==    by 0xCBA4B9: pg_vsnprintf (snprintf.c:195)
==138627==    by 0xCA954A: pvsnprintf (psprintf.c:107)
==138627==    by 0xCAB54E: appendStringInfoVA (stringinfo.c:244)
==138627==    by 0xC32F06: errmsg_internal (elog.c:1169)
==138627==    by 0x920FDB: _bf_processCollectionsOfRelations (bgfreezer.c:1179)
==138627==    by 0x92020B: BgFreezerMain (bgfreezer.c:650)
==138627==    by 0x92682F: postmaster_child_launch (launch_backend.c:312)
==138627==    by 0x92D92D: StartChildProcess (postmaster.c:4273)
==138627==    by 0x92A318: StartChildBgfreezerProcess (postmaster.c:1754)
==138627==    by 0x92C8FC: LaunchMissingBackgroundProcesses (postmaster.c:3564)
==138627==    by 0x92A4C7: ServerLoop (postmaster.c:1829)
==138627==    by 0x929DBF: PostmasterMain (postmaster.c:1487)
==138627==    by 0x7B5025: main (main.c:232)
==138627==  Uninitialised value was created by a stack allocation
==138627==    at 0x920F41: _bf_processCollectionsOfRelations (bgfreezer.c:1156)
==138627== 
==138627== VALGRINDERROR-END
{
   <insert_a_suppression_name_here>
   Memcheck:Cond
   fun:adjust_sign
   fun:fmtint
   fun:dopr
   fun:pg_vsnprintf
   fun:pvsnprintf
   fun:appendStringInfoVA
   fun:errmsg_internal
   fun:_bf_processCollectionsOfRelations
   fun:BgFreezerMain
   fun:postmaster_child_launch
   fun:StartChildProcess
   fun:StartChildBgfreezerProcess
   fun:LaunchMissingBackgroundProcesses
   fun:ServerLoop
   fun:PostmasterMain
   fun:main
}
==138627== VALGRINDERROR-BEGIN
==138627== Conditional jump or move depends on uninitialised value(s)
==138627==    at 0xCBC150: fmtint (snprintf.c:1103)
==138627==    by 0xCBB143: dopr (snprintf.c:628)
==138627==    by 0xCBA4B9: pg_vsnprintf (snprintf.c:195)
==138627==    by 0xCA954A: pvsnprintf (psprintf.c:107)
==138627==    by 0xCAB54E: appendStringInfoVA (stringinfo.c:244)
==138627==    by 0xC32F06: errmsg_internal (elog.c:1169)
==138627==    by 0x920FDB: _bf_processCollectionsOfRelations (bgfreezer.c:1179)
==138627==    by 0x92020B: BgFreezerMain (bgfreezer.c:650)
==138627==    by 0x92682F: postmaster_child_launch (launch_backend.c:312)
==138627==    by 0x92D92D: StartChildProcess (postmaster.c:4273)
==138627==    by 0x92A318: StartChildBgfreezerProcess (postmaster.c:1754)
==138627==    by 0x92C8FC: LaunchMissingBackgroundProcesses (postmaster.c:3564)
==138627==    by 0x92A4C7: ServerLoop (postmaster.c:1829)
==138627==    by 0x929DBF: PostmasterMain (postmaster.c:1487)
==138627==    by 0x7B5025: main (main.c:232)
==138627==  Uninitialised value was created by a stack allocation
==138627==    at 0x920F41: _bf_processCollectionsOfRelations (bgfreezer.c:1156)
==138627== 
==138627== VALGRINDERROR-END
{
   <insert_a_suppression_name_here>
   Memcheck:Cond
   fun:fmtint
   fun:dopr
   fun:pg_vsnprintf
   fun:pvsnprintf
   fun:appendStringInfoVA
   fun:errmsg_internal
   fun:_bf_processCollectionsOfRelations
   fun:BgFreezerMain
   fun:postmaster_child_launch
   fun:StartChildProcess
   fun:StartChildBgfreezerProcess
   fun:LaunchMissingBackgroundProcesses
   fun:ServerLoop
   fun:PostmasterMain
   fun:main
}
==138627== VALGRINDERROR-BEGIN
==138627== Use of uninitialised value of size 8
==138627==    at 0xCBC1B4: fmtint (snprintf.c:1117)
==138627==    by 0xCBB143: dopr (snprintf.c:628)
==138627==    by 0xCBA4B9: pg_vsnprintf (snprintf.c:195)
==138627==    by 0xCA954A: pvsnprintf (psprintf.c:107)
==138627==    by 0xCAB54E: appendStringInfoVA (stringinfo.c:244)
==138627==    by 0xC32F06: errmsg_internal (elog.c:1169)
==138627==    by 0x920FDB: _bf_processCollectionsOfRelations (bgfreezer.c:1179)
==138627==    by 0x92020B: BgFreezerMain (bgfreezer.c:650)
==138627==    by 0x92682F: postmaster_child_launch (launch_backend.c:312)
==138627==    by 0x92D92D: StartChildProcess (postmaster.c:4273)
==138627==    by 0x92A318: StartChildBgfreezerProcess (postmaster.c:1754)
==138627==    by 0x92C8FC: LaunchMissingBackgroundProcesses (postmaster.c:3564)
==138627==    by 0x92A4C7: ServerLoop (postmaster.c:1829)
==138627==    by 0x929DBF: PostmasterMain (postmaster.c:1487)
==138627==    by 0x7B5025: main (main.c:232)
==138627==  Uninitialised value was created by a stack allocation
==138627==    at 0x920F41: _bf_processCollectionsOfRelations (bgfreezer.c:1156)
==138627== 
==138627== VALGRINDERROR-END
{
   <insert_a_suppression_name_here>
   Memcheck:Value8
   fun:fmtint
   fun:dopr
   fun:pg_vsnprintf
   fun:pvsnprintf
   fun:appendStringInfoVA
   fun:errmsg_internal
   fun:_bf_processCollectionsOfRelations
   fun:BgFreezerMain
   fun:postmaster_child_launch
   fun:StartChildProcess
   fun:StartChildBgfreezerProcess
   fun:LaunchMissingBackgroundProcesses
   fun:ServerLoop
   fun:PostmasterMain
   fun:main
}
==138627== VALGRINDERROR-BEGIN
==138627== Conditional jump or move depends on uninitialised value(s)
==138627==    at 0xCBC1DC: fmtint (snprintf.c:1119)
==138627==    by 0xCBB143: dopr (snprintf.c:628)
==138627==    by 0xCBA4B9: pg_vsnprintf (snprintf.c:195)
==138627==    by 0xCA954A: pvsnprintf (psprintf.c:107)
==138627==    by 0xCAB54E: appendStringInfoVA (stringinfo.c:244)
==138627==    by 0xC32F06: errmsg_internal (elog.c:1169)
==138627==    by 0x920FDB: _bf_processCollectionsOfRelations (bgfreezer.c:1179)
==138627==    by 0x92020B: BgFreezerMain (bgfreezer.c:650)
==138627==    by 0x92682F: postmaster_child_launch (launch_backend.c:312)
==138627==    by 0x92D92D: StartChildProcess (postmaster.c:4273)
==138627==    by 0x92A318: StartChildBgfreezerProcess (postmaster.c:1754)
==138627==    by 0x92C8FC: LaunchMissingBackgroundProcesses (postmaster.c:3564)
==138627==    by 0x92A4C7: ServerLoop (postmaster.c:1829)
==138627==    by 0x929DBF: PostmasterMain (postmaster.c:1487)
==138627==    by 0x7B5025: main (main.c:232)
==138627==  Uninitialised value was created by a stack allocation
==138627==    at 0x920F41: _bf_processCollectionsOfRelations (bgfreezer.c:1156)
==138627== 
==138627== VALGRINDERROR-END
{
   <insert_a_suppression_name_here>
   Memcheck:Cond
   fun:fmtint
   fun:dopr
   fun:pg_vsnprintf
   fun:pvsnprintf
   fun:appendStringInfoVA
   fun:errmsg_internal
   fun:_bf_processCollectionsOfRelations
   fun:BgFreezerMain
   fun:postmaster_child_launch
   fun:StartChildProcess
   fun:StartChildBgfreezerProcess
   fun:LaunchMissingBackgroundProcesses
   fun:ServerLoop
   fun:PostmasterMain
   fun:main
}
2026-06-17 10:59:33.573 MSK [138627] LOG:  background freezer, process page collection (0): OldestXmin=779, MultiXactCutoff=1
2026-06-17 10:59:33.601 MSK [138627] LOG:  _bf_cleanupPage reloid=16385, block=0, xid=777
2026-06-17 10:59:33.651 MSK [138627] LOG:  _bf_cleanupPage(finish) reloid=16385, block=0, tuples deleted=0, freespace=0
2026-06-17 10:59:33.652 MSK [138627] LOG:  _bf_cleanupPage reloid=16385, block=1, xid=777
2026-06-17 10:59:33.655 MSK [138627] LOG:  _bf_cleanupPage(finish) reloid=16385, block=1, tuples deleted=0, freespace=0
2026-06-17 10:59:33.655 MSK [138627] LOG:  _bf_cleanupPage reloid=16385, block=2, xid=777
2026-06-17 10:59:33.658 MSK [138627] LOG:  _bf_cleanupPage(finish) reloid=16385, block=2, tuples deleted=0, freespace=0
2026-06-17 10:59:33.658 MSK [138627] LOG:  _bf_cleanupPage reloid=16385, block=3, xid=777
2026-06-17 10:59:33.661 MSK [138627] LOG:  _bf_cleanupPage(finish) reloid=16385, block=3, tuples deleted=0, freespace=0
2026-06-17 10:59:33.661 MSK [138627] LOG:  _bf_cleanupPage reloid=16385, block=4, xid=777
2026-06-17 10:59:33.664 MSK [138627] LOG:  _bf_cleanupPage(finish) reloid=16385, block=4, tuples deleted=0, freespace=0
2026-06-17 10:59:33.664 MSK [138627] LOG:  _bf_cleanupPage reloid=16385, block=5, xid=777
2026-06-17 10:59:33.667 MSK [138627] LOG:  _bf_cleanupPage(finish) reloid=16385, block=5, tuples deleted=0, freespace=0
```


