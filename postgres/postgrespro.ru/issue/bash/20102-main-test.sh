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
     branches=(
        'origin/20102-ent-master'
        'origin/20102-ent-19.0'
     );
     for branch in "${branches[@]}"; do
       {
         killall postgres
         echo "Ent 20 / ${branch} ... "
         env-pg ~/issues/20102/ent-master
         # git-pg origin/ent-master
         git-pg ${branch}
         install-pg
         init-pg
       }
       {
         begin_time=$(date +'%Y-%m-%d %H:%M:%S')
         token_time=$(date +%s.%6N)

         cd ${build} && {
           make -sj$(nproc) -C contrib/pg_transfer check
           make -sj$(nproc) -C contrib/pg_transfer installcheck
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
