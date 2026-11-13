
## Воспроизведение

```text
1) ent-17.3.2-release ./configure --prefix=/tmp/ent-17 && make world-bin -s && make install-world-bin
2) pg_portal_modify (наверное можно взять последний тэг)
USE_PGXS=1 PG_CONFIG=/tmp/ent-17/bin/pg_config make
3) mv /tmp/ent-17 /tmp/ent-17.bak
4) ent-17 ./configure --prefix=/tmp/ent-17 && make world-bin -s && make install-world-bin
5) cd pg_portal_modify  && USE_PGXS=1 PG_CONFIG=/tmp/ent-17/bin/pg_config make install
запускаем кластер
cd pg_portal_modify && USE_PGXS=1 PG_CONFIG=/tmp/ent-17/bin/pg_config make installcheck
```

Среди тегов нет `ent-17.3.2-release` поиск делаем так `git tag --list | grep ent-17\.*release`

```bash

set-git() {
  # $1 - link repo
  # $2 - branch repo
  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
  
  mkdir -p /tmp/$2
  cd /tmp/$2
  (ls -A . 1>/dev/null 2>&1) && (test -z "$(ls -A . )" && ( git clone $1 . )) 
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f $2
  git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
}


set-git 'git@git.postgrespro.ru:pgpro-dev/postgrespro.git' origin/15002-ent-17
set-git 'git@git.postgrespro.ru:pgpro-dev/postgrespro.git' origin/ent-17.9
set-git 'git@git.postgrespro.ru:pgpro-dev/pg_portal_modify.git' origin/v0.3.6 # origin/master # 

# Основное условие выбора второй ветки
#  + означает коммит из origin/15002-ent-17 еще не был перенесен в ветку origin/ent-17.9.
# git cherry -v origin/ent-17.9 origin/15002-ent-17 | grep PGPRO-15002

```

```bash
kill-pg() {
  pid=$(ss -xlp | grep .s.PGSQL.$1 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
}

install-pg() {
  cd /tmp/$2
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" ./configure --prefix=/tmp/$1 --quiet 
  make -sj$(nproc) install-world-bin 
}

install-ext() {
  cd /tmp/$2
  USE_PGXS=1 PG_CONFIG=/tmp/$1/bin/pg_config make -sj$(nproc) install
}

check-ext() {
  cd /tmp/$2
  USE_PGXS=1 PG_CONFIG=/tmp/$1/bin/pg_config make installcheck
}

# 1 - Segm, 2 - Ok
test=1

kill-pg 5432
rm -rf /tmp/ent-17 /tmp/ent-17.bak /tmp/data

case ${test} in
  1) install-pg ent-17 origin/ent-17.9 ;;
  2) install-pg ent-17 origin/15002-ent-17 ;;
  *) (echo 'Error test' && exit 1) ;;
esac
install-ext ent-17 origin/v0.3.6

mv /tmp/ent-17 /tmp/ent-17.bak

case ${test} in
  1) install-pg ent-17 origin/15002-ent-17 ;;
  2) install-pg ent-17 origin/ent-17.9 ;;
  *) (echo 'Error test' && exit 1) ;;
esac
# Сборки уже не будет будет только установка
install-ext ent-17 origin/v0.3.6

cd /tmp/ent-17
./bin/initdb -D /tmp/data -k 2> initdb.log
./bin/pg_ctl start -D /tmp/data -l /tmp/data/postgresql.log
./bin/psql --pset=pager=off \
           -d postgres \
           -c "select pg_backend_pid(), version();
                  select * from pg_available_extensions
                          where name in ('pg_portal_modify', 'postgres_fdw');
                  select * from pg_extension;
                  create extension pg_portal_modify;"

check-ext ent-17 origin/v0.3.6

coredumpctl list | grep $(date +%Y-%m-%d)
```

#### Общий скрипт


