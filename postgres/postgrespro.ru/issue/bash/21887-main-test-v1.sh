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

        cd ${build} && (
          # echo "- 1.1 -"
          # make -sj$(nproc) -C contrib/postgres_fdw installcheck

          # echo "- 1.2 -"
          # # Настройки нагрузки
          # parallel_workers=4           # Сколько потоков запустить одновременно
          # repeat_count=15              # Сколько раз повторить тест в каждом потоке (итого 60 прогонов)
          # repeat_test="postgres_fdw"
          # # Формируем строку повторов, как в вашем варианте
          # regress_list=$(printf "${repeat_test} %.0s" $(seq 1 "${repeat_count}"))
          # # 3. Запускаем N параллельных воркеров, каждый в своей рабочей папке вывода
          # pids=()
          # for worker_id in $(seq 1 "${parallel_workers}"); do
          #     out_dir="${build}/tmp/fdw_worker_${worker_id}"
          #     rm -rf "$out_dir" && mkdir -p "$out_dir"
          #
          #     (
          #         echo "[Worker ${worker_id}] Starting ${repeat_count} iterations..."
          #         make -se -C contrib/postgres_fdw installcheck \
          #             REGRESS="$regress_list" \
          #             EXTRA_REGRESS_OPTS="--outputdir=${out_dir} --dbname=fdw_stress_${worker_id}" \
          #             NO_TEMP_INSTALL=1
          #     ) &
          #     pids+=($!)
          # done
          #
          # # 4. Ждем завершения всех потоков и фиксируем код возврата
          # failed=0
          # for pid in "${pids[@]}"; do
          #     if ! wait "$pid"; then
          #         failed=1
          #     fi
          # done
          #
          # if [ "$failed" -ne 0 ]; then
          #     echo "FAILED: One or more workers failed. Check /tmp/fdw_worker_*/regression.diffs"
          #     exit 1
          # fi

          # echo "- 1.3 -"
          # # Нагрузочное тестирование через pgbench
          #
          # # Создание удаленных и внешних таблиц + наполнение начальными данными
          # psql-f ~/upload/21887-pgbench-init-fdw.sql
          #
          # # 21887-tx-stress.sql - сценария 1: транзакционный стресс-тест (REPEATABLE READ + FDW JOIN/UPDATE)
          # # 21887-batch-insert.sql - сценария 2: массовая вставка 1000 строк за одну транзакцию
          #
          # # Настройки нагрузки (для быстрого прогона можно уменьшить DURATION до 30)
          # CLIENTS=50
          # THREADS=10
          # DURATION=60
          #
          # echo "=== СЦЕНАРИЙ 1: Транзакционный стресс-тест (clients=$CLIENTS, threads=$THREADS, ${DURATION}s) ==="
          # ls -l ${install}/bin/pgbench
          # ${install}/bin/pgbench -d postgres \
          #     -c "$CLIENTS" \
          #     -j "$THREADS" \
          #     -T "$DURATION" \
          #     -n \
          #     -f ~/upload/21887-tx-stress.sql
          #
          # echo ""
          # echo "=== СЦЕНАРИЙ 2: Тест массовой вставки при разных значениях batch_size ==="
          # for batch in 1 10 100 500 1000; do
          #     echo "--- Testing batch_size = ${batch} ---"
          #     psql-c "TRUNCATE remote_bulk_insert;"
          #     psql-c "ALTER SERVER loopback OPTIONS (ADD batch_size '${batch}');" 2>/dev/null || \
          #     psql-c "ALTER SERVER loopback OPTIONS (SET batch_size '${batch}');"
          #
          #     ${install}/bin/pgbench -d postgres \
          #         -c 10 \
          #         -j 4 \
          #         -T 20 \
          #         -n \
          #         -f ~/upload/21887-batch-insert.sql | grep -E "tps =|latency average"
          # done
          #
          # echo ""
          # echo "=== Проверка логов сервера на наличие ошибок/утечек/падений ==="
          # if grep -E "PANIC|FATAL|TRAP|Segmentation fault|out of memory|datum tuple without type" "${log}"; then
          #     echo "FAILED: Обнаружены критические ошибки в логе сервера!"
          # else
          #     echo "SUCCESS: Критических ошибок в логе сервера не обнаружено."
          # fi

          echo "- 1.4 -"
          # асинхронного стресс-тестирования (async_capable + JIT)
          SHARDS=32        # Количество внешних партиций (отдельных async-соединений на запрос)
          CLIENTS=16       # Одновременных клиентов pgbench (16 * 32 = до 512 параллельных FDW-сессий)
          THREADS=8
          DURATION=45

          createdb fdw_async_bench

          # 2. Создание 32 отдельных серверов и 32 внешних партиций (PARTITION BY HASH)
          psql-f ~/upload/21887-async-init.sql

          # 3. Проверка плана выполнения: убеждаемся, что используется Async Foreign Scan
          echo "=== Проверка плана выполнения (должен присутствовать Async Foreign Scan) ==="
          psql-c "EXPLAIN (COSTS OFF) SELECT shard_key, count(*), sum(amount) FROM async_events GROUP BY shard_key;"

          # 21887-async-queries.sql - сценарий pgbench с включенным JIT и распаковкой композитных/whole-row кортежей

          echo ""
          echo "=== Запуск асинхронного стресс-теста (shards=$SHARDS, clients=$CLIENTS, ${DURATION}s) ==="
          ${install}/bin/pgbench -d postgres \
              -c "$CLIENTS" \
              -j "$THREADS" \
              -T "$DURATION" \
              -n \
              -f ~/upload/21887-async-queries.sql

          echo ""
          echo "=== Проверка логов сервера ==="
          if grep -E "PANIC|FATAL|TRAP|Segmentation fault|out of memory|datum tuple without type" "$WORK_DIR/postgres.log"; then
              echo "FAILED: Обнаружены критические ошибки в логе сервера!"
              exit 1
          else
              echo "SUCCESS: Асинхронный тест с JIT успешно пройден без ошибок!"
          fi

          # repeat_count=50
          # repeat_test="postgres_fdw"
          # export REGRESS=$(printf "${repeat_test} %.0s" $(seq 1 ${repeat_count))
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