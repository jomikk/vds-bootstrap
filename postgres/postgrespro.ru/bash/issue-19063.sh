#!/bin/bash

uname -a

{
  # Issue : 19063
  export repo=~/ent;
  export branch=origin/19063-ent-master;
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
)

cd ${home}

