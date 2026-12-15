#!/bin/bash


# Test, without replication, loop 027_stream_regress.pl
{
  export sandbox=~/test/20270
  # export checkout=origin/ent-master;
  # export checkout=8321a665910ce4a2cbfd839332c905d69cbf20c6;
  # export checkout=7d687b737ff72887d18ffcf189e3a85b8737253c;
  # export checkout=origin/20270-ent-18.4.1-wip;
  # export checkout=origin/20270-ent-18.6;
  export checkout=origin/20270-ent-master;
  export master=5432
  export slave=54321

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
         --enable-pgpro-tune \
         --quiet
      echo "install ..."
      make -sj$(nproc) install-world-bin
      # make -sj$(nproc) install
    )
    cd ${home}
  }
  install-pg-O2() {
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O2 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-D_GNU_SOURCE -DTRACE_BGFREEZER=1 -D_FORTIFY_SOURCE=3" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
         --prefix="${install}" \
         --with-pgport="${port}" \
         --enable-svt5 --enable-injection-points --enable-crash-info --enable-cassert --enable-debug --enable-tap-tests --enable-pgpro-tune \
         --quiet
      echo "install ..."
      make -sj$(nproc) install-world-bin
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

  for func in kill-pg env-pg git-pg patch-pg install-pg install-pg-O2 \
              start-pg stop-pg set-conf psql-c psql-tAq; do
    export -f "${func}"
  done

  ccache --clear --zero-stats
  wait
  ccache -s | tee -a ~/test.output

  # if rebuilding is required
  for item in $(seq 1); do
    echo "# ============================================================ #"
    echo "Test item : ${item}, [$(date +'%Y-%m-%d %H:%M:%S.%3N')]" | tee -a ~/test.output

    # -----------------------------------------------------------------------------
    # Create
    # -----------------------------------------------------------------------------
    token_time=$(date +%s.%6N)
    killall postgres
    {
      echo "Master, Create."
      # -------------------------------------------------------
      kill-pg ${master}
      env-pg ${sandbox}/master
      git-pg ${checkout}
      git --no-pager -C ${repo} log -n 1 --date=iso --pretty=format:"${gitmsg}" | tee -a ~/test.output
      # patch-pg ${notes}/patch/task/20270-v-shared-assert-2.patch
      install-pg ${master}
      # install-pg-O2 ${master}
      init-pg
      set-conf "log_line_prefix:'%m [%p] XID:[(%x)] VTXID:%v '"
      set-conf "log_min_messages:debug5"
      set-conf "log_min_error_statement:debug5"
      set-conf "log_statement:'all'"
      set-conf "log_connections:on"
      set-conf "log_disconnections:on"
      set-conf "log_lock_waits:on"
      set-conf "log_lock_failures:on"
      set-conf "wal_compression:on"
      set-conf "log_replication_commands:on"
      # set-conf "ignore_invalid_pages:on"
      set-conf "autovacuum:off"
      set-conf "enable_background_freezer:on"
      set-conf "bgfreezer_log:1"
      set-conf "bgfreezer_pages_per_rel_to_clean:0"
      start-pg
    }
    {
      echo "Master"
      # -------------------------------------------------------
      env-pg ${sandbox}/master
      echo "[Elapsed Create, sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)." | tee -a ~/test.output
      echo
    }
    # -----------------------------------------------------------------------------
    # Test
    # -----------------------------------------------------------------------------
    {
      echo "Master, installcheck."
      # -------------------------------------------------------
      env-pg ${sandbox}/master

      # if repeating of test is required
      for item2 in $(seq 100); do
        {
          echo "Item : ${item2}, [$(date +'%Y-%m-%d %H:%M:%S.%3N')], installcheck : t/027_stream_regress.pl"

          token_time=$(date +%s.%6N)
          make -s -C ${build}/src/test/recovery installcheck PROVE_TESTS="t/027_stream_regress.pl" PG_TEST_NOCLEAN=1 2>&1
          echo
          # ccache -s
          echo "[Elapsed Test, sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)."
          echo
          since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
          coredumpctl --no-pager --since="${since_time}" --until="now"
          echo
        } | tee -a ~/test.output
        upload=~/test/20270/upload
        prefix_copy="${item2}-$(date +%s)"
        cp ${build}/src/test/recovery/tmp_check/log/027_stream_regress_primary.log ${upload}/test-${prefix_copy}-master-postgresql.log
      done
    }
    {
      echo "Master, Stop."
      # -------------------------------------------------------
      env-pg ${sandbox}/master
      stop-pg

#      upload=~/test/20270/upload
#      prefix_copy="${item}-$(date +%s)"
#      cp ${sandbox}/master/build/install/data/postgresql.conf ${upload}/test-${prefix_copy}-master-postgresql.conf
#      cp ${sandbox}/master/build/install/data/postgresql.log ${upload}/test-${prefix_copy}-master-postgresql.log
#      wait
    }
  done
}