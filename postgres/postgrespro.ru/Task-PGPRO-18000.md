
### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ss -tulpn | grep :14886
```

### Guid
```bash
cat /proc/sys/kernel/random/uuid
```

```bash
# Исправить компилятор в кэше
sudo rm /usr/lib64/ccache/gcc
sudo ln -s /usr/bin/gcc /usr/lib64/ccache/gcc
gcc --version
# gcc (GCC) 15.2.1 20260123 (Red Hat 15.2.1-7)
# Copyright (C) 2025 Free Software Foundation, Inc.
# This is free software; see the source for copying conditions.  There is NO
# warranty; not even for MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE
```


### Pro


```bash
# Build
# ---------------------------------------------------------
: '
 Сначала тестируется PGPRO-18000 на ветках 18000-08-std-xx-add-kcache-subtree-qa. 
 В ветки с окончанием -qa уже влиты нужные задачи.
 Затем вливаются PGPRO-18349 (нужна только для 15й версии) и PGPRO-18205 в любом порядке (они отдельно не тестируются). 
 PGPRO-18020 влито в pg_stat_kcache. После этого вливается PGPRO-18000 
' 
{
  export repo=~/task/18000/std;
  
  # Вариант, когда директория сборки отделена от директории депозитария.
  # export build=${repo}/build;
  # Вариант, когда сборка применима и для применения .ci c Valgrind
  export build=${repo};
  
  export install=${build}/install;
  export data=${install}/data;
  
  export branch=origin/18000-08-std-18-add-kcache-subtree-qa;
#  export branch=origin/18000-08-std-17-add-kcache-subtree-qa;
#  export branch=origin/18000-08-std-16-add-kcache-subtree-qa;
#  export branch=origin/18000-08-std-15-add-kcache-subtree-qa;
  
  export patch=${notes}/patch/task/empty.patch;  
  export port=5432;
  
  export home=$(pwd);
  mkdir -p ${repo};
}

cd ${repo} && (
  echo "repo : $(pwd)"
  
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && \
    (kill -9 ${pid} && echo "kill pid [${pid}] by socket .s.PGSQL.${port}")

  (ls -A . 1>/dev/null 2>&1) && \
    (test -z "$(ls -A . )" && (git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git . ))
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${branch}
  git --no-pager log -n 5 --date=iso --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
    
  git apply --check --allow-empty ${patch} && (git apply --allow-empty ${patch} && echo "git apply ${patch}") || exit 0
  
  mkdir -p ${build}
)
  
cd ${build} && (
  echo "build : $(pwd)"
  echo "configure ..."
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND" ${repo}/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points --enable-pg-stat-kcache \
    --prefix=${install} --with-pgport=${port} \
    --quiet

  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) -C src/test/modules/injection_points install
  make -sj$(nproc) -C contrib/pg_stat_kcache install

  echo "check : contrib/pg_stat_kcache ... "
  make -sj$(nproc) -C contrib/pg_stat_kcache check
  
  mkdir -p ${install}
)

cd ${install} && (
  echo "install : $(pwd)"
  test -d ${data} || ./bin/initdb -D ${data} -k
      
  log=${data}/postgresql.log
  conf=${data}/postgresql.conf
  hba=${data}/pg_hba.conf
      
  echo 'postgresql.conf ...'
  {
    echo "pgpro_stats.max = 10000"
    echo "pgpro_stats.track = all"
    echo "shared_preload_libraries = 'pg_stat_statements,pg_stat_kcache'"
  } >> ${conf}
#  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
#  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}
  sed -i "s/^#\?max_prepared_transactions = .*$/max_prepared_transactions = 5/" ${conf} 
  sed -i "s/^#\?compute_query_id = .*$/compute_query_id = 'regress'/" ${conf}               
#  sed -i "s/^#\?shared_preload_libraries = .*$/shared_preload_libraries = 'pgpro_stats'/" ${conf}

  sed -n '/^max_prepared_transactions/{=;p}' ${conf}
  sed -n '/^compute_query_id/{=;p}' ${conf}
  sed -n '/^shared_preload_libraries/{=;p}' ${conf}
  sed -n '/^pgpro_stats.max/{=;p}' ${conf}
  sed -n '/^pgpro_stats.trac/{=;p}' ${conf}  
#  sed -n '/^log_min_messages/{=;p}' ${conf}
#  sed -n '/^log_min_error_statement/{=;p}' ${conf}

  echo 'pg_hba.conf ...'
  # Так и локальные и удаленные подключения с паролем, если он не задан будет ошибка.
  # sed -i "s/^host\s*all\s*all\s*127.0.0.1\/32.*/host  all  all  0.0.0.0\/0   md5/" ${hba}
  # Добавить строку ПОСЛЕ найденной, не заменяя её
  sed -i "s/^host\s*all\s*all\s*127.0.0.1\/32.*/ a\host  all  all  0.0.0.0\/0   md5" ${hba}
  sed -n '/^host\s*all\s*all\s*/{=;p}' ${hba}
                    
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version();"
  # Не останавливаем для проведения installcheck
  # ./bin/pg_ctl stop -D ${data}
)
  
cd ${build} && (
  echo "build : $(pwd)"
  
  # Примеры тестов для запуска после сборки.
  # PROVE_TESTS=t/001_basic.pl PG_TEST_NOCLEAN=1
  
#  echo "installcheck : contrib/postgres_fdw ... "  
#  make -sj$(nproc) -C contrib/postgres_fdw installcheck

  echo "installcheck : contrib/pg_stat_kcache ... "
  make -sj$(nproc) -C contrib/pg_stat_kcache installcheck PG_TEST_NOCLEAN=1

  echo "installcheck : src/test/regress ... "
  make -sj$(nproc) -C src/test/regress installcheck
 
  echo "installcheck : src/test/recovery ... "
  make -sj$(nproc) -C src/test/recovery installcheck
  
  # Получаем выполнение тестов в несколько потоков, выводы об успехе делают микс.
#  echo "installcheck : src/test/* ... "
#  make -sj$(nproc) -C src/test/ installcheck
  
  # Получаем выполнение тестов в один поток
#  echo "installcheck : src/test/* ... "
#  make -s -C src/test/ installcheck

  # Тесты под Valgrind
  PYTHONMALLOC=malloc .ci/run_install_check --valgrind contrib/pg_stat_kcache
#  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress
#  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery
#
#  grep VALGRINDERROR ci_base/postmaster.log

)

cd ${home}
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```sql

-- проверяем, установлено ли расширение в системе
select * from pg_available_extensions where name in ('pg_stat_kcache', 'pg_stat_statements');


create extension pg_stat_statements;
create extension pg_stat_kcache;

```




