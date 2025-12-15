

#### Main test

```bash
BRANCHES=~/.16357

cat > ${BRANCHES} << EOF
origin/16357-ent-18
EOF

cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

for branch in $(cat ${BRANCHES}); do
  
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
  make -s tree-delete reset configure2 do-install-world initdb start psql-f \
    BRANCH=${branch} \
    CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
    CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
      
  make -s do-check do-installcheck
  make -s stop
  
done;
```

#### Создание окружения из множества версий

Текст скрипта.
```bash
#!/bin/bash

# rsync -av --exclude='.idea' --exclude='.git' --exclude='.gitignore' . ${PPG_NOTES}/updates_paths_test

# cd ~/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/updates_paths_test

# source get_pg_by_PGPRO-16357.sh  ~/pgpro


# ssh tstfrm5
# cd /pgpro/i.mikhaylovskiy/pg-tests

# ssh tstfrm5
# cd /pgpro/i.mikhaylovskiy/pg-tests
#
#./testrun.py \
#     --target altlinux-10 \
#     --vm_prefix=jomikk \
#     --vm_ram 8092 \
#     --keep
#
# vssh jomikk--altlinux-10-14584
# cd && cd pgpro/postgrespro/
# git rev-parse HEAD
# cd; source check_pg_upgrade.sh /home/test/pgpro/postgrespro

# # cp from laptop to tstfrm5
# wd=/home/jomikk/Development/Repo/git.postgrespro.ru/i.cherdakov/updates_paths_test
# scp ${wd}/check_pg_upgrade.sh tstfrm5:/pgpro/i.mikhaylovskiy/pg-tests/upload/
# scp ${wd}/check_pg_upgrade_test.sh tstfrm5:/pgpro/i.mikhaylovskiy/pg-tests/upload/

# # cp from tstfrm5 to VM and (User, Pass) = (test,TestPass1)
# cd upload; scp ./check_pg_upgrade.sh tstfrm5:upload/ test@192.168.122.191:/home/test/
# cd upload; scp ./check_pg_upgrade_test.sh tstfrm5:upload/ test@192.168.122.191:/home/test/

BRANCHES=~/.branchs_16357

if [ ! -d "${HOME}" ]; then
    echo 'Warn: directory $HOME is not exist or is not def.'
fi
# ---------------------------------------------------------------------------------------------------------------------
WORK_DIR=$HOME/work_dir
# ---------------------------------------------------------------------------------------------------------------------

if [ -z "$1" ]; then
    echo 'Error: arg $1 is empty. It is local source code repository directory'
    return 0
fi

if [ -d "${WORK_DIR}" ]; then
    echo 'Warn: directory $WORK_DIR is exist, if need re-build PG then remove it.'
    export WORK_DIR
    export PROC_DIR=$WORK_DIR/process_dir
    for version in $(seq 1 $(wc -l < ${BRANCHES})); do
      export PG${version}=$WORK_DIR/"pg${version}"
    done
    echo 'Warn: update environment by $WORK_DIR'
    return 0
fi

if [ -d "$1" ] && [ -f "$1/configure" ] && [ -n $(sed -n -e "s/^PACKAGE_VERSION='\(.*\)'$/\1-build/p" $1/configure) ];
then
  echo -e "Info: Go to the PG PRO repository: \n$1"
  cd $1
else
  echo -e "Error: The specified argument:\n$1\ndoes not match the PG PRO repository."
  return 0
fi

echo $0

if [ -f "./check_pg_upgrade.sh" ]; then
    echo "Error: The working directory contains the check_pg_upgrade.sh script, the reason is the presence of commands *git clean, reset* into this script."
    exit 1
fi

{
git --no-pager branch -r | grep -E 'origin/REL9_6_STABLE$';
git --no-pager branch -r | grep -E 'origin/REL_[1-9]?[0-9]_STABLE$';
git --no-pager branch -r | grep -E 'origin/std-9.6$';
git --no-pager branch -r | grep -E 'origin/std-[1-9]?[0-9]$';
git --no-pager branch -r | grep -E 'origin/ent-9.6$';
git --no-pager branch -r | grep -E 'origin/ent-1[0-7]$';
git --no-pager branch -r | grep -E 'origin/16357-ent-18$';
} | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | tee ${BRANCHES}

label() {
  case $1 in
      *STABLE*) echo 'v' ;;
      *std*)    echo 's' ;;
      *ent*)    echo 'e' ;;
      *)        echo '?' ;;  # значение по умолчанию
  esac
# # Usage examples:
# label "origin/REL9_6_STABLE"    # v
# label "origin/std-16"           # s
# label "origin/ent-master"       # e
# label "something-else"          # ?
}

with-icu() {
  case $1 in
      REL9_6_STABLE) echo '' ;;
            std-9.6) echo '' ;;
            ent-9.6) echo '' ;;
                  *) echo '--with-icu' ;;
  esac
}

export WORK_DIR
export PROC_DIR=$WORK_DIR/process_dir

mkdir $WORK_DIR
mkdir $PROC_DIR

echo "pg_entity = {" > ~/.folder_map.txt

# крайний коммит ветки может меняться, тесты точно повторяемы только на конкретных коммитах - точках гита.
for version in $(seq $(wc -l < ${BRANCHES})); do

    branch=$(sed -n ${version}p  ${BRANCHES})

    echo -e "Create: version - ${version}; branch - \033[35m${branch}\033[0m"

    export PG${version}=$WORK_DIR/"pg${version}"
    PG_PATH="PG${version}"

    mkdir "${!PG_PATH}"

    git clean -dfxq
    git reset --hard
    git fetch --all
    git checkout ${branch}

    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-Og" ./configure \
      --prefix="${!PG_PATH}" \
      --enable-debug \
      --enable-cassert \
      $(with-icu ${branch#origin/}) \
      --quiet

    M_GLOBAL='src/Makefile.global'
    MAJORVERSION=$(sed -n -e 's/MAJORVERSION\s\+=\s\+//; t changed; b; :changed; ;s/\"//; p' ${M_GLOBAL})
    echo -e "\033[92mMAJORVERSION = ${MAJORVERSION}\033[0m"

    # PG_CONFIG_H="src/include/pg_config.h";
    # PG_NUM=$(sed -n -e 's/#define\s\+PG[PRO_]\+VERSION_NUM\s\+//; t changed; b; :changed; ;s/\"//; p' ${PG_CONFIG_H})
    # echo "PGPRO_VERSION_NUM =  ${PG_NUM}"

    make install -sj$(nproc)
    make install -sj$(nproc) -C contrib/pageinspect

    # ${!PG_PATH}/bin/initdb -k -D ${!PG_PATH}/data$version
    ${!PG_PATH}/bin/initdb -k -D ${!PG_PATH}/data$version --no-locale

    echo "(edition, major) : folder"
    echo "('$(label ${branch})', $(echo "${MAJORVERSION}" | sed 's/^\([0-9]\+\).*/\1/')) : ${version}," | tee -a ~/.folder_map.txt
    echo "${MAJORVERSION}" > ${!PG_PATH}/bin/.majorversion
    echo -e "\033[96m--# - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - # - #--\033[0m\n"
done;

echo "}" | tee -a ~/.folder_map.txt

# Fix: ошибка неизветный параметр partition_backend
sed -i '/partition_backend/d' $PG9/data9/postgresql.conf
sed -i '/partition_backend/d' $PG10/data10/postgresql.conf

# Return to folder updates_paths_test/
cd -

cp -f ~/.folder_map.txt ./folder_map.py



# Пересборка ент17


    git clean -dfxq
    git reset --hard
    git fetch --all
    git checkout 'origin/ent-17'

    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-Og" ./configure \
      --prefix=/home/jomikk/work_dir/pg29 \
      --enable-debug \
      --enable-cassert \
      --quiet

    make install -sj$(nproc)
    make install -sj$(nproc) -C contrib/pageinspect

    # Так отрабатывает ./get_pg_by_PGPRO-16357_test.sh
    ~/work_dir/pg29/bin/initdb -k -D ~/work_dir/pg29/data29
    # Так ошибка при ./get_pg_by_PGPRO-16357_test.sh, что странно
    # ~/work_dir/pg29/bin/initdb -k -D ~/work_dir/pg29/data29 --no-locale
#command: "/home/jomikk/work_dir/pg30/bin/pg_restore" --host /home/jomikk/work_dir --port 50432 --username jomikk --clean --create --exit-on-error --verbose --transaction-size=1000 --dbname postgres "/home/jomikk/work_dir/process_dir/data30/pg_upgrade_output.d/20251215T110526.236/dump/pg_upgrade_dump_1.custom" >> "/home/jomikk/work_dir/process_dir/data30/pg_upgrade_output.d/20251215T110526.236/log/pg_upgrade_dump_1.log" 2>&1
#pg_restore: connecting to database for restore
#pg_restore: executing SELECT pg_catalog.set_config('search_path', '', false);
#pg_restore: connected to "postgres" database of Postgres Pro cluster with edition: enterprise
#pg_restore: connected to "postgres" database of Postgres Pro cluster with version: Postgres Pro (enterprise) 18.1.1 on x86_64-pc-linux-gnu, compiled by gcc-15 (GCC) 15.2.1 20250808 (Red Hat 15.2.1-1), 64-bit
#pg_restore: connected to "postgres" database of Postgres Pro cluster with edition: enterprise
#pg_restore: dropping DATABASE PROPERTIES template1
#pg_restore: dropping DATABASE template1
#pg_restore: creating DATABASE "template1"
#pg_restore: while PROCESSING TOC:
#pg_restore: from TOC entry 4511; 1262 1 DATABASE template1 jomikk
#pg_restore: error: could not execute query: ERROR:  ICU locale cannot be specified unless locale provider is ICU
#Command was: CREATE DATABASE "template1" WITH TEMPLATE = template0 OID = 1 STRATEGY = FILE_COPY ENCODING = 'SQL_ASCII' LOCALE_PROVIDER = libc LOCALE = 'C' ICU_LOCALE = 'C';

     M_GLOBAL='src/Makefile.global'
     MAJORVERSION=$(sed -n -e 's/MAJORVERSION\s\+=\s\+//; t changed; b; :changed; ;s/\"//; p' ${M_GLOBAL})
     echo -e "\033[92mMAJORVERSION = ${MAJORVERSION}\033[0m"
     echo "${MAJORVERSION}" > ~/work_dir/pg29/bin/.majorversion


```


#### Test.

```bash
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
```
