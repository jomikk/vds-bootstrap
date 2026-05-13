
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
 Тестируется PGPRO-18000 на ветках 18000-08-std-xx-add-kcache-subtree-qa. 
 В ветки с окончанием -qa уже влиты нужные задачи.
 
 Михаил Лицарев (13.05.2026 11:00):
 В этой задаче надо проверить что с опцией --enable-pg-stat-kcache собирается расширение и прохходят тесты этого расширения, 
 то есть в директории contrib/pg_stat_kcache make check и make installcheck дает прохождение тестов (по факту одного теста) ОК

 Михаил Лицарев (13.05.2026 11:00):
 Мы это расширение просто затащили и никак не модифицировали, так что тестировать непосредственно его функционал не вижу смысла.

 Михаил Лицарев (13.05.2026 11:01):
 Этот контриб предназначен для сбора статистик работы с диском и ЦПУ, ну в целом можно хапустить на чем-то 
 и понять что то что он показывает - более менее разумно, но к 18000 такое тестирование вроде как никак не должно относится

 Михаил Лицарев (13.05.2026 11:02):
 Этому расширению довольно много лет, оно меняется сейчас только при оновлении ванильного 
 постгреса (добавили ли удили какй-то параметр из какой-то функци.) Так-то его само не вижу смысла тетировать

 Михаил Лицарев (13.05.2026 11:03):
 Собственно в этой задаче правились makrfile-s добавилось субтри расширения и прочие вещи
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
  # export branch=origin/18000-08-std-17-add-kcache-subtree-qa;
  # export branch=origin/18000-08-std-16-add-kcache-subtree-qa;
  # export branch=origin/18000-08-std-15-add-kcache-subtree-qa;
  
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
      
  echo 'postgresql.conf ...'
  sed -i "s/^#\?max_prepared_transactions = .*$/max_prepared_transactions = 5/" ${conf} 
  sed -i "s/^#\?compute_query_id = .*$/compute_query_id = 'regress'/" ${conf}               
  sed -i "s/^#\?shared_preload_libraries = .*$/shared_preload_libraries = 'pg_stat_statements,pg_stat_kcache'/" ${conf}

  sed -n '/^max_prepared_transactions/{=;p}' ${conf}
  sed -n '/^compute_query_id/{=;p}' ${conf}
  sed -n '/^shared_preload_libraries/{=;p}' ${conf}
                    
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version();"
  # Не останавливаем для проведения installcheck
  # ./bin/pg_ctl stop -D ${data}
)
  
cd ${build} && (
  echo "build : $(pwd)"

  echo "installcheck : contrib/pg_stat_kcache ... "
  make -sj$(nproc) -C contrib/pg_stat_kcache installcheck

  echo "installcheck : src/test/regress ... "
  make -sj$(nproc) -C src/test/regress installcheck
 
  echo "installcheck : src/test/recovery ... "
  make -sj$(nproc) -C src/test/recovery installcheck
  
  # Тесты под Valgrind
  PYTHONMALLOC=malloc .ci/run_install_check --valgrind contrib/pg_stat_kcache

  grep VALGRINDERROR ci_base/postmaster.log
)

cd ${home}
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```sql
-- проверка, доступности расширений в системе
select * from pg_available_extensions 
        where name in ('pg_stat_kcache', 'pg_stat_statements');

create extension pg_stat_kcache;
-- Err, [42704] ERROR: required extension "pg_stat_statements" is not installed
--  Hint: Use CREATE EXTENSION ... CASCADE to install required extensions too.

create extension pg_stat_statements;
create extension pg_stat_kcache;
-- Ok
```




