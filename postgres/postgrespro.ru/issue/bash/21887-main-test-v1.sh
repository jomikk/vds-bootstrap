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
      'origin/21887-ent-18.7'
      # 'origin/21887-ent-17.12'
      # 'origin/21887-ent-16.16'
      # 'origin/21887-ent-15.20'
      # 'origin/21887-ent-14.25'
      # 'origin/21887-ent-14.25'
      # 'origin/ent-master'
    );
    for branch in "${branches[@]}"; do
      {
        echo "Ent / branch : ${branch} ... "
        kill-pg
        env-pg ~/issues/21887/ent
        git-pg ${branch}
        install-pg
        init-pg
        set-conf-v2 "max_connections:1000"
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

        export test_id=${1:-1}

        cd ${build} && (

          # Стандартный installcheck
          if [ "${test_id}" = '1' ]; then
            echo "- 1.1 -"
            make -sj$(nproc) -C contrib/postgres_fdw installcheck
          fi

          # Параллельное зацикливание штатного теста
          if [ "${test_id}" = '2' ]; then
            echo "- 1.2 -"
            repeat_count=15
            repeat_test="postgres_fdw"
            regress_list=$(printf "${repeat_test} %.0s" $(seq 1 "${repeat_count}"))
            parallel_workers=4
            pids=()
            for worker_id in $(seq 1 "${parallel_workers}"); do
                out_dir="${build}/tmp/fdw_worker_${worker_id}"
                rm -rf "$out_dir" && mkdir -p "$out_dir"

                (
                    echo "[Worker ${worker_id}] Starting ${repeat_count} iterations..."
                    make -se -C contrib/postgres_fdw installcheck \
                        REGRESS="$regress_list" \
                        EXTRA_REGRESS_OPTS="--outputdir=${out_dir} --dbname=fdw_stress_${worker_id}" \
                        NO_TEMP_INSTALL=1
                ) &
                pids+=($!)
            done
            # Ждем завершения всех потоков и фиксируем код возврата
            failed=0
            for pid in "${pids[@]}"; do
                if ! wait "$pid"; then
                    failed=1
                fi
            done
            if [ "$failed" -ne 0 ]; then
                echo "FAILED: One or more workers failed"
            fi
          fi

          # Нагрузочное тестирование через pgbench
          if [ "${test_id}" = '3' ]; then
            echo "- 1.3 -"
            # Создание удаленных и внешних таблиц + наполнение начальными данными
            psql-f ~/upload/21887-pgbench-init-fdw.sql
            # 21887-tx-stress.sql - сценария 1: транзакционный стресс-тест (REPEATABLE READ + FDW JOIN/UPDATE)
            # 21887-batch-insert.sql - сценария 2: массовая вставка 1000 строк за одну транзакцию
            CLIENTS=50
            THREADS=10
            DURATION=60
            echo "=== Case 1: Transactional stress test (clients=$CLIENTS, threads=$THREADS, ${DURATION}s) ==="
            ls -l ${install}/bin/pgbench
            ${install}/bin/pgbench -d postgres \
                -c "$CLIENTS" \
                -j "$THREADS" \
                -T "$DURATION" \
                -n \
                -f ~/upload/21887-tx-stress.sql

            echo ""
            echo "=== Case 2: Bulk insert test with various values - batch_size ==="
            for batch in 1 10 100 500 1000; do
                echo "--- Testing batch_size = ${batch} ---"
                psql-c "TRUNCATE remote_bulk_insert;"
                psql-c "ALTER SERVER loopback OPTIONS (ADD batch_size '${batch}');" 2>/dev/null || \
                psql-c "ALTER SERVER loopback OPTIONS (SET batch_size '${batch}');"

                ${install}/bin/pgbench -d postgres \
                    -c 10 \
                    -j 4 \
                    -T 20 \
                    -n \
                    -f ~/upload/21887-batch-insert.sql | grep -E "tps =|latency average"
            done

            echo ""
            echo "=== Checking server logs ==="
            if grep -E "PANIC|FATAL|TRAP|Segmentation fault|out of memory|datum tuple without type" "${log}"; then
                echo "FAILED ..."
            else
                echo "SUCCESS."
            fi
          fi

          # Асинхронного стресс-тестирования (async_capable + JIT)
          if [ "${test_id}" = '4' ]; then
            echo "- 1.4 -"
            SHARDS=32        # Количество внешних партиций (отдельных async-соединений на запрос)
            CLIENTS=16       # Одновременных клиентов pgbench (16 * 32 = до 512 параллельных FDW-сессий)
            THREADS=8
            DURATION=45

            # Создание 32 отдельных серверов и 32 внешних партиций (PARTITION BY HASH)
            psql-f ~/upload/21887-async-init.sql

            # Проверка плана выполнения: убеждаемся, что используется Async Foreign Scan
            echo "=== Check the execution plan (Async Foreign Scan should be present) ==="
            psql-c "EXPLAIN (COSTS OFF) SELECT shard_key, count(*), sum(amount) FROM async_events GROUP BY shard_key;"

            # 21887-async-queries.sql - сценарий pgbench с включенным JIT и распаковкой композитных/whole-row кортежей

            echo ""
            echo "=== Running an asynchronous stress test (shards=$SHARDS, clients=$CLIENTS, ${DURATION}s) ==="
            ${install}/bin/pgbench -d postgres \
              -c "$CLIENTS" \
              -j "$THREADS" \
              -T "$DURATION" \
              -n \
              -f ~/upload/21887-async-queries.sql

            echo ""
            echo "=== Checking server logs ==="
            if grep -E "PANIC|FATAL|TRAP|Segmentation fault|out of memory|datum tuple without type" "${log}"; then
                echo "FAILED ... "
            else
                echo "SUCCESS."
            fi
          fi

          # make -sej$(nproc) -C contrib/postgres_fdw check
          # make -sej$(nproc) -C contrib/postgres_fdw installcheck

          # make -sj$(nproc) -C src/test/recovery installcheck
          # make -sj$(nproc) -C src/test/regress installcheck
          # echo "- 1.3 -"
          # psql-f "${ppg}/task-sql/21574-test-epic-1.sql"
          # psql-f "${ppg}/task-sql/21574-test-bug-1.sql"

          # echo "- 1.4 -"
          # psql-c "select  sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';"
          # echo "- 1.5 -"
          # psql-f "${ppg}/task-sql/21574-test-epic-1.sql"
        )

        log-token-pg

        # cd ${install} && (
        #   # Запуск ПГ под Valgrind
        #   export SRC=${repo}
        #   export BIN=${install}/bin
        #
        #   ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
        #   ./bin/psql --pset=pager=off \
        #               -d "postgres" \
        #               -c "select pg_backend_pid(), version();"
        # )
        #
        # cd ${build} && (
        #   # export PROVE_TESTS=t/039_end_of_wal.pl
        #
        #   echo "- 3.1 -"
        #   make -sj$(nproc) -C contrib/postgres_fdw installcheck
        #   # echo "- 3.2 -"
        #   # make -sj$(nproc) -C src/test/recovery installcheck
        #   # echo "- 3.2 -"
        #   # make -sj$(nproc) -C src/test/regress installcheck
        #   # echo "- 3 -"
        #   # make -sj$(nproc) -C src/test installcheck
        # )
        #
        # log-token-pg

        echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
        sleep 5

        since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
        echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
        coredumpctl --no-pager --since="${since_time}" --until="now" # 1>/dev/null 2>&1;
      }
    done
  }

  # bash
  # coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}