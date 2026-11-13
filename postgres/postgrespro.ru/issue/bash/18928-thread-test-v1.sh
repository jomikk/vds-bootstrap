#!/bin/bash
{
  # -----------------------------------------------------------------------------
  # Build
  # -----------------------------------------------------------------------------
  {
    export test=~/18928-thread-test-v1
  }
  {
    source ${test}/func-pg.sh
  }
  {
    echo "Std ... "
    kill-pg
    env-pg ${test}/std
    git-pg origin/std-14
    install-pg-v2
    init-pg
    start-pg
  }
  {
    echo "Ent 1 ... "
    env-pg ${test}/ent-1
    git-pg origin/18928-ent-19.1
    # git-pg origin/18928-ent-18.7
    # git-pg origin/18928-ent-master

    patch-pg ${test}/18928-v-elog-v1.patch
    install-pg-v2
    init-pg
  }
  # -----------------------------------------------------------------------------
  # Test
  # -----------------------------------------------------------------------------
  {
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    token_time=$(date +%s.%6N)

    # Std --------------------------------------------------------------------------------------------------------------
    env-pg ${test}/std

    cd ${install} && (
      gunzip -c ${test}/demo-20250901-3m.sql.gz | ./bin/psql -d postgres
    )
    psql-f ${test}/16750-c-std-data-1.sql
    export fp="$(psql-tAq 'select pg_relation_filepath('\''idx_readings_2025_11_brin'\'');')"
    stop-pg

    echo "fp : ${data}/${fp}"
    test -f ${data}//${fp} && (
      dd if=/dev/urandom of=${data}/${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted'
    ) || echo 'the file is NOT corrupted'

    export std=${install}

    # Ent 1 ------------------------------------------------------------------------------------------------------------
    env-pg ${test}/ent-1

    cd ${install} && (
      echo "pwd : $(pwd)"
      ./bin/pg_upgrade -B ./bin -D ./data  -b ${std}/bin -d ${std}/data
    )
    set-conf-v2 "io_method:io_uring"
    start-pg

    cd ${install}

    for thread in $(seq 20);do
      (
        echo "pwd :: $(pwd)"
        ./bin/psql --pset=pager=off \
                   -d postgres \
                   -f ${test}/16750-c-ent-data-1.sql
        ./bin/psql --pset=pager=off \
                 -d demo \
                 -f ${test}/16750-c-air.sql
      ) &
    done
    wait
    stop-pg

    export tokens=(
      'pgaio_io_set_handle_relation'
      'StartReadBuffer'
      'ResOwnerReleaseBufferConvert'
      'LockBufferForConvert'
      'UnLockBufferAfterConvert'
      'ProcessConvertPage'
      'ProcessConvertPages'
      'VALGRINDERROR'
    )
    log-token-pg

    export ent1=${install}
    # ------------------------------------------------------------------------------------------------------------------
    echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
    sleep 5

    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
    coredumpctl --no-pager --since="${since_time}" --until="now";
  }
  cd ${home}
}

