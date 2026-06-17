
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
git-pg ${branch}
ins-pg

echo "install : ${install}"
init-pg
set-guc 0 1
start-pg
psql-c "select pg_backend_pid(), version(); select * from pg_extension;"
psql-f ${notes}/sql-by-tasks/18463-c-CFT.sql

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
env-pg ~/task/18463/ent
cd ${install}  && (

  echo "install : $(pwd)"
  declare -A gucs=(
    [0]="postmaster:enable_background_freezer:on"
    [1]="postmaster:bgfreezer_max_msg_size:65536"
    [2]="postmaster:bgfreezer_min_send_size:65040"
    [3]="sighup:bgfreezer_pages_per_rel_to_clean:0"
    [4]="sighup:bgfreezer_log:0"
  )
    
  set-guc 0 1
  echo "Restart ... "
  ./bin/pg_ctl restart -D ./data -l ${log}    
  get-guc 0
 
)
cd ${home}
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

cd ${install} && (
  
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
    'data/postgresql.log'
  );
    
  for log in "${logs[@]}"; do
    echo "log : ${log}"
    for token in "${tokens[@]}"; do grep "${token}" ${log} | echo "${token} = $(wc -l)"; done   
  done
)
cd ${home}
```



