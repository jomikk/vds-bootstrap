#!/bin/bash

{
  {
    source ${ppg}/bash/func-pg.sh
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
      'origin/19434-std-master'
      'origin/19434-std-19.1'
    );
    for branch in "${branches[@]}"; do
      {
        echo "Ent / branch : ${branch} ... "

        kill-pg
        env-pg ~/issues/19434/ent
        git-pg ${branch}

        install-pg
        init-pg
        start-pg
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
          # Правка по задаче только в тесте
          PROVE_TESTS=t/002_pg_dump.pl make -sj$(nproc) -C src/bin/pg_dump check
          PROVE_TESTS=t/002_pg_dump.pl make -sj$(nproc) -C src/bin/pg_dump installcheck
        )

        log-token-pg

        # cd ${install} && (
          # Запуск ПГ под Valgrind
        #  export SRC=${repo}
        #  export BIN=${install}/bin

        #  ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
        #  ./bin/psql --pset=pager=off \
        #              -d "postgres" \
        #              -c "select pg_backend_pid(), version();"
        #)

        # cd ${build} && (
          # echo "- 3.1 -"
          # make -sj$(nproc) -C src/test/regress installcheck
          # echo "- 3.2 -"
          # psql-f ~/upload/21909-init-btree-parallel-saop.sql
          # echo "- 3.3 -"
          # ${install}/bin/pgbench -d postgres -c 12 -j 4 -T 600 -n -f ~/upload/21909-btree-parallel-saop.sql
          # make -sj$(nproc) -C src/test/modules/test_atomic_group installcheck
          # echo "- 3.2 -"
          # make -sj$(nproc) -C src/test/regress installcheck
          # echo "- 3 -"
          # make -sj$(nproc) -C src/test installcheck
        # )

        # log-token-pg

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
