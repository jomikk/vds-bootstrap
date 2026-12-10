#!/bin/bash
{
  # ps aux | grep -E '[p]ostgres([[:space:]]|:)'
  {
    source "func-pg.sh"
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
      'origin/ent-master'
    );
    for branch in "${branches[@]}"; do
      {
        echo "Ent / branch : ${branch} ... "
        kill-pg
        env-pg ~/${branch##*/}
        git-pg ${branch}
        install-pg
        init-pg
        start-pg
        psql-c "select version();"
        stop-pg
        # gdb --args ${install}/bin/postgres -D ${data} -l ${log}
      }
    done
  }
  # coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}


}