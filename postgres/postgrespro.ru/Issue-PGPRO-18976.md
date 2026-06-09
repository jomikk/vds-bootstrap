

```bash
{
  # Issue : 18976
  export repo=~/task/18976/ent;
  
  # TopTransactionContext
  export branch=origin/18976-ent-14;

  # CurTransactionContext 
  #  export branch=9091437cb17bfd5fedb4df340098f2e922b54d11;
 
  export patch=~/upload/empty.patch
  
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
  test -f ${patch} && (
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} && echo "git apply ${patch}"
    ) || exit 0
  )
}

kill-pg() {
  pid=$(ss -xlp | grep ".s.PGSQL.$1" | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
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
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
  CPPFLAGS="-DUSE_VALGRIND" \
  $(realpath --relative-to=$(pwd) ${repo})/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
    --prefix=${install} \
    --quiet
#   
  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) install -C contrib/postgres_fdw
  make -sj$(nproc) install -C src/test/modules/injection_points 
)

cd ${install} && (
  echo "install : $(pwd)"
  ./bin/initdb -D ${data} -k 2> initdb.log
  
  echo 'postgresql.conf ...'
  sed -i "s/^#\?shared_preload_libraries = .*$/shared_preload_libraries = 'in_memory'/" ${conf}
  sed -n '/^shared_preload_libraries/{=;p}' ${conf} 
#  {
#    echo "in_memory.max_size = '1GB'"
#    echo "in_memory.max_tables = 10"
#  } >> ${conf}
    
#  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
#  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}
#     
#  sed -n '/^in_memory.max_size/{=;p}' ${conf}
#  sed -n '/^log_min_messages/{=;p}' ${conf}
#  sed -n '/^log_min_error_statement/{=;p}' ${conf}
     
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d postgres \
              -c "select pg_backend_pid(), version();
                  select * from pg_extension;"
)
  
cd ${build} && (
  echo "build : $(pwd)"
  make -s -C src/test installcheck
)  
  
cd ${install} && (
  # Запуск ПГ под Valgrind
  export SRC=${repo}
  export BIN=${install}/bin
  ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
)

cd ${build} && (
  echo "build : $(pwd)"
  make -C src/test installcheck 
  
  # make -sj$(nproc) install -C contrib/postgres_fdw installcheck
 
)
  
#cd ${build}/src/test/regress && (
#  while true; do
#  ./pg_regress \
#    --inputdir=${repo}/src/test/regress \
#    --dlpath=${build}/src/test/regress \
#    --bindir=${install}/bin \
#    --max-concurrent-tests=20 \
#    test_setup create_view create_index | tee /dev/tty | grep -q "not ok 3" && exit 0;
#  done 
#)

cd ${install} && ( 
      grep VALGRINDERROR ${log}
)

cd ${home}
ss -xlp | grep .s.PGSQL.
coredumpctl --no-pager --since="2 minutes ago"
```




