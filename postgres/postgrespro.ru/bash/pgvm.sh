#!/bin/bash

source ~/upload/func-pg.sh
killall postgres

{
  # User options by issue : 16485
  export repo=~/ent-master;
  export branch=origin/13962-ent-master;
  export patch1=~/upload/16751-v-force_rehash.patch
  export patch2=~/upload/16751-v-fix.patch
}

env-pg ${repo}
git-pg ${branch} ${patch1}
patch-pg ${patch2}
ins-pg

init-pg
start-pg

export LOG=~/upload/027_stream_regress_primary_err_2.log

cd ${build} && (
  echo "Info - patch : ${patch1}, ${patch2}, not add conf, not cp shed" >> ${LOG}
  counter=1
  while true; do
    echo "$(date '+[%Y-%m-%d %H:%M:%S]') Test, item: ${counter}"
    make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl 2>&1 ; result=$?
#    test $result -eq 0 \
#      || (grep 'Failed process was running:' src/test/recovery/tmp_check/log/027_stream_regress_primary.log)
    {
      test $result -eq 0 \
        && echo "Ok : $(date), item : ${counter}" \
        || echo "Error : --------------------------------------- : $(date), item : ${counter}"
    } >> ${LOG}
    test $result -eq 0 || (
      {
        grep   'Failed process was running:' src/test/recovery/tmp_check/log/027_stream_regress_primary.log;
        sed -n '/^not ok [0-9][0-9]*/{p;q;}' src/test/recovery/tmp_check/regression.out;
        echo "----- : ---------------------------------------";
      } >> ${LOG}
    )
    ((counter++))
  done
)

cd ${home}


