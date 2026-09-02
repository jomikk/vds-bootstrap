#!/bin/bash

# Main test
{
  export sandbox=~/test/20270
  export checkout=origin/20270-ent-master;
  # export checkout=origin/20270-ent-18.4.1-wip;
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
         --quiet
         # --enable-pgpro-tune \
         # --enable-injection-points \
      echo "install ..."
      make -sj$(nproc) install-world-bin
      # make -sj$(nproc) -C src/test/modules/injection_points install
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
  sql_create() {
    echo "
      drop table if exists test cascade;
      create table test (id serial, value int not null)
        with (fillfactor = 70, autovacuum_enabled = false, vacuum_index_cleanup = off);
      create index test_val on test(value);
      create or replace function ls(rel text) returns table(line text) as
      \$\$
      begin
          create temp table if not exists ls_output (line text);
          execute format(
                  'copy ls_output from program ''pwd; ls -l ''%L''* '' with (format text, delimiter E''\b'', encoding ''utf-8'')',
                  (select current_setting('data_directory') || '/' || pg_relation_filepath(rel))
                  );

          return query select ls_output.line from ls_output;
          drop table ls_output;
      end
      \$\$
      language plpgsql;
    "
  }
  sql_insert() {
    echo "
      insert into test (value)
      select (10000 * random())::int
        from generate_series(1, 500) as g;"
  }
  sql_update() {
    echo "
      update test
         set value = (10000 * random())::int
       where value < (5000 * random())::int;"
  }
  sql_test() {
    echo "
      insert into test (value) select 1 from generate_series(1, 5000) as g;
      update test set value = 2 where id < 5000;"
  }
  for func in kill-pg env-pg git-pg patch-pg install-pg \
              start-pg stop-pg set-conf psql-c psql-tAq\
              sql_create sql_insert sql_update; do
    export -f "${func}"
  done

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
    # patch-pg ${notes}/patch/task/20270-v-injec-1.patch
    patch-pg ${notes}/patch/task/20270-v-log-2.patch
    # patch-pg ${notes}/patch/task/20270-v-fiv-2.patch
    install-pg ${master}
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
    psql-c ${master} "
      create role replicator with login replication;
      show data_directory;
      select version();
      show pgpro_build;"
  }
  {
    echo "Slave #1, Create"
    # -------------------------------------------------------
    kill-pg ${slave}
    env-pg ${sandbox}/slave1
    git-pg ${checkout}
    # patch-pg ${notes}/patch/task/20270-v-fiv-2.patch
    install-pg ${slave}
    init-pg
    rm -rf ${data}/*
    ${install}/bin/pg_basebackup \
      --host=localhost \
      --port=${master} \
      --username=replicator \
      --pgdata="${data}" \
      --format=plain \
      --wal-method=stream \
      --write-recovery-conf \
      --create-slot \
      --slot=slave1 \
      --progress \
      --verbose
    start-pg
    psql-c ${slave} "
      show pgpro_build;
      show data_directory;
      select pg_is_in_recovery();"
  }
  {
    echo "Master, Check Replication"
    # -------------------------------------------------------
    env-pg ${sandbox}/master
    psql-c ${master} "select application_name, sync_state, state FROM pg_stat_replication;"
    echo "[Elapsed Create, sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)."
    echo
    echo "Need to run <inotifywait>, if necessary you have 15 seconds."
    sleep 20
  }
  # -----------------------------------------------------------------------------
  # Test
  # -----------------------------------------------------------------------------
  {
    echo "Slave #1, Setup."
    # -------------------------------------------------------
    env-pg ${sandbox}/slave1
    psql-c ${master} "$(sql_create)"
  }
  {
    echo "Slave #1, PgBench."
    # -------------------------------------------------------
    env-pg ${sandbox}/slave1

    ${install}/bin/pgbench \
      -p ${master} \
      -d postgres \
      -n \
      -c 12 \
      -j 4 \
      -T 84600 \
      --max-tries=5 \
      -f <(echo "$(sql_insert)") \
      -f <(echo "$(sql_update)") &
    echo "$!" > /tmp/pgbench.pid
    #  (
    #    sleep 700
    #    ${install}/bin/pgbench \
    #      -p ${master} \
    #      -d postgres \
    #      -n \
    #      -c 12 \
    #      -j 4 \
    #      -T 600 \
    #      --max-tries=5 \
    #      -f <(echo "$(sql_insert)") \
    #      -f <(echo "$(sql_update)") &
    #    echo "$!" > /tmp/pgbench2.pid
    #  ) &
  }
  {
    echo "Slave #1, Count and Truncate."
    # -------------------------------------------------------
    env-pg ${sandbox}/slave1
    rm -f ~/test.stop
    token_time=$(date +%s.%6N)
    while true; do
      if [ -f ~/test.stop ] || grep -q "PANIC:" ${log} 1>/dev/null 2>&1; then
        [ -f /tmp/pgbench.pid ] && kill -9 "$(cat /tmp/pgbench.pid)" 1>/dev/null 2>&1
        [ -f /tmp/pgbench2.pid ] && kill -9 "$(cat /tmp/pgbench2.pid)" 1>/dev/null 2>&1
        rm -f ~/test.stop /tmp/pgbench.pid /tmp/pgbench2.pid
        echo
        if grep -q "PANIC:" "${log}" 2>/dev/null; then
          echo "[Result]: PANIC : $(grep -n "PANIC:" "${log}" | head -1)"
        else
          echo "[Result]: Ok"
        fi
        echo "[Elapsed Test, sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)."
        echo
        break
      fi
      count=$(psql-tAq ${master} "select count(*) from test;" | tr -d ' ')
      echo "$(date +'%Y-%m-%d %H:%M:%S.%3N'), count test : ${count}"
      [ ${count} -gt 300000 ] && (
        # psql-c ${master} "set lock_timeout = '60s';truncate test;" && echo "truncate table test;" || echo "$(date -Is) truncate failed"
        # v1
        psql-c ${master} "select pg_backend_pid(); select oid, relfilenode from pg_class where relname = 'test'; truncate test;" \
          && echo "$(date +'%Y-%m-%d %H:%M:%S.%3N'), truncate test;" || echo "$(date +'%Y-%m-%d %H:%M:%S.%3N') ERROR - truncate test"
        # psql-c ${master} "select pg_backend_pid(); select f.line from ls('test') as f; truncate test;" && echo "$(date), truncate test;" || echo "$(date -Is) truncate failed"
        # v2
        # psql-c ${master} "select pg_backend_pid(); copy (select pg_backend_pid()) to program 'cat > /tmp/trunc.pid' with (format text); select pg_sleep(5); select f.line from ls('test') as f;truncate test;" && echo "$(date), truncate test;" || echo "$(date -Is) truncate failed" &
        # bash_pid=$!;
        # while [ ! -f /tmp/trunc.pid ]; do
        #   sleep 0.5
        # done
        # sudo strace -tt -T -f -e trace=open,openat,unlink,unlinkat,ftruncate,close -p "$(cat /tmp/trunc.pid | tr -d ' ')" 2>&1 | tee ~/truncate.log &
        # strace_pid=$!
        # wait ${bash_pid};
        # [ -f /tmp/trunc.pid ] && kill -9 "${strace_pid}" 1>/dev/null 2>&1
        # rm -f /tmp/trunc.pid
      )
      sleep 5
    done
  }
  {
    echo "Slave #1, Stop."
    # -------------------------------------------------------
    env-pg ${sandbox}/slave1
    stop-pg

    echo "Master, Stop."
    # -------------------------------------------------------
    env-pg ${sandbox}/master
    stop-pg
  }
}