```bash
# Functions
# ----------------------------------------------------------------------------------------------------------------------
set-git() {
  # $1 - Clone with SSH
  # $2 - Branch and Tmp Directory
  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
  
  mkdir -p /tmp/$2
  cd /tmp/$2
  (ls -A . 1>/dev/null 2>&1) && (test -z "$(ls -A . )" && ( git clone $1 . )) 
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f $2
  git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
}

kill-pg() {
  pid=$(ss -xlp | grep .s.PGSQL.$1 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
}

install-pg() {
  cd /tmp/$2
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" ./configure --prefix=/tmp/$1 --quiet 
  make -sj$(nproc) install-world-bin 
}

install-ext() {
  cd /tmp/$2
  USE_PGXS=1 PG_CONFIG=/tmp/$1/bin/pg_config make -sj$(nproc) install
}

check-ext() {
  cd /tmp/$2
  USE_PGXS=1 PG_CONFIG=/tmp/$1/bin/pg_config make installcheck
}

# Environment
# ----------------------------------------------------------------------------------------------------------------------
{
  # 1 - Segm, 2 - Ok
  test=2;

  # old=origin/ent-17.9;
  old=origin/ent-14.19;
  # old=origin/ent-17.10;
  # new=origin/15002-ent-17;
  # new=origin/18828-ent-17;
  new=origin/18828-ent-14;
  ext=origin/v0.3.6;
  inst=ent-17;
  dat=data;
}

# Actions
# ----------------------------------------------------------------------------------------------------------------------
set-git 'git@git.postgrespro.ru:pgpro-dev/postgrespro.git' ${new}
set-git 'git@git.postgrespro.ru:pgpro-dev/postgrespro.git' ${old}
set-git 'git@git.postgrespro.ru:pgpro-dev/pg_portal_modify.git' ${ext} # origin/master # 

# Основное условие выбора второй ветки
#  + означает коммит из origin/15002-ent-17 еще не был перенесен в ветку origin/ent-17.9.
# git cherry -v origin/ent-17.9 origin/15002-ent-17 | grep PGPRO-15002

kill-pg 5432
rm -rf /tmp/${inst} /tmp/${inst}.bak /tmp/${dat}

case ${test} in
  1) install-pg ${inst} ${old} ;;
  2) install-pg ${inst} ${new} ;;
  *) (echo 'Error test' && exit 1) ;;
esac
install-ext ${inst} ${ext}

mv /tmp/${inst} /tmp/${inst}.bak

case ${test} in
  1) install-pg ${inst} ${new} ;;
  2) install-pg ${inst} ${old} ;;
  *) (echo 'Error test' && exit 1) ;;
esac
# Сборки уже не будет будет только установка ранее собранной версии.
install-ext ${inst} ${ext}

cd /tmp/${inst}
./bin/initdb -D /tmp/${dat} -k 2> initdb.log
./bin/pg_ctl start -D /tmp/${dat} -l /tmp/${dat}/postgresql.log
./bin/psql --pset=pager=off \
           -d postgres \
           -c "select pg_backend_pid(), version();
               select * from pg_available_extensions
                       where name in ('pg_portal_modify', 'postgres_fdw');
               select * from pg_extension;
               create extension pg_portal_modify;"

check-ext ${inst} ${ext}

coredumpctl --no-pager --since="2 minutes ago"
```


```bash
# Clone with SSH -> Clone with HTTPS
echo 'git@git.postgrespro.ru:pgpro-dev/pg_portal_modify.git' | sed 's/:/\//; s/^git@/https\:\/\//; s/\.git$//'
```


