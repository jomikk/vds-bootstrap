#!/bin/bash

{
  # ps aux | grep -E '[p]ostgres([[:space:]]|:)'
  {
    source ~/upload/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    branches=(
      'origin/14728-ent-master'
      # 'origin/14728-ent-19.1'
    );
    for branch in "${branches[@]}"; do
      {
        echo "Ent / branch : ${branch} ... "
        kill-pg
        env-pg ~/issues/14728/ent
        git-pg ${branch}
        install-pg
        init-pg
        set-conf-v2 "max_connections:1000"
        set-conf-v2 "max_prepared_transactions:64"
        set-conf-v2 "enable_tx_groups:true"
        set-conf-v2 "max_standby_streaming_delay:-1"
        # cat ${repo}/src/test/modules/test_atomic_group/test_atomic_group.conf >> ${conf}
        start-pg
      }
      {
        begin_time=$(date +'%Y-%m-%d %H:%M:%S')
        token_time=$(date +%s.%6N)

        tokens=(
          'Aborted'
          'Segmentation'
          'VALGRINDERROR'
        );

        cd ${install}/bin && (
          echo "- 1.1 -"
          echo "pwd: $(pwd)"
          echo "PG_INSTALL_DIR: ${PG_INSTALL_DIR}"
          # ${home}/14728-atomic-group-stress.sh
          # ${home}/14728-atomic-group-crash-test.sh
          # ${home}/14728-repro-unprepared-crash.sh
          ${home}/14728-atomic-group-standby-stress.sh
        )

        log-token-pg

#        cd ${install} && (
#          # Запуск ПГ под Valgrind
#          export SRC=${repo}
#          export BIN=${install}/bin
#
#          ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
#          ./bin/psql --pset=pager=off \
#                      -d "postgres" \
#                      -c "select pg_backend_pid(), version();"
#        )
#
#        cd ${build} && (
#          echo "- 3.1 -"
#          make -sj$(nproc) -C src/test/modules/test_atomic_group check
#          echo "- 3.2 -"
#          make -sj$(nproc) -C src/test/modules/test_atomic_group installcheck
#          # echo "- 3.2 -"
#          # make -sj$(nproc) -C src/test/regress installcheck
#          # echo "- 3 -"
#          # make -sj$(nproc) -C src/test installcheck
#        )
#
#        log-token-pg

        echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
        sleep 5

        since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
        echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
        coredumpctl --no-pager --since="${since_time}" --until="now" # 1>/dev/null 2>&1;
      }
    done
  }

  # coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}