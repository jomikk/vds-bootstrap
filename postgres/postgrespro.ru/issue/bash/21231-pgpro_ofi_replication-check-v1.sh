#!/bin/bash

# =============================================================================
# PGPRO-21231 [ent++] «Интеграция ядерных патчей для pgpro_ofi_replication».
# Воспроизведение из эпика задачи (описание под задачей). v1
#
# Эпик (описание PGPRO-21231): ядерные патчи для работы расширения
# pgpro_ofi_replication переносятся в ent-19, чтобы для следующих версий
# ent++/entFM не заводить кастомные ветви (до этого расширение жило на
# отдельных ветвях: 18.1.1, 18.3.2, 18.4.1; пакетируется отдельно).
#
# Скрипт = локальное воспроизведение CI-проверки репо pgpro_ofi_replication
# (ветка PGPRO-21231-ent-19.1, .gitlab-ci.yml: amd64-build-debian +
# amd64-module_check-debian, CORE_BRANCH=OFI_BRANCH=PGPRO-21231-ent-19.1):
#
#   1. Ядро: pgpro-dev/postgrespro ветка PGPRO-21231-ent-19.1
#      (de5493aa [PGPRO-21231] Refactor walsender/walreceiver ...).
#   2. Расширение: pgpro-dev/pgpro_ofi_replication ветка PGPRO-21231-ent-19.1
#      (90375be2 Adapt to the refactored walsender/walreceiver interfaces),
#      клон в contrib/pgpro_ofi_replication (как в CI, вместо submodule).
#   3. Ядерные патчи: git apply contrib/pgpro_ofi_replication/patches/*.patch
#      (ent-19.patch, make-19.patch, fixup_019_repslot_limit.patch, ...).
#   4. libfabric v2.6.x (pgpro-dev/libfabric) в /tmp/libfabric-install —
#      dev-пакета в системе нет, собираем как в CI (--enable-only, tcp/verbs/
#      udp/rxm/rxd/shm/psm3).
#   5. Сборка (как CI, in-tree, prefix ci_install): CPPFLAGS="-O0",
#      configure --enable-ofi-replication --enable-debug --enable-tap-tests
#      --enable-cassert --enable-injection-points --with-icu;
#      make && make install; make -C contrib/pgpro_ofi_replication install.
#   6. TAP-тесты (job-module_check_ent_tmpl): TEMP_CONFIG =
#      wal_sender_timeout=180s + shared_preload_libraries =
#      'pgpro_ofi_replication' + walsender_plugin_libraries =
#      'pgpro_ofi_replication' + pgpro_ofi_replication.bufsize = 131072;
#      make temp-install; make -C contrib/pgpro_ofi_replication check
#      (t/001_ofi_channel..t/009_ring_wraparound, драйвер run.pl).
#   7. Артефакты: лог прогона, ci_temp.conf и tmp_check/log расширения
#      копируются в ~/sandbox/slonik/21231/.
#
# Запуск:
#   bash ~/sandbox/slonik/21231/21231-ofi-check-v1.sh \
#     2>&1 | tee ~/sandbox/slonik/21231/21231-ofi-check-v1-run.log
# =============================================================================
{
  {
    # source ~/upload/func-pg.sh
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
      'origin/PGPRO-21231-ent-19.1'
    );
    for branch in "${branches[@]}"; do
      {
        echo "Ent / branch : ${branch} ... "

        kill-pg
        env-pg ~/issues/21231/ent
        git-pg ${branch}

        echo "contrib : pgpro_ofi_replication / branch : ${branch} ... "

        ofi='contrib/pgpro_ofi_replication'
        cd ${repo} && {
          for p in ${ofi}/patches/*.patch; do
            # echo "Patch : ${p}"
            patch-pg ${p} # || { echo "Error applying $p"; break; }
            echo "--- # ---"
          done
#          rm -rf ${ofi}
#          mkdir -p ${ofi}
#          cd ${ofi} && {
#            hub1='git@git.postgrespro.ru:pgpro-dev/pgpro_ofi_replication.git'
#            hub2='https://git.postgrespro.ru/pgpro-dev/pgpro_ofi_replication.git'
#            git-check ${branch} '-crf'
#            git rev-parse --verify ${branch} >/dev/null 2>&1
#            git apply ${ofi}/patches/*.patch || { echo "FAIL: git apply"; exit 1; }
#          }
#          cd ${repo}
          git -C ${repo} status --short
        }

        build-libfabric

        install-ofi-pg
        init-pg
        cat ${repo}/contrib/pgpro_ofi_replication/pgpro_ofi_replication.conf >> ${conf}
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

        ls -la "${install}/share/postgresql/extension/pgpro_ofi_replication"* \
               "${install}/lib/postgresql/pgpro_ofi_replication.so"
        ldd "${install}/lib/postgresql/pgpro_ofi_replication.so" | grep fabric

        psql-c "SELECT * FROM pg_available_extensions WHERE name = 'pgpro_ofi_replication';"
        psql-c "LOAD 'pgpro_ofi_replication';"

        # 1. Принудительно выбираем программный провайдер (tcp или shm — для тестов на одном хосте)
        # При необходимости отладки можно включить логи libfabric:
        # export FI_LOG_LEVEL="warn"   # или "info" / "debug" при поиске падений

        # при export FI_PROVIDER="tcp":Вы жестко запрещаете libfabric
        # $ FI_PROVIDER="tcp" fi_info -p psm3
        # fi_getinfo: -61 (No data available)

        # export FI_PROVIDER="tcp"

        cd ${build} && (
          echo "- 1.1 -"
          make -sj$(nproc) -C contrib/pgpro_ofi_replication check # PROVE_FLAGS="--verbose"
          make -sj$(nproc) -C contrib/pgpro_ofi_replication installcheck
          echo "- 1.2 -"
          make -sj$(nproc) -C src/test check
          make -sj$(nproc) -C src/test installcheck

          # make -sj$(nproc) -C src/test/modules/test_atomic_group check
          # echo "- 1.2 -"
          # psql-f ~/upload/21909-init-btree-parallel-saop.sql
          # make -sj$(nproc) -C src/test/modules/test_atomic_group installcheck
          # make -sj$(nproc) -C src/test/regress installcheck
          # echo "- 1.3 -"
          # ${install}/bin/pgbench -d postgres -c 12 -j 4 -T 600 -n -f ~/upload/21909-btree-parallel-saop.sql
          # psql-f "${ppg}/task-sql/21574-test-epic-1.sql"
          # psql-f "${ppg}/task-sql/21574-test-bug-1.sql"

          # echo "- 1.4 -"
          # psql-c "select  sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';"
          # echo "- 1.5 -"
          # psql-f "${ppg}/task-sql/21574-test-epic-1.sql"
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

#
## --- ppg: в интерактивной сессии экспортируется в ~/.bashrc; на случай
## --- автономного запуска — явный fallback и проверка.
#ppg=${ppg:-${HOME}/repo/github.com/jomikk/notes-by/postgres/postgrespro.ru}
#[ -f "${ppg}/bash/func-pg.sh" ] || { echo "FAIL: не найден ${ppg}/bash/func-pg.sh — задайте переменную ppg"; exit 1; }
#
#ART_DIR=${HOME}/sandbox/slonik/21231
#CORE_DIR=${HOME}/issues/21231/postgrespro
#CORE_BRANCH=origin/PGPRO-21231-ent-19.1
#OFI_BRANCH=origin/PGPRO-21231-ent-19.1
#LIBFABRIC_BRANCH=v2.6.x
#TEMP_CONFIG=/tmp/21231-temp.conf
#check_rc=
#
#{
#  mkdir -p ${ART_DIR} ${HOME}/issues/21231
#  source ${ppg}/bash/func-pg.sh
#}
#{
#  killall postgres
#  sleep 2
#  killall postgres 2>/dev/null
#}
#{
#  begin_time=$(date +'%Y-%m-%d %H:%M:%S')
#  tokens=(
#    'Aborted'
#    'Segmentation'
#    'buffer overflow detected'
#  )
#}
#
## ---------------------------------------------------------------------------
## 1. Ядро: pgpro-dev/postgrespro, ветка PGPRO-21231-ent-19.1.
## ---------------------------------------------------------------------------
#{
#  echo "=== Шаг 1: ядро pgpro-dev/postgrespro, ветка ${CORE_BRANCH} ==="
#  env-pg ${CORE_DIR}
#  git-pg ${CORE_BRANCH}
#  git -C ${repo} log -n 2 --date=iso --pretty=format:"%h %cd %an: %s"
#}
#
## ---------------------------------------------------------------------------
## 2. Расширение: pgpro_ofi_replication -> contrib/ (клон, как в CI).
## ---------------------------------------------------------------------------
#{
#  echo "=== Шаг 2: расширение pgpro_ofi_replication, ветка ${OFI_BRANCH} ==="
#  rm -rf ${repo}/contrib/pgpro_ofi_replication
#  git -C ${repo} rm -rf --cached contrib/pgpro_ofi_replication 2>/dev/null || true
#  git clone git@git.postgrespro.ru:pgpro-dev/pgpro_ofi_replication.git \
#    ${repo}/contrib/pgpro_ofi_replication \
#  || git clone https://git.postgrespro.ru/pgpro-dev/pgpro_ofi_replication.git \
#    ${repo}/contrib/pgpro_ofi_replication \
#  || { echo "FAIL: клонирование pgpro_ofi_replication не удалось"; exit 1; }
#  git -C ${repo}/contrib/pgpro_ofi_replication checkout ${OFI_BRANCH} \
#    || git -C ${repo}/contrib/pgpro_ofi_replication checkout origin/${OFI_BRANCH} \
#    || { echo "FAIL: нет ветки ${OFI_BRANCH}"; exit 1; }
#}
#
## ---------------------------------------------------------------------------
## 3. Ядерные патчи: git apply patches/*.patch (в корне ядра, как в CI).
## ---------------------------------------------------------------------------
#{
#  echo "=== Шаг 3: git apply patches/*.patch ==="
#  cd ${repo} && git apply contrib/pgpro_ofi_replication/patches/*.patch \
#    || { echo "FAIL: git apply патчей не прошёл"; exit 1; }
#  git -C ${repo} status --short
#}
#
## ---------------------------------------------------------------------------
## 4. libfabric v2.6.x — dev в системе нет, собираем (как в CI).
## ---------------------------------------------------------------------------
#{
#  echo "=== Шаг 4: libfabric ${LIBFABRIC_BRANCH} (pgpro-dev/libfabric) ==="
#  rm -rf /tmp/libfabric /tmp/libfabric-install
#  git clone --depth 1 -b ${LIBFABRIC_BRANCH} \
#    git@git.postgrespro.ru:pgpro-dev/libfabric.git /tmp/libfabric \
#  || git clone --depth 1 -b ${LIBFABRIC_BRANCH} \
#    https://git.postgrespro.ru/pgpro-dev/libfabric.git /tmp/libfabric \
#  || { echo "FAIL: клонирование libfabric не удалось"; exit 1; }
#  cd /tmp/libfabric
#  ./autogen.sh || { echo "FAIL: autogen.sh (нужны autoconf/automake/libtool)"; exit 1; }
#  ./configure --prefix=/tmp/libfabric-install --enable-only --enable-sm2=no \
#    --enable-psm3=yes --enable-psm3-hwloc --enable-tcp=yes --enable-verbs=yes \
#    --enable-udp=yes --enable-rxm=yes --enable-rxd=yes --enable-shm=yes \
#    --with-dlopen=no --quiet \
#    || { echo "FAIL: configure libfabric"; exit 1; }
#  make -sj$(nproc) && make -sj$(nproc) install \
#    || { echo "FAIL: сборка/установка libfabric"; exit 1; }
#  export PKG_CONFIG_PATH=/tmp/libfabric-install/lib/pkgconfig:${PKG_CONFIG_PATH}
#  export LD_LIBRARY_PATH=/tmp/libfabric-install/lib:${LD_LIBRARY_PATH}
#  export CFLAGS="-I/tmp/libfabric-install/include ${CFLAGS}"
#  export LDFLAGS="-L/tmp/libfabric-install/lib ${LDFLAGS}"
#}
#
## ---------------------------------------------------------------------------
## 5. Сборка ядра с --enable-ofi-replication + расширения (как в CI).
## ---------------------------------------------------------------------------
#{
#  echo "=== Шаг 5: сборка ядра (--enable-ofi-replication) и расширения ==="
#  cd ${CORE_DIR}
#  CPPFLAGS="-O0" ./configure --enable-ofi-replication --enable-debug \
#    --enable-tap-tests --enable-cassert --enable-injection-points --with-icu \
#    --prefix=$(pwd)/ci_install --quiet \
#    || { echo "FAIL: configure ядра"; exit 1; }
#  make -sj$(nproc) && make -sj$(nproc) install \
#    || { echo "FAIL: сборка/установка ядра"; exit 1; }
#  make -sj$(nproc) -C contrib/pgpro_ofi_replication \
#    && make -sj$(nproc) -C contrib/pgpro_ofi_replication install \
#    || { echo "FAIL: сборка/установка pgpro_ofi_replication"; exit 1; }
#  cp /tmp/libfabric-install/lib/libfabric.so* ${CORE_DIR}/ci_install/lib/ 2>/dev/null || true
#  [ -x "${CORE_DIR}/ci_install/bin/postgres" ] || { echo "FAIL: postgres не установлен"; exit 1; }
#}
#
## ---------------------------------------------------------------------------
## 6. TAP-тесты: temp-install + make check (как job-module_check_ent_tmpl).
## ---------------------------------------------------------------------------
#{
#  echo "=== Шаг 6: TAP-тесты pgpro_ofi_replication ==="
#  {
#    echo "wal_sender_timeout = 180s" > ${TEMP_CONFIG}
#    echo "shared_preload_libraries = 'pgpro_ofi_replication'" >> ${TEMP_CONFIG}
#    echo "walsender_plugin_libraries = 'pgpro_ofi_replication'" >> ${TEMP_CONFIG}
#    echo "pgpro_ofi_replication.bufsize = 131072" >> ${TEMP_CONFIG}
#  }
#  export TEMP_CONFIG
#  export PATH=${CORE_DIR}/ci_install/bin:${PATH}
#  export LD_LIBRARY_PATH=${CORE_DIR}/ci_install/lib:${LD_LIBRARY_PATH}
#
#  cd ${CORE_DIR}
#  make -sj$(nproc) temp-install || { echo "FAIL: make temp-install"; exit 1; }
#  make -sj$(nproc) -C contrib/pgpro_ofi_replication install
#
#  cd ${CORE_DIR}/contrib/pgpro_ofi_replication
#  rm -rf tmp_check
#  make PROVE_FLAGS='--timer' check || true
#  check_rc=$?
#  echo "make check: rc=${check_rc} (0 = OK; упавшие тесты см. в tmp_check/log)"
#}
#
## ---------------------------------------------------------------------------
## 7. Артефакты в ~/sandbox/slonik/21231/.
## ---------------------------------------------------------------------------
#{
#  echo "=== Шаг 7: артефакты -> ${ART_DIR} ==="
#  cp ${TEMP_CONFIG} ${ART_DIR}/ci_temp.conf 2>/dev/null || true
#  rm -rf ${ART_DIR}/ofi-tmp-check
#  cp -r ${CORE_DIR}/contrib/pgpro_ofi_replication/tmp_check ${ART_DIR}/ofi-tmp-check 2>/dev/null || true
#  {
#    echo "log : ${CORE_DIR}/contrib/pgpro_ofi_replication/tmp_check/log"
#    for token in "${tokens[@]}"; do
#      echo "${token} = $(grep -rh "${token}" ${CORE_DIR}/contrib/pgpro_ofi_replication/tmp_check/log 2>/dev/null | wc -l)"
#    done
#  }
#  echo "============================================================"
#  if [ -n "${check_rc}" ] && [ "${check_rc}" -eq 0 ]; then
#    echo "CHECK OK: pgpro_ofi_replication собран и прошёл TAP на ядре"
#    echo "          ${CORE_BRANCH} с ядерными патчами 21231."
#  else
#    echo "CHECK FAIL: rc=${check_rc:-N/A} — смотреть tmp_check/log и diff'ы"
#    echo "            в ${ART_DIR}/ofi-tmp-check."
#  fi
#  echo "time (begin,end) : ${begin_time}, $(date +'%Y-%m-%d %H:%M:%S')"
#  echo "артефакты: ${ART_DIR} (лог прогона, ci_temp.conf, ofi-tmp-check/)"
#}
#
#cd ${HOME}
