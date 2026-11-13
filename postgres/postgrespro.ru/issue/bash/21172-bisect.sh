#!/bin/bash
{
  export sandbox=~/issues/21172
  export checkout=$(git rev-parse HEAD);
  export master=5432

  # -----------------------------------------------------------------------------
  # Function
  # -----------------------------------------------------------------------------
  kill-pg() {
    local port="${1:-5432}"
    local pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    echo "kill-pg ..."
    [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
  }
  env-pg() {
    export repo="${1:-~}";
    export build=${repo}/build;
    export install=${build}/install;
    export data=${install}/data;

    export log=${data}/postgresql.log;
    export conf=${data}/postgresql.conf;

    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    export home=$(pwd);
    mkdir -p ${repo};
  }
  git-pg() {
    # $1 - Switch branches or commits.
    # $2 - Options of the additional action
    # -------------------------------------------------------
    cd ${repo} && (
      hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
      hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
      echo "repo : $(pwd)"
      (ls -A . 1>/dev/null 2>&1) && (
        test -z "$(ls -A . )" && (
          git clone ${hub1} . || git clone ${hub2} .
        )
      )
      local opts=${2:-'-crf'}
      [[ "${opts}" =~ [cC] ]] && git clean -dfxq
      [[ "${opts}" =~ [rR] ]] && git reset --hard
      [[ "${opts}" =~ [fF] ]] && git fetch --all
      local checkout=${1:-"origin/master"}
      git rev-parse --verify "${checkout}" >/dev/null 2>&1 && (
        git checkout -f "${checkout}"
        git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        mkdir -p ${build}
      ) || echo "${checkout} is not verify"
    )
    cd ${home}
  }
  patch-pg() {
    local patch="${1:-/tmp/empty.patch}"
    test -d "${repo}" && (
      : >/tmp/empty.patch
      test -f "${patch}" && (
        git -C ${repo} apply --check --allow-empty "${patch}" && (
          git -C ${repo} apply --allow-empty "${patch}" && echo "git apply ${patch}"
        ) || exit 0
      )
    )
  }
  install-pg() {
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-D_GNU_SOURCE -DTRACE_BGFREEZER=1" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
         --prefix="${install}" \
         --with-pgport="${port}" \
         --enable-debug \
         --enable-cassert \
         --enable-tap-tests \
         --quiet
         # --enable-pgpro-tune --enable-svt5 \
         # --enable-injection-points \
      echo "install ..."
      make -sj$(nproc) install-world-bin
      # make -sj$(nproc) install
    )
    cd ${home}
  }
  init-pg() {
    cd ${install} && ./bin/initdb -D ${data} -k 2> initdb.log
    cd ${home}
  }
  start-pg() {
    cd ${install} && ./bin/pg_ctl start -D ${data} -l ${log}
    cd ${home}
  }
  stop-pg() {
    cd ${install} && ./bin/pg_ctl stop -D ${data}
    cd ${home}
  }
  set-conf() {
    input="${1:-"error:off"}"
    IFS=':' read -r guc value <<< ${input}
    echo "Try set guc : ${guc} with value : ${value}"
    if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]]
    then
      echo "${guc} = ${value}" >> ${conf}
    else
      sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}
    fi
    echo "Check guc (by ${conf})"
    sed -n "/^#\?${guc}/{=;p}" ${conf}
  }
  psql-c() {
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -X -q -c "$2"
    cd ${home}
  }
  psql-tAq() {
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -t -A -q -c "$2"
    cd ${home}
  }

  for func in kill-pg env-pg git-pg patch-pg install-pg \
              start-pg stop-pg set-conf psql-c psql-tAq; do
    export -f "${func}"
  done

  # -----------------------------------------------------------------------------
  # Create
  # -----------------------------------------------------------------------------
  killall postgres
  {
    echo "Master, Create."
    # -------------------------------------------------------
    kill-pg ${master}
    env-pg ${sandbox}/master
    git-pg ${checkout} -cr
    # patch-pg ${notes}/patch/task/21172-v-assert-v1.patch
    install-pg ${master}
    token_time=$(date +%s.%6N)
    init-pg
    set-conf "log_line_prefix:'%m [%p] XID:[(%x)] VTXID:%v '"
    set-conf "wal_level:logical"
    start-pg

    psql-c ${master} "
      show wal_level ;
      create table test_replica_identity6 (id int);
      insert into test_replica_identity6 values (1), (null);
      alter table test_replica_identity6 add constraint id_nn not null id not valid;
      create unique index test_replica_identity6_idx on test_replica_identity6 (id);
      delete from test_replica_identity6 where id is null;"

    sleep 5
    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    if coredumpctl --no-pager --since="${since_time}" --until="now" ; then
      echo "exit 1"
      exit 1
    else
      echo "exit 0"
      exit 0
    fi
  }
}