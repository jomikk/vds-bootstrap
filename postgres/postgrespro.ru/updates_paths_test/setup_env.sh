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

if [ -z "$1" ]; then
    echo "Ошибка: аргумент с исходным кодом пустой"
    return 0
fi

if [ -d "$HOME/work_dir" ]; then
    echo "Ошибка: директория work_dir существует, удалите work_dir."
    return 0
fi

if [ -d "$1" ] && [ -f "$1/configure" ] && [ -n $(sed -n -e "s/^PACKAGE_VERSION='\(.*\)'$/\1-build/p" $1/configure) ];
then
  echo -e "Переход в репозиторий ПГ ПРО: \n$1"
  # SOURCE_DIR
  cd $1
else
  echo -e "Ошибка: указанный аргумент:\n  $1 \nне соответствует репозиторию ПГ ПРО."
  return 0
fi

echo $0

# крайний коммит ветки может меняться, тесты точно повторяемы только на конкретных коммитах - точках гита.
branch() {
  version=$1
  case $version in
       9) echo "ent-9.6" ;;
       18) echo "ent-master" ;;
       *) echo "ent-$1" ;;
  esac
}

with-icu() {
  version=$1
  case $version in
       9) ;;
       *) --with-icu ;;
  esac
}

if [ -f "./setup_env.sh" ]; then
    echo "Ошибка: попытка запуска setup_env.sh из директории теста (* запрещено из за git clean, reset *)"
    exit 1
fi

export WORK_DIR=$HOME/work_dir
# директория копий собранных по гиту кластеров и их обновления
export PROC_DIR=$WORK_DIR/process_dir

mkdir $WORK_DIR 
mkdir $PROC_DIR

for version in $(seq 9 18); do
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
