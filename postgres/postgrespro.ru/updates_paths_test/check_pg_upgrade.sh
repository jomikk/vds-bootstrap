#!/bin/bash

# rsync -av --exclude='.idea' --exclude='.git' --exclude='.gitignore' . ${PPG_NOTES}/updates_paths_test

# cd ~/Development/Repo/git.postgrespro.ru/i.cherdakov/updates_paths_test/

# source check_pg_upgrade.sh  ${PPG_GIT}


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

#if [ -d "${WORK_DIR}" ]; then
#    echo 'Warn: directory $WORK_DIR is exist, if need re-build PG then remove it.'
##    export WORK_DIR
##    export PROC_DIR=$WORK_DIR/process_dir
##    for version in $(seq 9 19); do
##      export PG${version}=$WORK_DIR/"pg${version}"
##    done
##    echo 'Warn: update environment by $WORK_DIR'
#    return 0
#fi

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
    echo "Ошибка: запрещен запуск check_pg_upgrade.sh из директории расположения скрипта, причина - наличие команд *git clean, reset* в этом скрипте."
    exit 1
fi


# Версии и ветки для проверки обновлений, проверяем правило:
#   От версии из ветки в списке можно перейти к версии из ветки в списке ниже посредством pg_upgrade
{
git --no-pager branch -r | grep -E 'origin/REL9_6_STABLE$';
git --no-pager branch -r | grep -E 'origin/REL_[1-9]?[0-9]_STABLE$';
git --no-pager branch -r | grep -E 'origin/std-9.6$';
git --no-pager branch -r | grep -E 'origin/std-[1-9]?[0-9]$';
git --no-pager branch -r | grep -E 'origin/ent-9.6$';
git --no-pager branch -r | grep -E 'origin/ent-[1-9]?[0-9]$';
git --no-pager branch -r | grep -E 'origin/ent-master$';
} | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | tee ~/.branch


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

# крайний коммит ветки может меняться, тесты точно повторяемы только на конкретных коммитах - точках гита.
for version in $(seq 1 $(wc -l < ~/.branch)); do

    branch=$(sed -n ${version}p  ~/.branch)

    echo "Create: version - ${version}; branch - ${branch}"

    export PG${version}=$WORK_DIR/"pg${version}"
    mkdir "PG$version"

    git clean -dfxq
    git reset --hard
    git checkout ${branch}

    PG_PATH="PG$version"

    CPPFLAGS="-Og" ./configure --prefix="${!PG_PATH}" --enable-debug --enable-cassert $(with-icu ${branch#origin/}) --quiet

    MAJORVERSION='src/Makefile.global'
    PG_NUM=$(sed -n -e 's/MAJORVERSION\s\+=\s\+//; t changed; b; :changed; ;s/\"//; p' ${MAJORVERSION})
    echo "MAJORVERSION = ${PG_NUM}"

    PG_CONFIG_H="src/include/pg_config.h";
    PG_NUM=$(sed -n -e 's/#define\s\+PG[PRO_]\+VERSION_NUM\s\+//; t changed; b; :changed; ;s/\"//; p' ${PG_CONFIG_H})
    echo "PGPRO_VERSION_NUM =  ${PG_NUM}"

#    make install -sj$(nproc)
#    make install -sj$(nproc) -C contrib/pageinspect
#
#    ${!PG_PATH}/bin/initdb -k -D ${!PG_PATH}/data$version
#    # ${!PG_PATH}/bin/initdb -k -D ${!PG_PATH}/data$version --no-locale

done;

# Fix: ошибка неизветный параметр partition_backend
sed -i '/partition_backend/d' $PG9/data9/postgresql.conf
sed -i '/partition_backend/d' $PG10/data10/postgresql.conf

# Return to folder updates_paths_test/
cd -


# PG_CONFIG_H="src/include/pg_config.h";
# echo $(sed -n -e 's/#define\s\+PGPRO_VERSION_NUM\s\+\"//; t changed; b; :changed; ;s/\"//; p' "$PG_CONFIG_H")


## Check test for Test pg_upgrade
#    old=21
#    new=27
#
#    old_branch=$(sed -n ${old}p  ~/.branch)
#    new_branch=$(sed -n ${new}p  ~/.branch)
#
#    echo "Test pg_upgrade : ${old_branch} -> ${new_branch}"
#
#    old_branch='ent-9'
#    new_branch='ent-15'
#
#    old=$(sed -n "/$old_branch/=" ~/.branch)
#    new=$(sed -n "/$new_branch/=" ~/.branch)
#
#    echo "Test pg_upgrade : ${old} -> ${new}; ${old_branch} -> ${new_branch}"
#
#    rm -rf ~/work_dir/process_dir/data${old} && cp -r ~/work_dir/pg${old}/data${old} ~/work_dir/process_dir/data${old}
#    rm -rf ~/work_dir/process_dir/data${new} && cp -r ~/work_dir/pg${new}/data${new} ~/work_dir/process_dir/data${new}
#
#    ~/work_dir/pg${new}/bin/pg_upgrade \
#      -D ~/work_dir/process_dir/data${new} -d ~/work_dir/process_dir/data${old} \
#      -B ~/work_dir/pg${new}/bin -b ~/work_dir/pg${old}/bin > ~/buffer; result=$?
#
#    test $result -eq 0 && echo 'Ok' || (echo 'Error' && cat ~/buffer)
