#!/bin/bash

# rsync -av --exclude='.idea' --exclude='.git' --exclude='.gitignore' . ${PPG_NOTES}/updates_paths_test

# cd ~/Development/Repo/git.postgrespro.ru/i.cherdakov/updates_paths_test/

# source setup_env.sh  ${PPG_GIT}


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
    for version in $(seq 9 19); do
      export PG${version}=$WORK_DIR/"pg${version}"
    done
    echo 'Warn: update environment by $WORK_DIR'
    return 0
fi

if [ -d "$1" ] && [ -f "$1/configure" ] && [ -n $(sed -n -e "s/^PACKAGE_VERSION='\(.*\)'$/\1-build/p" $1/configure) ];
then
  echo -e "Info: Go to the PG PRO repository: \n$1"
  # SOURCE_DIR
  cd $1
else
  echo -e "Error: The specified argument:\n$1\ndoes not match the PG PRO repository."
  return 0
fi

echo $0

# крайний коммит ветки может меняться, тесты точно повторяемы только на конкретных коммитах - точках гита.
branch() {
  version=$1
  case $version in
       9) echo "ent-9.6" ;;
       18) echo "ent-master" ;;
       19) echo "ent-master" ;;
       *) echo "ent-$1" ;;
  esac
}

with-icu() {
  # $(with-icu ${version})
  version=$1
  case $version in
      9) echo '' ;;
      *) echo '--with-icu' ;;
  esac
}

if [ -f "./setup_env.sh" ]; then
    echo "Ошибка: попытка запуска setup_env.sh из директории теста (* запрещено из за git clean, reset *)"
    exit 1
fi

export WORK_DIR
# директория копий собранных по гиту кластеров и их обновления
export PROC_DIR=$WORK_DIR/process_dir

mkdir $WORK_DIR 
mkdir $PROC_DIR

# Версию 19 условно считаем эталонной у нее только одна версия расширения 1.13 как эталон.
for version in $(seq 9 19); do
    export PG${version}=$WORK_DIR/"pg${version}"
    mkdir "PG$version"

    git clean -dfxq
    git reset --hard
    git checkout $(branch ${version})

    PG_PATH="PG$version"

    CPPFLAGS="-Og" ./configure --prefix="${!PG_PATH}" --enable-debug --enable-cassert $(with-icu ${version}) --quiet

    make install -sj$(nproc)
    make install -sj$(nproc) -C contrib/pageinspect

    ${!PG_PATH}/bin/initdb -k -D ${!PG_PATH}/data$version

    # ${!PG_PATH}/bin/initdb -k -D ${!PG_PATH}/data$version --no-locale
    # Иакой вариант вызывал ошибку на наличие параметра --no-locale:
    ## Restoring database schemas in the new cluster
    ##   template1
    ## *failure*
    ##
    ## Consult the last few lines of "/home/jomikk/work_dir/process_dir/data18/pg_upgrade_output.d/20251023T082833.516/log/pg_upgrade_dump_1.log" for
    ## the probable cause of the failure.
    ## Failure, exiting
    ##
    ## jomikk@fedora:~$ cat /home/jomikk/work_dir/process_dir/data18/pg_upgrade_output.d/20251023T082833.516/log/pg_upgrade_dump_1.log
    ## command: "/home/jomikk/work_dir/pg18/bin/pg_dump" --host /home/jomikk --port 50432 --username jomikk --schema-only --quote-all-identifiers --binary-upgrade --format=custom  --no-sync --file="/home/jomikk/work_dir/process_dir/data18/pg_upgrade_output.d/20251023T082833.516/dump/pg_upgrade_dump_1.custom" 'dbname=template1' >> "/home/jomikk/work_dir/process_dir/data18/pg_upgrade_output.d/20251023T082833.516/log/pg_upgrade_dump_1.log" 2>&1
    ##
    ##
    ## command: "/home/jomikk/work_dir/pg18/bin/pg_restore" --host /home/jomikk --port 50432 --username jomikk --clean --create --exit-on-error --verbose --transaction-size=1000 --dbname postgres "/home/jomikk/work_dir/process_dir/data18/pg_upgrade_output.d/20251023T082833.516/dump/pg_upgrade_dump_1.custom" >> "/home/jomikk/work_dir/process_dir/data18/pg_upgrade_output.d/20251023T082833.516/log/pg_upgrade_dump_1.log" 2>&1
    ## pg_restore: connecting to database for restore
    ## pg_restore: connected to "postgres" database of Postgres Pro cluster with version: Postgres Pro (enterprise) 18devel.1 on x86_64-pc-linux-gnu, compiled by gcc (GCC) 13.4.0, 64-bit
    ## pg_restore: connected to "postgres" database of Postgres Pro cluster with edition: enterprise
    ## pg_restore: dropping DATABASE PROPERTIES template1
    ## pg_restore: dropping DATABASE template1
    ## pg_restore: creating DATABASE "template1"
    ## pg_restore: while PROCESSING TOC:
    ## pg_restore: from TOC entry 4511; 1262 1 DATABASE template1 jomikk
    ## pg_restore: error: could not execute query: ERROR:  ICU locale cannot be specified unless locale provider is ICU
    ## Command was: CREATE DATABASE "template1" WITH TEMPLATE = template0 OID = 1 STRATEGY = FILE_COPY ENCODING = 'UTF8' LOCALE_PROVIDER = libc LOCALE = 'C' ICU_LOCALE = 'C';
    ##

    # old=9
    # new=15
    # rm -rf ~/work_dir/process_dir/data${old} && cp -r ~/work_dir/pg${old}/data${old} ~/work_dir/process_dir/data${old}
    # rm -rf ~/work_dir/process_dir/data${new} && cp -r ~/work_dir/pg${new}/data${new} ~/work_dir/process_dir/data${new}
    # ~/work_dir/pg${new}/bin/pg_upgrade -D ~/work_dir/process_dir/data${new} -d ~/work_dir/process_dir/data${old} -B ~/work_dir/pg${new}/bin -b ~/work_dir/pg${old}/bin

done;

# Fix: ошибка неизветный параметр partition_backend
sed -i '/partition_backend/d' $PG9/data9/postgresql.conf
sed -i '/partition_backend/d' $PG10/data10/postgresql.conf

# Return to folder updates_paths_test/
cd -

# cd $WORK_DIR
