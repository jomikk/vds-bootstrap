#!/bin/bash

# cd ~/Development/Repo/git.postgrespro.ru/i.cherdakov/updates_paths_test/

# chmod +x check_pg_upgrade_test.sh

# ./check_pg_upgrade_test.sh

item=0
count_version=$(wc -l < ~/.branch)

for old in $(seq 1 $((count_version - 1))); do

  for new in $(seq $((old + 1)) $count_version); do

    item=$((item + 1))

    old_branch=$(sed -n ${old}p  ~/.branch)
    new_branch=$(sed -n ${new}p  ~/.branch)

    echo "Test [${item}] pg_upgrade (${old} -> ${new}) : ${old_branch} -> ${new_branch}"

    rm -rf ~/work_dir/process_dir/data${old} && cp -r ~/work_dir/pg${old}/data${old} ~/work_dir/process_dir/data${old}
    rm -rf ~/work_dir/process_dir/data${new} && cp -r ~/work_dir/pg${new}/data${new} ~/work_dir/process_dir/data${new}

    ~/work_dir/pg${new}/bin/pg_upgrade \
      -D ~/work_dir/process_dir/data${new} -d ~/work_dir/process_dir/data${old} \
      -B ~/work_dir/pg${new}/bin -b ~/work_dir/pg${old}/bin > ~/.buffer; result=$?

    test $result -eq 0 && echo 'Ok' || (echo 'Error' && cat ~/buffer)
  done;

done;



