#!/bin/bash

# oid:939dcc03-fca4-4eca-bb2a-31c27e61b2b0
# ---------------------------------------------------------
{
  export hub='e';
  export repo=~/ent-master;

  export branch=origin/ent-master;

  export contrib=pgpro_stats;
  # export contrib_hub='git@git.postgrespro.ru:pgpro-dev/pgpro_stats.git'
  export contrib_hub='https://git.postgrespro.ru/pgpro-dev/pgpro_stats.git'
  # not ok 71    + create_index                           140974 ms
  export contrib_branch=origin/PGPRO-18625;
  # ok 71    + create_index                           140974 ms
  # export contrib_branch=54ebe68e243cc9418ee2fcff971d5f3c275119ab;

  mkdir -p ${repo};
}

{
  # Редко изменяемые значения.
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;

  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;

  export port=5432;

  case ${hub} in
    v) export hub1='git@github.com:postgres/postgres.git'
       export hub2='https://github.com/postgres/postgres.git'
       ;;
    e) export hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
       export hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
       ;;
  esac;
  home=$(pwd);
}

cd ${repo} && (
  echo "repo : $(pwd)"

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (
    kill -9 ${pid} && echo "kill pid [${pid}] by socket .s.PGSQL.${port}"
  )

  (ls -A . 1>/dev/null 2>&1) && (
    test -z "$(ls -A . )" && (
      git clone ${hub1} . || git clone ${hub2} .
    )
  )

  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"

  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${branch}
  git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"

  cd contrib && (
    rm -rf ${contrib}
    git clone ${contrib_hub} ${contrib}
    git -C ${contrib} checkout -f ${contrib_branch}
    git -C ${contrib} --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
  )
  cd ..

  mkdir -p ${build}
)

cd ${build} && (
  echo "build : $(pwd)"
  echo "configure ..."
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND" ${repo}/configure \
    --enable-debug --enable-tap-tests --enable-cassert \
    --prefix=${install} --with-pgport=${port} \
    --quiet

  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) -C contrib/${contrib} install

  mkdir -p ${install}
)

cd ${install} && (
  echo "install : $(pwd)"

  ./bin/initdb -D ${data} -k

  echo 'postgresql.conf ...'
  sed -i "s/^#\?shared_preload_libraries = .*$/shared_preload_libraries = 'pgpro_stats'/" ${conf}
  sed -n '/^shared_preload_libraries/{=;p}' ${conf}

  sed -i "s/^#\?max_prepared_transactions = .*$/max_prepared_transactions = 5/" ${conf}
  sed -i "s/^#\?compute_query_id = .*$/compute_query_id = 'regress'/" ${conf}
  sed -n '/^max_prepared_transactions/{=;p}' ${conf}
  sed -n '/^compute_query_id/{=;p}' ${conf}
  {
    echo "pgpro_stats.max = 100000"
  } >> ${conf}

  ./bin/pg_ctl start -D ${data} -l ${log}
)

cd ${build} && (
  echo "build : $(pwd)"
  echo "installcheck : src/test/regress ... "
  make -sj$(nproc) -C src/test/regress installcheck
)

cd ${install} && (
  # Запуск ПГ под Valgrind
  export SRC=${repo}
  export BIN=${install}/bin

  ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind

  # parallel group (5 tests, in groups of 1):  create_index create_index_spgist create_view index_including index_including_gist
  # not ok 71    + create_index                           133477 ms
  # странное поведение из за этого фрагмента ... странно как это влияет на тест
#  ./bin/psql --pset=pager=off \
#              -d "postgres" \
#              -c "select pg_backend_pid(), version();
#                  select * from pg_available_extensions
#                          where name in ('pg_stat_kcache', 'pg_stat_statements', 'pgpro_stats');"
#  ./bin/psql --pset=pager=off \
#              -d "postgres" \
#              -c "select pg_backend_pid(), version();"
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid();"
#  ./bin/psql --pset=pager=off \
#              -d "postgres" \
#              -c "select version();"
# с таким запросом ошибки not ok 71 - нет
#  ./bin/psql --pset=pager=off \
#              -d "postgres" \
#              -c "select 1;"
)

cd ${build} && (
  # Тесты под Valgrind
  echo "installcheck : src/test/regress ... "
  make -sj$(nproc) -C src/test/regress installcheck

  grep VALGRINDERROR ${data}/postgresql.log
)

cd ${install} && (
  echo "install : $(pwd)"
  ./bin/pg_ctl stop -D ${data}
)

cd ${home}


