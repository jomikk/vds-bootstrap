
```bash
source ${notes}/bash/func-pg.sh

killall postgres

{
  # User options by issue : 18065
  export repo=~/task/18065/ent;
  export branch=origin/18065-ent-17;
}

env-pg ${repo}
git-pg ${branch} ${notes}/patch/task/19065-v-test.patch
ins-pg
#export b1=${install}/bin d1=${data} l1=${log}
 
cd ${install} && (
  echo "install : $(pwd)"
  ./bin/initdb -D ${data} -k 2> initdb.log
 
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d postgres \
              -c "select pg_backend_pid(), version();
                  select * from pg_extension;"
)
  
# Set GUC
# -----------------------------------------------------------------------
cd ${install}  && (

  echo "install : $(pwd)"
  exit 0;
  declare -A gucs=(
    [u1]="user:work_mem:16MB"
    [0]="postmaster:enable_background_freezer:on"
    [1]="postmaster:bgfreezer_max_msg_size:65536"
    [2]="postmaster:bgfreezer_min_send_size:65040"
    [3]="sighup:bgfreezer_pages_per_rel_to_clean:0"
    [4]="sighup:bgfreezer_log:0"
  )
    
  set-guc 0
  set-guc 1
  set-guc 2
  set-guc 3
  set-guc 4
             
  echo "Restart ... "
  ./bin/pg_ctl restart -D ./data -l ${log}
  
  echo; echo "Check guc :"
  get-guc 0
  get-guc 1
  get-guc 2
  get-guc 3
  get-guc 4
)  
  
cd ${build} && (
  echo "build : $(pwd)"
  make -s -C src/test installcheck
)  
  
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
env-pg ~/task/18065/ent
cd ${install}  && (

  echo "install : $(pwd)"
  declare -A gucs=(
    [u1]="user:work_mem:16MB"
    [0]="postmaster:enable_background_freezer:on"
    [1]="postmaster:bgfreezer_max_msg_size:8192"
    [2]="postmaster:bgfreezer_min_send_size:65040"
    [3]="sighup:bgfreezer_pages_per_rel_to_clean:0"
    [4]="sighup:bgfreezer_log:0"
  )
    
  get-guc 0
  set-guc 0
  set-guc 1
  echo "Restart ... "
  ./bin/pg_ctl restart -D ./data -l ${log}    
  get-guc 0
  get-guc 1
  get-guc 2
  get-guc 3
  
)
cd ${home}
```

```bash
source ${notes}/bash/func-pg.sh
env-pg ~/task/18065/ent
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
env-pg ~/task/18065/ent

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


```bash
while true; do
  ps aux | grep "[b]ackground freezer"
  sleep 5
done
```

```bash
cd ${install} && (
  # Запуск ПГ под Valgrind
  export SRC=${repo}
  export BIN=${install}/bin
  ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
)

cd ${build} && (
  while true; do
    echo "build : $(pwd)"
    make -s -C src/test/regress installcheck
  done
)
```



```bash
# Action 3
# ----------------------------------------------------------------------------------------------------------------------
source ${notes}/bash/func-pg.sh
env-pg ~/task/18065/ent

cd ${install}  && (
  ./bin/pgbench -n -j$(nproc) -c 100 -T 3600 -P 60 -f "${notes}/sql-by-tasks/18065-c-by-16608.sql" postgres
)
cd -
```

```bash
# Action 3
# ----------------------------------------------------------------------------------------------------------------------
pfx=~/task/16750/sandbox/ent && cd ${pfx} && (
  export SRC=~/task/16750/ent
  export BIN=./bin
  ./bin/pg_ctl start -D ./data -l ./data/postgresql.log -p ~/task/16750/ent/.ci/pg_valgrind
  # ./bin/pgbench -n -j$(nproc) -c 100 -T 3600 -P 60 -f "${notes}/sql-by-tasks/16750-c-air.sql" demo
  ./bin/pgbench -n -j$(nproc) -c 100 -T 3600 -P 60 -f "${notes}/sql-by-tasks/16750-c-ent-data-1.sql" postgres
)
cd -
```


```bash
{
  # Issue : 18065
  export repo=/tmp/ent;
  export branch=origin/18065-ent-master;
  export patch=${notes}/patch/task/empty.patch
  
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  
  home=$(pwd);
  mkdir -p ${repo};
}

cd ${install}  && (

  echo "install : $(pwd)"
  
  declare -A gucs=(
    [u1]="user:work_mem:16MB"
    [0]="postmaster:enable_background_freezer:on"
    [1]="postmaster:bgfreezer_max_msg_size:1024"
    [2]="postmaster:bgfreezer_min_send_size:256"
    [3]="sighup:bgfreezer_pages_per_rel_to_clean:0"
    [4]="sighup:bgfreezer_log:0"
  )
    
  get-guc() {  
    if [[ -n "${gucs[$1]}" ]]; then
      IFS=':' read -r context guc value <<< "${gucs[$1]}"
      export context guc value
    else
      echo "Unknown GUC : $1"
      exit 1
    fi
    
    export stmt="
                 select 'current_setting' as method, '${guc}' as name, current_setting('${guc}') as value;
                 select 'pg_file_settings' as method, name, setting as value, applied, error  
                   from pg_file_settings where name = '${guc}';
                "               
    
    echo "conf : "
    sed -n "/^#\?${guc}/{=;p}" ${conf}
    echo "stmt :"
    ./bin/psql --pset=pager=off -d postgres -c "${stmt}"
  }
  
  set-guc() {  
    if [[ -n "${gucs[$1]}" ]]; then
      IFS=':' read -r context guc value <<< "${gucs[$1]}"
      export context guc value
    else
      echo "Unknown GUC : $1"
      exit 1
    fi
    
    echo "Try set guc : ${guc}"
    if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]] 
    then
      echo "${guc} = ${value}" >> ${conf}
    else
      sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf} 
    fi
  }
  
  echo "Get guc (by ${conf}):"
  get-guc 2
  set-guc 2
    get-guc 1
  set-guc 1
             
  echo "Restart ... "
  ./bin/pg_ctl restart -D ./data -l ${log}
  
  echo; echo "Check guc :"
  get-guc 2
)
```

Запускаем `Action 1` - непрерывное повторение регрессионного теста,
в то же самое (одновременно) время выполняем действии `Action 2` -
при включенной опции (enable_background_freezer = on) закрываем
в процессе background freezer его udp сокет.

```bash
# Action 1
{
  # Issue : 18065
  export repo=/tmp/ent;
  export branch=origin/18065-ent-master;
  export patch=${notes}/patch/task/empty.patch
  
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  
  home=$(pwd);
  mkdir -p ${repo};
}

cd ${install} && (

  # Этап 1: Инициализация (создание таблиц)
  ./bin/pgbench -i postgres --fillfactor=10
  
  # Этап 2: Запуск теста
  # ./bin/pgbench -j$(nproc) -c 10 -t 50 -P 10 postgres
  ./bin/pgbench -j$(nproc) -c 10 -T 3600 -P 60 postgres
)
cd -  
# ss -xlp | grep .s.PGSQL.
# coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
# Action 2
{
  # Issue : 18065
  export repo=/tmp/ent;
  export branch=origin/18065-ent-master;
  export patch=${notes}/patch/task/empty.patch
  
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  
  home=$(pwd);
  mkdir -p ${repo};
}

cd ${build} && (
  echo "build : $(pwd)"
  make -C src/test/regress installcheck
  # make -s -C src/pl/plpython installcheck
)
```


