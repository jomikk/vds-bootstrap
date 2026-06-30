#!/bin/bash

source ~/upload/func-pg.sh
killall postgres

{
  # User options by issue : 16485
  export repo=~/std;
  export branch=origin/18335-std-18;
}

env-pg ${repo}
git-pg ${branch}
ins-pg
init-pg
start-pg

export test_log=~/upload/027_stream_regress_primary_std.log
export test_diff=~/upload/027_stream_regress_primary_diff.log

cd ${build} && (
  echo "Info - patch : ${patch1}, ${patch2}, not add conf, not cp shed" >> ${test_log}
  counter=1
  while true; do
    echo "$(date '+[%Y-%m-%d %H:%M:%S]') Test, item: ${counter}"
    make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl 2>&1 ; result=$?
    {
      test $result -eq 0 \
        && echo "Ok : $(date), item : ${counter}" \
        || echo "Error : --------------------------------------- : $(date), item : ${counter}"
    } >> ${test_log}
    test $result -eq 0 || (
      {
        grep   'Failed process was running:' src/test/recovery/tmp_check/log/027_stream_regress_primary.log;
        sed -n '/^not ok [0-9][0-9]*/{p;q;}' src/test/recovery/tmp_check/regression.out;
        echo "----- : ---------------------------------------";
      } >> ${test_log}
      {
        echo "$(date '+[%Y-%m-%d %H:%M:%S]') Test, item: ${counter}";
        echo "-----------------------------------------------"
        cat src/test/regress/regression.diffs;
      } >> ${test_diff}
    )
    ((counter++))
  done
)

cd ${home}


