#!/bin/bash

# Воспроизведение
# ---------------------------------------------------------
{
  export hub='e';
  export repo=~/task/18625/ent;

  export branch=origin/ent-master;

  export contrib=pgpro_stats;
  export contrib_upstream=origin/PGPRO-18625;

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
    git clone git@git.postgrespro.ru:pgpro-dev/pgpro_stats.git ${contrib}
    git -C ${contrib} checkout -f ${contrib_upstream}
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
