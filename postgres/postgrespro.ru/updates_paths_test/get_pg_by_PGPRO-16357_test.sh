#!/bin/bash

# cd ~/Development/Repo/git.postgrespro.ru/i.cherdakov/updates_paths_test/

# cp -f ${PPG_NOTES}/updates_paths_test/get_pg_by_PGPRO-16357_test.sh ~/work_dir/get_pg_by_PGPRO-16357_test.sh

# cd ~/work_dir

# chmod +x check_pg_upgrade_test.sh

# ./get_pg_by_PGPRO-16357_test.sh

BRANCHES=.branchs_16357

item=0; count_versions=$(wc -l < ~/${BRANCHES}); echo "count_versions = ${count_versions}" | tee output_result

#for old in $(seq 1 $((count_versions - 1))); do
for old in $(seq 29 29); do
s
  old_majorversion=$(cat ~/work_dir/pg${old}/bin/.majorversion)

  for new in $(seq $count_versions $count_versions); do

    new_majorversion=$(cat ~/work_dir/pg${new}/bin/.majorversion)

    if [ $(echo "${old_majorversion} < ${new_majorversion}" | bc -l) -eq 1 ]; then

      item=$((item + 1))

      old_branch=$(sed -n ${old}p  ~/${BRANCHES})
      new_branch=$(sed -n ${new}p  ~/${BRANCHES})

      echo; echo; echo;
      echo -e "\033[35m- = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = -\033[0m"
      echo "Test [${item}] pg_upgrade (${old} -> ${new}) : ${old_branch} -> ${new_branch}" | tee -a output_result

      rm -rf ~/work_dir/process_dir/data${old} && cp -r ~/work_dir/pg${old}/data${old} ~/work_dir/process_dir/data${old}
      rm -rf ~/work_dir/process_dir/data${new} && cp -r ~/work_dir/pg${new}/data${new} ~/work_dir/process_dir/data${new}

      echo; echo '-----> Before -------------------------------------------------------------------------'

      echo; echo 'Old: ----------------------------------------------------------------------------------'
      ~/work_dir/pg${old}/bin/pg_ctl start -D ~/work_dir/process_dir/data${old} -l ~/work_dir/pg${old}/bin/logfile && \
      ~/work_dir/pg${old}/bin/psql -d 'postgres' -c "SELECT version();" && \
      ~/work_dir/pg${old}/bin/psql -d 'postgres' -c "create table v(name text); insert into v select version()::text; select * from v;" && \
      ~/work_dir/pg${old}/bin/pg_ctl stop -D ~/work_dir/process_dir/data${old}
      pid=$(ss -xlp | grep .s.PGSQL. | sed -n 's/.*pid=\([0-9]*\).*/\1/p') && [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (kill -9 $pid && echo "kill -9 ${pid}") || echo "socket off"

      echo; echo 'New: ----------------------------------------------------------------------------------'
      ~/work_dir/pg${new}/bin/pg_ctl start -D ~/work_dir/process_dir/data${new} -l ~/work_dir/pg${new}/bin/logfile && \
      ~/work_dir/pg${new}/bin/psql -d 'postgres' -c "SELECT version();" && \
      ~/work_dir/pg${new}/bin/pg_ctl stop -D ~/work_dir/process_dir/data${new}
      pid=$(ss -xlp | grep .s.PGSQL. | sed -n 's/.*pid=\([0-9]*\).*/\1/p') && [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (kill -9 $pid && echo "kill -9 ${pid}") || echo "socket off"

      echo; echo 'Upgrade: ------------------------------------------------------------------------------'
      ~/work_dir/pg${new}/bin/pg_upgrade --swap \
        -D ~/work_dir/process_dir/data${new} -d ~/work_dir/process_dir/data${old} \
        -B ~/work_dir/pg${new}/bin -b ~/work_dir/pg${old}/bin > ~/.buffer; result=$?

      echo; echo '-----> After --------------------------------------------------------------------------'

#      echo; echo 'Old: ----------------------------------------------------------------------------------'
#      ~/work_dir/pg${old}/bin/pg_ctl start -D ~/work_dir/process_dir/data${old} -l ~/work_dir/pg${old}/bin/logfile && \
#      ~/work_dir/pg${old}/bin/psql -d 'postgres' -c "SELECT version();" && \
#      ~/work_dir/pg${old}/bin/pg_ctl stop -D ~/work_dir/process_dir/data${old}
#      pid=$(ss -xlp | grep .s.PGSQL. | sed -n 's/.*pid=\([0-9]*\).*/\1/p') && [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && kill -9 $pid || echo "socket off"

      echo; echo 'New: ----------------------------------------------------------------------------------'
      ~/work_dir/pg${new}/bin/pg_ctl start -D ~/work_dir/process_dir/data${new} -l ~/work_dir/pg${new}/bin/logfile && \
      ~/work_dir/pg${new}/bin/psql -d 'postgres' -c "SELECT version();" && \
      ~/work_dir/pg${new}/bin/psql -d 'postgres' -c "select * from v;" && \
      ~/work_dir/pg${new}/bin/pg_ctl stop -D ~/work_dir/process_dir/data${new}
      pid=$(ss -xlp | grep .s.PGSQL. | sed -n 's/.*pid=\([0-9]*\).*/\1/p') && [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (kill -9 $pid && echo "kill -9 ${pid}") || echo "socket off"
#      result=$?



      (test $result -eq 0 && echo 'Ok' || (echo 'Error' && cat ~/.buffer)) | tee -a output_result
      echo;
    fi
  done;
done;


#
#После смены:
#
#Старый кластер получает каталог с данными новой версии (но он уже остановлен)
#
#Новый кластер начинает работать с данными в каталоге старой версии
#
#Фактические данные не перемещаются физически!