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
      'origin/19782-ent-19.0-2'
      # '05f745b9d6e60e43b31d0338892661a6293756aa' # tap install-check in src/test/xid-64 +++ all ok
    );
    for branch in "${branches[@]}"; do
      {
        echo "Ent / branch : ${branch} ... "

        # export ASAN_LOG_PREFIX=~/upload/pg_btree_asan.log && rm -f ${ASAN_LOG_PREFIX}
        # export ASAN_OPTIONS="detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0:log_path=${ASAN_LOG_PREFIX}"

        kill-pg
        env-pg ~/issues/14728/ent
        git-pg ${branch}
        # install-asan-pg
        # install-pg
        install-clang-pg
        cd ${build} && {
          make -sj$(nproc) -C contrib/pgpro_redefinition install
        }
        init-pg
        start-pg

        nm -C ${install}/bin/postgres | grep -m 5 "__asan_init"
      }
      {
        begin_time=$(date +'%Y-%m-%d %H:%M:%S')
        token_time=$(date +%s.%6N)

        tokens=(
          'ERROR'
          'Aborted'
          'Segmentation'
          'VALGRINDERROR'
        );

        cd ${build} && (
          echo "- 1.1 -"
          make -sj$(nproc) -C contrib/pgpro_redefinition check
          echo "- 1.2 -"
          make -sj$(nproc) -C contrib/pgpro_redefinition installcheck
          echo "- 1.3 -"
          make -sj$(nproc) -C src/test installcheck
          echo "- 1.4 -"
          make -sj$(nproc) -C src/test/xid-64 installcheck
          # make -sj$(nproc) -C src/test/modules/test_atomic_group check
          # echo "- 1.2 -"
          # psql-f ~/upload/21909-init-btree-parallel-saop.sql
          # make -sj$(nproc) -C src/test/modules/test_atomic_group installcheck
          # make -sj$(nproc) -C src/test/regress installcheck

          # ${install}/bin/pgbench -d postgres -c 12 -j 4 -T 600 -n -f ~/upload/21909-btree-parallel-saop.sql
          # psql-f "${ppg}/task-sql/21574-test-epic-1.sql"
          # psql-f "${ppg}/task-sql/21574-test-bug-1.sql"

          # echo "- 1.4 -"
          # psql-c "select  sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';"
          # echo "- 1.5 -"
          # psql-f "${ppg}/task-sql/21574-test-epic-1.sql"
        )

        log-token-pg

        cd ${install} && (
          # Запуск ПГ под Valgrind
          export SRC=${repo}
          export BIN=${install}/bin

          ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
          ./bin/psql --pset=pager=off \
                      -d "postgres" \
                      -c "select pg_backend_pid(), version();"
        )
#
        cd ${build} && (
          echo "- 2.1 -"
          make -sj$(nproc) -C contrib/pgpro_redefinition check
          echo "- 2.2 -"
          make -sj$(nproc) -C contrib/pgpro_redefinition installcheck
          echo "- 2.3 -"
          make -sj$(nproc) -C src/test installcheck
#          # echo "- 3.1 -"
#          # make -sj$(nproc) -C src/test/regress installcheck
#          # echo "- 3.2 -"
#          # psql-f ~/upload/21909-init-btree-parallel-saop.sql
#          # echo "- 3.3 -"
#          # ${install}/bin/pgbench -d postgres -c 12 -j 4 -T 600 -n -f ~/upload/21909-btree-parallel-saop.sql
#          # make -sj$(nproc) -C src/test/modules/test_atomic_group installcheck
#          # echo "- 3.2 -"
#          # make -sj$(nproc) -C src/test/regress installcheck
#          # echo "- 3 -"
#          # make -sj$(nproc) -C src/test installcheck
        )
#
        log-token-pg

        echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
        sleep 5

        since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
        echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
        sudo coredumpctl --no-pager --since="${since_time}" --until="now" # 1>/dev/null 2>&1;
      }
    done
  }

  # coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}