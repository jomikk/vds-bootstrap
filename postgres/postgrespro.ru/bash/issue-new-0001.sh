#!/bin/bash

uname -a
sha256sum "$0"

{
  # Issue : 19063
  export repo=~/ent-old;
  export branch=39b3284ae2246cc36d7d847f8b74fb646130a00e; # origin/ent-master; # origin/19063-ent-master;
  export patch=~/upload/test_setup.patch

  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;

  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;

  home=$(pwd);
  mkdir -p ${repo};
}

git-pg() {
  # $1 - Create a branch by cloning over SSH with the location set to .
  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"

  hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
  (ls -A . 1>/dev/null 2>&1) && (
    test -z "$(ls -A . )" && (
      git clone ${hub1} . || git clone ${hub2} .
    )
  )
  # git fetch --all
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
  git-pg ${branch}
  mkdir -p ${build}
)

cd ${build} && (
  echo "build : $(pwd)"
  echo "gcc : $(gcc --version)"
  echo "configure ..."
  echo "realpath --relative-to=\$(pwd) \${repo} : $(realpath --relative-to=$(pwd) ${repo})"
  # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
#  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes -DTRACE_BGFREEZER" \
#  CPPFLAGS="-DUSE_VALGRIND" \
#  $(realpath --relative-to=$(pwd) ${repo})/configure \
#    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
#    --prefix=${install} \
#    --quiet
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
  $(realpath --relative-to=$(pwd) ${repo})/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
    --prefix=${install} \
    --quiet

  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) install -C contrib/postgres_fdw
  make -sj$(nproc) install -C src/test/modules/injection_points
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

#cd ${build} && (
#  echo "build : $(pwd)"
#  make -C src/test/regress installcheck
#)

#cd ${build}/src/test/regress && (
#  echo "Check err again"
#  ./pg_regress \
#    --inputdir=${repo}/src/test/regress \
#    --dlpath=${build}/src/test/regress \
#    --bindir=${install}/bin \
#    --max-concurrent-tests=20 \
#    test_setup;
#)

cd ${build}/src/test/regress && (
  item=0
  while true; do
    item=$((item + 1))
    ./pg_regress \
      --inputdir=${repo}/src/test/regress \
      --dlpath=${build}/src/test/regress \
      --bindir=${install}/bin \
      --max-concurrent-tests=20 \
        test_setup create_view create_index | tee /dev/tty | grep -q "not ok 3" && (
          cp ${build}/src/test/regress/regression.diffs ~/upload/diff_without_valg_2/${item}.diffs
        )
  done
)

#cd ${build}/src/test/regress && (
#  echo "Check err again"
#  ./pg_regress \
#    --inputdir=${repo}/src/test/regress \
#    --dlpath=${build}/src/test/regress \
#    --bindir=${install}/bin \
#    --max-concurrent-tests=20 \
#    test_setup create_view create_index | tee /dev/tty | grep -q "not ok 3" && exit 0;
#)

cd ${home}