```bash
{
  # Issue : 18828
  export repo=~/issue/18828/ent;
  # export branch=origin/18828-ent-master;
  export branch=origin/18828-ent-14;
  export patch=${notes}/patch/task/empty.patch
  
  export contrib=pg_portal_modify;
  export contrib_branch=origin/master;
  export contrib_hub='git@git.postgrespro.ru:pgpro-dev/pg_portal_modify.git'
  
  export build=${repo};
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  export port=5432;
  
  home=$(pwd);
  mkdir -p ${repo};
}

cd ${repo} && (
  echo "repo : $(pwd)"
  # Killing 
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (
    echo "Socket : $(ss -xlp | grep ${pid})"
    kill -9 ${pid} && echo "Kill -9 ${pid}"
  )
  # Clone
  hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
  (ls -A . 1>/dev/null 2>&1) && (
    test -z "$(ls -A . )" && ( 
      git clone ${hub1} . || git clone ${hub2} . 
    )
  )
  # Git
  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${branch}
  git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
  test -f ${patch} && (
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} && echo "git apply ${patch}"
    ) || exit 0
  )
  (
    cd contrib
    rm -rf ${contrib}
    git clone ${contrib_hub} ${contrib}
    git -C ${contrib} checkout -f ${contrib_branch}
    git -C ${contrib} --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
  )
  # cd ..
  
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
#  CFLAGS="-std=gnu17 -O2 -DNDEBUG -fPIE -pie -Wall -Wno-discarded-qualifiers -Wno-attributes" \
#  $(realpath --relative-to=$(pwd) ${repo})/configure \
#    --disable-debug \
#    --prefix=${install} --with-pgport=${port} \
#    --quiet

  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) -C src/test/modules/injection_points install
  make -sj$(nproc) -C contrib/postgres_fdw install
  make -sj$(nproc) -C contrib/${contrib} install
)

cd ${install} && (
  echo "install : $(pwd)"
  ./bin/initdb -D ${data} -k 2> initdb.log
  
  echo 'postgresql.conf ...'
  sed -i "s/^#\?shared_preload_libraries = .*$/shared_preload_libraries = 'pg_portal_modify'/" ${conf}
  sed -n '/^shared_preload_libraries/{=;p}' ${conf}
  
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d postgres \
              -c "select pg_backend_pid(), version();
                  select * from pg_available_extensions
                          where name in ('pg_portal_modify', 'postgres_fdw');
                  select * from pg_extension;"
)

cd ${build} && (
  echo "build : $(pwd)"

  echo "installcheck : contrib/postgres_fdw ... "
  make -sj$(nproc) -C contrib/postgres_fdw installcheck EXTRA_REGRESS_OPTS="--load-extension=${contrib}"

  echo "installcheck : contrib/${contrib} ... "
  make -sj$(nproc) -C contrib/${contrib} installcheck EXTRA_REGRESS_OPTS="--load-extension=${contrib}"

  # EXTRA_REGRESS_OPTS='--load-extension=pgpro_stats' Эквивалентно запуску: create extension pgpro_stats;
  echo "installcheck : src/test ... "
  make -sj$(nproc) -C src/test/ installcheck EXTRA_REGRESS_OPTS="--load-extension=${contrib}"

  # echo "installcheck : src/test/recovery ... "
  # make -sj$(nproc) -C src/test/recovery installcheck EXTRA_REGRESS_OPTS='--load-extension=pgpro_stats'
)

cd ${install} && (
  # Запуск ПГ под Valgrind
  export SRC=${repo}
  export BIN=${install}/bin
     
  ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
  

  ./bin/psql --pset=pager=off \
              -d postgres \
              -c "select pg_backend_pid();"
)

cd ${build} && (
  # Тесты под Valgrind                       
  echo "build : $(pwd)"

  echo "installcheck : contrib/postgres_fdw ... "
  make -sj$(nproc) -C contrib/postgres_fdw installcheck EXTRA_REGRESS_OPTS="--load-extension=${contrib}"

  echo "installcheck : contrib/${contrib} ... "
  make -sj$(nproc) -C contrib/${contrib} installcheck EXTRA_REGRESS_OPTS="--load-extension=${contrib}"

  # EXTRA_REGRESS_OPTS='--load-extension=pgpro_stats' Эквивалентно запуску: create extension pgpro_stats;
  echo "installcheck : src/test ... "
  make -sj$(nproc) -C src/test/ installcheck EXTRA_REGRESS_OPTS="--load-extension=${contrib}"

  grep VALGRINDERROR ${data}/postgresql.log
)
cd ${home}
```












