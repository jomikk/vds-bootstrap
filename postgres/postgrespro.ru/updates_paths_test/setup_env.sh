#!/bin/bash


# rsync -av --exclude='.idea' --exclude='.git' --exclude='.gitignore' . ${PPG_NOTES}/updates_paths_test

# cd ~/Development/Repo/git.postgrespro.ru/i.cherdakov/updates_paths_test/

# source setup_env.sh  ${PPG_GIT}

# PGPRO-13785
# Секционирование по ссылке (PARTITION BY REFERENCE)


# Postgres Pro PGPRO-12968
# pageinpect: начать новую жизнь в Ent 18

# Заасанил на тебя
# PGPRO-11700
# PGPRO-14028
# PGPRO-15508

# PGPRO-11599
# rum: Индекс с WITH (order_by_attach) теряет строки при SELEC
#15430
#14650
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

    ${!PG_PATH}/bin/initdb -D ${!PG_PATH}/data$version -k --no-locale
done;

# Fix: ошибка неизветный параметр partition_backend
sed -i '/partition_backend/d' $PG9/data9/postgresql.conf
sed -i '/partition_backend/d' $PG10/data10/postgresql.conf

# Return to folder updates_paths_test/
cd -

# cd $WORK_DIR
