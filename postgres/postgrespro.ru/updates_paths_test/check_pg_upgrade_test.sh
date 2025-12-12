#!/bin/bash

# cd ~/Development/Repo/git.postgrespro.ru/i.cherdakov/updates_paths_test/

# chmod +x check_pg_upgrade_test.sh

# ./check_pg_upgrade_test.sh

BRANCHES=.branchs

item=0; count_versions=$(wc -l < ~/${BRANCHES}); echo "count_versions = ${count_versions}" | tee output_result

for old in $(seq 1 $((count_versions - 1))); do

  old_majorversion=$(cat ~/work_dir/pg${old}/bin/.majorversion)

  for new in $(seq $((old + 1)) $count_versions); do

    new_majorversion=$(cat ~/work_dir/pg${new}/bin/.majorversion)

    if [ $(echo "${old_majorversion} < ${new_majorversion}" | bc -l) -eq 1 ]; then

      item=$((item + 1))

      old_branch=$(sed -n ${old}p  ~/${BRANCHES})
      new_branch=$(sed -n ${new}p  ~/${BRANCHES})

      echo "Test [${item}] pg_upgrade (${old} -> ${new}) : ${old_branch} -> ${new_branch}" | tee -a output_result

#      rm -rf ~/work_dir/process_dir/data${old} && cp -r ~/work_dir/pg${old}/data${old} ~/work_dir/process_dir/data${old}
#      rm -rf ~/work_dir/process_dir/data${new} && cp -r ~/work_dir/pg${new}/data${new} ~/work_dir/process_dir/data${new}
#
#      ~/work_dir/pg${new}/bin/pg_upgrade \
#        -D ~/work_dir/process_dir/data${new} -d ~/work_dir/process_dir/data${old} \
#        -B ~/work_dir/pg${new}/bin -b ~/work_dir/pg${old}/bin > ~/.buffer; result=$?

      result=$?
      (test $result -eq 0 && echo 'Ok' || (echo 'Error' && cat ~/.buffer)) | tee -a output_result

    fi
  done;
done;



