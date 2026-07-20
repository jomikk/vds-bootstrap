#!/bin/bash

# Поиск, воспроизведение для https://jira.postgrespro.ru/browse/PGPRO-19650
{
  export branch='origin/ent-master';
  export repo=/tmp/ent-master;
  export result=~/result.log

  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  export home=$(pwd);

  mkdir -p ${repo};
}
# Свободное место на tmpfs
df -h /tmp
# Клонирование репозитория исходного кода
(ls -A -C ${repo} 1>/dev/null 2>&1) && (
  test -z "$(ls -A -C ${repo} )" && (
    hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
    hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
    git -C ${repo} clone ${hub1} . || git -C ${repo} clone ${hub2} .
  )
)
git -C ${repo} clean -dfxq
git -C ${repo} reset --hard
git -C ${repo} fetch --all
# Переключение репозитория на ${branch}
git -C ${repo} checkout -f "${branch}"
# Находим все коммиты и выполняем на каждом их них тест
: > ${result}
item=0
git -C ${repo} rev-list ${branch} | tail -n +1 | while read -r commit_hash; do
  item=$((item + 1))
  token_time=$(date +%s.%6N)
  git -C ${repo} clean -dfxq
  git -C ${repo} reset --hard
  git -C ${repo} checkout -f "${commit_hash}"
  # Конфигурация и сборка на ${commit_hash}
  mkdir -p ${build};
  cd ${build} && (
    CFLAGS="-std=gnu17 -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes " \
    CPPFLAGS="-DUSE_VALGRIND" \
    $(realpath --relative-to=$(pwd) ${repo})/configure --prefix="${install}" --quiet
    make -sj$(nproc) install
  )
  cd ${home}
  # Инициализация и запуск Postgres под Valgrind
  ${install}/bin/initdb -D ${data} -k 2> ${install}/initdb.log
  valgrind \
      --error-limit=no \
      --error-markers=VALGRINDERROR-BEGIN,VALGRINDERROR-END \
      --gen-suppressions=all \
      --leak-check=no \
      --num-callers=50 \
      --quiet \
      --read-var-info=yes \
      --suppressions="${repo}/src/tools/valgrind.supp" \
      --trace-children=yes \
      --track-origins=yes \
      ${install}/bin/pg_ctl start -D "${data}" -l "${data}/postgresql.log"
  wait
  # Данные для файла результата.
  {
    echo "[INFO] ======================================================================="
    echo "item : ${item}"
    test -f ${install}/bin/initdb && (
      test -f ${data}/postmaster.pid && (
        # Тестовый запрос
        ${install}/bin/psql --pset=pager=off --quiet -d postgres -c "select * from pg_config;" >/dev/null 2>&1;
        retval=$?;
        test ${retval} -eq 0 && (
          [[ $(grep 'VALGRINDERROR' ${data}/postgresql.log | wc -l) -eq 0 ]] && (
            echo "[Status] this is good commit : ";
          ) || echo "[Status] this is bad commit : ";
        ) || echo "[Status] error psql : ";
        ${install}/bin/pg_ctl stop -D "${data}" >/dev/null 2>&1;
        wait
      ) || echo "[Status] error running : ";
    ) || echo "[Status] error build : ";
    git -C "${repo}" --no-pager log -n 1 \
      --date=iso --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
    echo "[Elapsed,sec]:$(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)"
  } >> ${result}
done
cd ${home}
