#!/bin/bash

# rsync -av --exclude='.idea' --exclude='.git' --exclude='.gitignore' . ${PPG_NOTES}/updates_paths_test

# cd ~/Development/Repo/git.postgrespro.ru/i.cherdakov/updates_paths_test/

# source check_pg_upgrade.sh  ${PPG_GIT}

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

BRANCHES=~/.branchs_12968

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


# Версии и ветки для проверки обновлений, проверяем правило:
#   От версии из ветки в списке можно перейти к версии из ветки в списке ниже посредством pg_upgrade
#   рассматривая случаи только для old_majorversion < new_majorversion
#{
#git --no-pager branch -r | grep -E 'origin/REL9_6_STABLE$';
#git --no-pager branch -r | grep -E 'origin/REL_[1-9]?[0-9]_STABLE$';
#git --no-pager branch -r | grep -E 'origin/std-9.6$';
#git --no-pager branch -r | grep -E 'origin/std-[1-9]?[0-9]$';
#git --no-pager branch -r | grep -E 'origin/ent-9.6$';
#git --no-pager branch -r | grep -E 'origin/ent-[1-9]?[0-9]$';
#} | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | tee ${BRANCHES}

{
git --no-pager branch -r | grep -E 'origin/REL9_6_STABLE$';
git --no-pager branch -r | grep -E 'origin/REL_[1-9]?[0-9]_STABLE$';
git --no-pager branch -r | grep -E 'origin/std-9.6$';
git --no-pager branch -r | grep -E 'origin/std-[1-9]?[0-9]$';
git --no-pager branch -r | grep -E 'origin/ent-9.6$';
git --no-pager branch -r | grep -E 'origin/ent-1[0-2]$';
git --no-pager branch -r | grep -E 'origin/12968-ent-13$';
git --no-pager branch -r | grep -E 'origin/12968-ent-14$';
git --no-pager branch -r | grep -E 'origin/12968-ent-15$';
git --no-pager branch -r | grep -E 'origin/12968-ent-16$';
git --no-pager branch -r | grep -E 'origin/12968-ent-17$';
git --no-pager branch -r | grep -E 'origin/12968-ent-master-3$';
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
    git checkout ${branch}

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
