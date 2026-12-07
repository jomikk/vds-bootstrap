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
    echo "Ent 17 ... "
    env-pg ~/issues/21823/ent-17
    git-pg origin/ent-17
    install-pg

    export pg_old=${install}/bin
  }
  {
    echo "Ent 20 ... "
    env-pg ~/issues/21823/ent-master
    # git-pg origin/ent-master
    git-pg origin/21823-ent-master
    install-pg

    export pg_new=${install}/bin
  }
  {
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    token_time=$(date +%s.%6N)

    ${ppg}/issue/bash/21823-upgrade_script.sh ${pg_old} ${pg_new} ~/issues/21823

    # ------------------------------------------------------------------------------------------------------------------
    echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
    sleep 5

    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
    coredumpctl --no-pager --since="${since_time}" --until="now" # 1>/dev/null 2>&1;
  }
  cd ${home}
}
