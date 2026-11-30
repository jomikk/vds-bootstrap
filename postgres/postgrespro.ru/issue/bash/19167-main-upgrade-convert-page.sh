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
    echo "Std ... "
    kill-pg
    env-pg ~/issues/19167/std
    git-pg origin/std-18
    install-pg
    init-pg
    start-pg
  }
  {
    echo "Ent 1 ... "
    env-pg ~/issues/19167/ent
    # git-pg origin/19167-ent-master

    # git-pg origin/19167-ent-18.7
    git-pg 5859eaff185ef7fc60c4ae694f6c675762e83aae

    # git-pg origin/ent-master
    # git-pg 61e6f3f21e43330cc4d4d71105181a97ec957766
    # patch-pg ${ppg}/patch/task/18928-v-elog-v1.patch
    install-pg
    init-pg
  }
  {
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    token_time=$(date +%s.%6N)

    # Std --------------------------------------------------------------------------------------------------------------
    env-pg ~/issues/19167/std

     cd ${install} && (
      gunzip -c "/home/jomikk/Documents/Education/demodb/demo-20250901-3m.sql.gz" | ./bin/psql -d postgres
     )
    psql-f "${ppg}/issue/plsql/16750-c-std-data-1.sql"
    # psql-c "create table test(a int); insert into test select g from generate_series(1,100000) g;"
    # export fp="$(psql-tAq 'select pg_relation_filepath('\''idx_readings_2025_11_brin'\'');')"
    stop-pg

    # echo "fp : ${data}/${fp}"
    # test -f ${data}//${fp} && (
    #  dd if=/dev/urandom of=${data}/${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted'
    # ) || echo 'the file is NOT corrupted'

    export std=${install}

    # Ent 1 ------------------------------------------------------------------------------------------------------------
    env-pg ~/issues/19167/ent

    cd ${install} && (
      echo "pwd : $(pwd)"
      ./bin/pg_upgrade -B ./bin -D ./data  -b ${std}/bin -d ${std}/data
    )
    # set-conf-v2 "io_method:io_uring"
    start-pg

    # cd ${install} && (
    #   # Запуск ПГ под Valgrind
    #   export SRC=${repo}
    #   export BIN=${install}/bin
    #
    #   ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
    # )

   cd ${install}
#    ./bin/psql --pset=pager=off \
#                -d postgres \
#                -f "${ppg}/issue/plsql/16750-c-ent-data-1.sql"

     for thread in $(seq 120);do
      (
        echo "pwd :: $(pwd)"
        ./bin/psql --pset=pager=off \
                   -d postgres \
                   -f "${ppg}/issue/plsql/16750-c-ent-data-1.sql"
        ./bin/psql --pset=pager=off \
                 -d demo \
                 -f "${ppg}/issue/plsql/16750-c-air.sql"
      ) &
    done
    wait
    stop-pg

    tokens=(
      'Aborted'
      'Segmentation'
      'VALGRINDERROR'
    );

    log-token-pg

    # ------------------------------------------------------------------------------------------------------------------
    echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
    sleep 5

    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
    coredumpctl --no-pager --since="${since_time}" --until="now" # 1>/dev/null 2>&1;
  }
  cd ${home}
}
