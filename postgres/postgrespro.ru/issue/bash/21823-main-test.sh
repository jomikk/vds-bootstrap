#!/bin/bash

{
  {
    # source ${ppg}/bash/func-pg.sh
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
    echo "Ent 17 ... "
    env-pg ~/issues/21823/ent-17
    git-pg origin/ent-17.6
    install-pg

    export pg_old=${install}/bin
  }
  {
     branches=(
        'origin/21823-ent-master'
        'origin/21823-ent-19.1'
        'origin/21823-ent-19.0'
     );
     for branch in "${branches[@]}"; do
       {
         killall postgres
         echo "Ent 20 / ${branch} ... "
         env-pg ~/issues/21823/ent-master
         # git-pg origin/ent-master
         git-pg ${branch}
         install-pg

         export pg_new=${install}/bin
       }
       {
         begin_time=$(date +'%Y-%m-%d %H:%M:%S')
         token_time=$(date +%s.%6N)

         # cd ${build} && {
         #   make -sj$(nproc) -C src/bin/pg_upgrade check
         #   make -sj$(nproc) -C src/bin/pg_resetwal check
         #   make -sj$(nproc) -C src/bin/pg_upgrade installcheck
         #   make -sj$(nproc) -C src/bin/pg_resetwal installcheck
         # }

         export CLIENTS=13
         export THREADS=4
         export TRANSACTIONS=5000
         export SCALE=50

         # ${ppg}/issue/bash/21823-upgrade_script.sh ${pg_old} ${pg_new} ~/issues/21823
         # ~/upload/21823-upgrade_script.sh ${pg_old} ${pg_new} ~/issues/21823 && {
         #   echo "ok - $(date +'%Y-%m-%d %H:%M:%S') - ${branch}" >> ~/upload/21823.log
         # }

         ~/upload/21823-test-mxact-resetwal.sh ${pg_old} ${pg_new} ~/issues/21823 && {
           echo "ok - $(date +'%Y-%m-%d %H:%M:%S') - ${branch}" >> ~/upload/21823.log
         }

         # ------------------------------------------------------------------------------------------------------------------
         echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
         sleep 5

         since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
         echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
         coredumpctl --no-pager --since="${since_time}" --until="now" >> ~/upload/21823.log # 1>/dev/null 2>&1;
       }
     done
  }
  cd ${home}
}