```bash
{
  # Issue : 18976
  export repo=~/task/18976/ent2;
  
  # TopTransactionContext
  # export branch=origin/18976-ent-master;

  # CurTransactionContext 
  export branch=9091437cb17bfd5fedb4df340098f2e922b54d11;
  
  export patch=~/upload/empty.patch
  
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  
  export port=54321
  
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
  test -f ${patch} && (
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} && echo "git apply ${patch}"
    ) || exit 0
  )
}

kill-pg() {
  pid=$(ss -xlp | grep ".s.PGSQL.$1" | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}($1)")
}

cd ${repo} && (
  kill-pg ${port}
  set-git ${branch}
  mkdir -p ${build}
)

cd ${build} && (
  echo "build : $(pwd)"
  echo "gcc : $(gcc --version)"
  echo "configure ..."  
  echo "realpath --relative-to=\$(pwd) \${repo} : $(realpath --relative-to=$(pwd) ${repo})"
  # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
  CPPFLAGS="-DUSE_VALGRIND" \
  $(realpath --relative-to=$(pwd) ${repo})/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
    --prefix=${install} --with-pgport=${port} \
    --quiet
#   
  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) install -C contrib/postgres_fdw
  make -sj$(nproc) install -C src/test/modules/injection_points 
)

cd ${install} && (
  echo "install : $(pwd)"
  ./bin/initdb -D ${data} -k 2> initdb.log
  
  echo 'postgresql.conf ...'
  sed -i "s/^#\?shared_preload_libraries = .*$/shared_preload_libraries = 'in_memory'/" ${conf}
  sed -n '/^shared_preload_libraries/{=;p}' ${conf} 
#  {
#    echo "in_memory.max_size = '1GB'"
#    echo "in_memory.max_tables = 10"
#  } >> ${conf}
    
#  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
#  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}
#     
#  sed -n '/^in_memory.max_size/{=;p}' ${conf}
#  sed -n '/^log_min_messages/{=;p}' ${conf}
#  sed -n '/^log_min_error_statement/{=;p}' ${conf}
     
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d postgres \
              -c "select pg_backend_pid(), version();
                  select * from pg_extension;"
)
  
#cd ${build} && (
#  echo "build : $(pwd)"
#  make -s -C src/test/cfs installcheck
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
#  
#   make -sj$(nproc) install -C contrib/postgres_fdw installcheck
# 
#)
  
#cd ${build}/src/test/regress && (
#  while true; do
#  ./pg_regress \
#    --inputdir=${repo}/src/test/regress \
#    --dlpath=${build}/src/test/regress \
#    --bindir=${install}/bin \
#    --max-concurrent-tests=20 \
#    test_setup create_view create_index | tee /dev/tty | grep -q "not ok 3" && exit 0;
#  done 
#)

cd ${install} && ( 
      grep VALGRINDERROR ${log}
)

cd ${home}
ss -xlp | grep .s.PGSQL.
coredumpctl --no-pager --since="2 minutes ago"
```


```bash
watch -n 1 'ps aux | grep "[p]ostgres: jomikk"'
watch -n 1 'cat /proc/{47265,47338}/status | grep [V]m'
```


```sql
[~d.koval], нашел пример, показывающий, что решая проблему с чрезмерным потреблением памяти в одном кейсе, ухудшаем производительность в другом.

-- Коммит правки
do $$
    declare
        p_total_bytes_top bigint;
    begin
        for i in 1 .. 10000
            loop
                begin
                    execute format('create temp table t%s (id int)', i);
                    commit;
                exception when others then
                    rollback;
                end;
            end loop;

        select sum(total_bytes) into p_total_bytes_top
        from pg_backend_memory_contexts;
        raise notice 'TopTransactionContext: %', pg_size_pretty(p_total_bytes_top);
    end $$;
-- for i in 1 .. 400000 : TopTransactionContext: 103 MB
-- completed in 19 m 23 s 199 ms

-- for i in 1 .. 1000000 : TopTransactionContext: 169 MB
-- completed in 1 h 22 m 28 s 125 ms

-- Коммит перед правкой
do $$
    declare
        p_total_bytes_top bigint;
    begin
        for i in 1 .. 10000
            loop
                begin
                    execute format('create temp table t%s (id int)', i);
                    commit;
                exception when others then
                    rollback;
                end;
            end loop;

        select sum(total_bytes) into p_total_bytes_top
        from pg_backend_memory_contexts;
        raise notice 'CurTransactionContext: %', pg_size_pretty(p_total_bytes_top);
    end $$;
-- for i in 1 .. 400000 : CurTransactionContext: 103 MB
-- completed in 13 m 20 s 969 ms

-- for i in 1 .. 1000000 : CurTransactionContext: 169 MB
-- completed in 39 m 0 s 155 ms

/* 
TopTransactionContext:
VmPeak:   681444 kB
VmSize:   665820 kB
VmLck:         0 kB
VmPin:         0 kB
VmHWM:    376096 kB
VmRSS:    361468 kB
VmData:   204716 kB
VmStk:       136 kB
VmExe:      8992 kB
VmLib:      7580 kB
VmPTE:       836 kB
VmSwap:        0 kB

CurTransactionContext:
VmPeak:   670272 kB
VmSize:   654868 kB
VmLck:         0 kB
VmPin:         0 kB
VmHWM:    364920 kB
VmRSS:    350616 kB
VmData:   193760 kB
VmStk:       136 kB
VmExe:      8992 kB
VmLib:      7580 kB
VmPTE:       808 kB
VmSwap:        0 kB
*/

/*
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
  CPPFLAGS="-DUSE_VALGRIND" \
  $(realpath --relative-to=$(pwd) ${repo})/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
    --prefix=${install} \
    --quiet
*/

```







