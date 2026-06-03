



```bash
{
  export test=bg1
  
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

set-git() {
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

kill-pg() {
  pid=$(ss -xlp | grep .s.PGSQL.$1 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
}

cd ${repo} && (
  kill-pg 5432
  set-git ${branch}
  mkdir -p ${build}
)

cd ${build} && (
  echo "build : $(pwd)"
  echo "gcc : $(gcc --version)"
  echo "configure ..."  
  echo "realpath --relative-to=\$(pwd) \${repo} : $(realpath --relative-to=$(pwd) ${repo})"
  # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes -DTRACE_BGFREEZER" \
  CPPFLAGS="-DUSE_VALGRIND" \
  $(realpath --relative-to=$(pwd) ${repo})/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
    --prefix=${install} \
    --quiet

  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) -C src/test/modules/injection_points install
)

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
  get-guc 0
  get-guc 1
  get-guc 2
  get-guc 3
  get-guc 4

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
  
#cd ${install}  && (
#  ./bin/psql --pset=pager=off -d postgres -f ${notes}/sql-by-tasks/18065-c-by-16608.sql
#)
  
cd ${build} && (
  echo "build : $(pwd)"
  make -s -C src/test/regress installcheck
)  
  
cd ${install} && (
  # Запуск ПГ под Valgrind
  export SRC=${repo}
  export BIN=${install}/bin
  ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
)
  
cd ${build} && (
  echo "build : $(pwd)"
  make -C src/test/regress installcheck
  # make -s -C src/pl/plpython installcheck
)
  
cd ${home}
ps aux | grep [p]ostgres:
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


