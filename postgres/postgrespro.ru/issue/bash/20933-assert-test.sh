#!/bin/bash
{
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
         --enable-debug \
         --enable-cassert \
         --enable-tap-tests \
         --prefix="${install}" --with-pgport="${port}" \
         --quiet
      echo "install ..."
      make -sj$(nproc) install-world-bin
    )
    cd ${home}
  }
  install-pg-v2(){
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-DTRACE_BGFREEZER=1" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
        --enable-debug \
        --enable-cassert \
        --enable-depend \
        --enable-tap-tests \
        --enable-nls \
        --with-perl \
        --with-icu \
        --with-libxml \
        --with-libxslt \
        --with-gssapi \
        --with-openssl \
        --with-zstd \
        --with-lz4 \
        --with-ldap \
        --with-python \
        --enable-crash-info \
        --enable-pgpro-tune  \
        --enable-injection-points \
        --enable-coverage \
        --enable-dtrace \
        --prefix="${install}" --with-pgport="${port}" \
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
    cd ${install} && ./bin/pg_ctl stop -D ${data} -m immediate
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
  }
  psql-c() {
    cd ${install} && ./bin/psql --pset=pager=off -d postgres -X -q -c "$2"
    cd ${home}
  }
  psql-f(){
    cd ${install} && ./bin/psql --pset=pager=off -d postgres -q -f "$1"
    cd ${home}
  }

  for func in kill-pg env-pg git-pg patch-pg install-pg install-pg-v2 start-pg stop-pg set-conf psql-c psql-f;
  do
    export -f "${func}"
  done

  for repeat in $(seq 10);do
  # -----------------------------------------------------------------------------
  # Build
  # -----------------------------------------------------------------------------
  {
    kill-pg
    env-pg ~/issues/20933/ent

    # git-pg origin/ent-master -cr
    git-pg origin/std-master -cr
    # git-pg origin/master -cr

    patch-pg ${notes}/patch/task/20933-v-assert-v5.patch
    install-pg-v2
  }
  # -----------------------------------------------------------------------------
  # Test
  # -----------------------------------------------------------------------------
  {
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    # ---------------------------------------------------------------------------
    i=0
    while true; do
      token_time=$(date +%s.%6N)
      stop-pg
      rm -rf ${data} || true
      init-pg
       set-conf "log_line_prefix:'%m [%p] XID:[(%x)] VTXID:%v '"
       set-conf "log_min_messages:debug5"
       set-conf "log_min_error_statement:debug5"
       set-conf "log_statement:'all'"
       set-conf "log_connections:on"
       set-conf "log_disconnections:on"
       set-conf "log_lock_waits:on"
       set-conf "log_lock_failures:on"
      start-pg
      # break

      # Version of test
      psql-c "select version();"
      psql-f "${notes}/sql-by-tasks/20933-patch-assert-init-v1.sql"
      for j in $(seq 10);do
        psql-f "${notes}/sql-by-tasks/20933-patch-assert-v1.sql" 1>/dev/null 2>&1 &
      done
      wait

      # cp ${data}/postgresql.log ~/postgresql_${token_time}.log

      echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
      sleep 5

      i=$((i + 1))
      since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
      if coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1;
      then
        {
          echo ">"
          echo "> ${repeat}"
          git -C ${repo} --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}"
          coredumpctl --no-pager --since="${since_time}" --until="now"
          echo "step : ${i}, time (begin,since,end) : ${begin_time} - ${since_time} - $(date +'%Y-%m-%d %H:%M:%S')"
          echo "------------------------------------------------------------"
          echo
        } | tee -a ~/20933-coredump.log
        break
      fi
      echo ">"
      echo "step : ${i}, time : ${since_time} - $(date +'%Y-%m-%d %H:%M:%S')"
      echo "------------------------------------------------------------"
      echo
    done
  }
  cd ${home}
  done
}