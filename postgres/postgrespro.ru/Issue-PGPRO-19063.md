

```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19063/ent;
  export branch=origin/19063-ent-master;
  # export branch=origin/19063-ent-14;
  # export branch=origin/ent-master;
  
  mkdir -p ${repo}
}

env-pg ${repo}
git-pg ${branch}
install-m32
# install-valgrind
install-contrib 'postgres_fdw'
init-pg
start-pg
# restart-valgrind

psql-c "select * from pg_config;"

#cd ${build} && (
#  echo "build : $(pwd)"
#
#  make installcheck -sj$(nproc) -C contrib/postgres_fdw
#
#  # echo "installcheck : src/test/regress ... "
#  # make -sj$(nproc) -C src/test/regress installcheck
#  #
#  # echo "installcheck : src/test/recovery ... "
#  # make -sj$(nproc) -C src/test/recovery installcheck
#  
#  # Получаем выполнение тестов в несколько потоков, выводы об успехе делают микс.
#  # echo "installcheck : src/test/* ... "
#  # make -sj$(nproc) -C src/test/ installcheck
#  
#  # Получаем выполнение тестов в один поток
#  # echo "installcheck : src/test/* ... "
#  # make -s -C src/test/ installcheck
#)
#tokens=(
#    'VALGRINDERROR'
#);
#  
#log-pg2
#tail ${log}
#
##restart-valgrind
#cd ${build} && (
#  echo "build : $(pwd)"
#  make installcheck -sj$(nproc) -C contrib/postgres_fdw
#)
#
#log-pg2
#tail ${log}

cd ${home}
```


```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432
df -h /tmp

{
  export repo=/tmp/ent-master;
  export branch=origin/ent-master;
  
  export valgrind=${notes}/bash/pg_valgrind[dot-ci-from-repo].sh
  export result=~/result2.log
}
env-pg ${repo} ${valgrind}
git-pg2 ${branch} -cr

: > ${result}
item=0
git -C ${repo} rev-list ${branch} | tail -n +1 | while read -r commit_hash; do
  item=$((item + 1))
  token_time=$(date +%s.%6N)
  git -C ${repo} checkout -f "${commit_hash}"
  install-valgrind
  init-pg
  start-valgrind
  psql-c "select * from pg_config;"
  {
    echo "[INFO] ======================================================================="
    echo "item : ${item}"
    test -f ${install}/bin/initdb && (
      test -f ${data}/postmaster.pid && (
        stop-pg 2>&1 >/dev/null
        [[ $(grep 'VALGRINDERROR' ${log} | wc -l) -eq 0 ]] && (
          echo "[Status] this is good commit : "
        ) || echo "[Status] this is bad commit : "
      ) || echo "[Status] error running : "
    ) || echo "[Status] error build : "
    git-log 1
    echo "[Elapsed,sec]:$(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)"
  } >> ${result}
done

cd ${home}
```

-Wunused-but-set-variable=
```bash
# Поиск, воспроизведение для https://jira.postgrespro.ru/browse/PGPRO-19650
{
  export branch='origin/ent-master';
  export repo=/tmp/ent-master;
  export result=~/result3.log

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
    CC="ccache gcc" \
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
        # Сначала перенаправляем stdout в /dev/null, потом stderr в stdout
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
```

```text
Сканировали коммиты ветки ent-master с помощью скрипта   [^scan-commits.sh], 
впервые появляется на коммите eb298ad31736090ff74efb6c1db10922268084d0, 
после исправления влива, далее для всех детей это аффектит на ent-master, таких коммитов уже 128, 
на более ранних, чем указанный не проявляется, просканировал весь 2025 год : 

{noformat}
[INFO] =======================================================================
item : 364
[Status] this is bad commit : 
eb298ad31736090ff74efb6c1db10922268084d0
   --> commit date: 2026-05-26 16:39:10 +0300, author date: 2026-05-20 12:30:11 +0300
   --> Mikhail Kharitonov: [PGPRO-18542;PGPRO-15138] Adjust VARATT_IS_EXTENDED call
[Elapsed,sec]:23.120653
[INFO] =======================================================================
item : 365
[Status] error build : 
bc5b2bc2db8079bc68dc7cb3fa4c0e2248d92ab1
   --> commit date: 2026-05-26 16:38:52 +0300, author date: 2026-05-19 20:02:58 +0300
   --> Mikhail Kharitonov: [PGPRO-18542;PGPRO-15138] Fix xmlParseInNodeContext call after vanilla merge
[Elapsed,sec]:10.389545
[INFO] =======================================================================
item : 366
[Status] error build : 
dfccc1cc768abd437a4d7c96a5814583854ea016
   --> commit date: 2026-05-26 16:38:47 +0300, author date: 2026-05-19 19:19:46 +0300
   --> Mikhail Kharitonov: [PGPRO-18542;PGPRO-15138] Add ProcSignals to wait_event_names.txt
[Elapsed,sec]:10.420129
[INFO] =======================================================================
item : 367
[Status] error build : 
25088198c4d25cfb59eaf26e36db8b3e708f07a9
   --> commit date: 2026-05-26 16:37:10 +0300, author date: 2026-05-26 16:37:10 +0300
   --> Mikhail Kharitonov: [PGPRO-18542;PGPRO-15138] Apply Postgres Pro changes after func.sgml split
[Elapsed,sec]:9.878006
[INFO] =======================================================================
item : 368
[Status] error build : 
0877fbd80cc1f58655fac3d77c72edacc2131f34
   --> commit date: 2026-05-26 16:36:28 +0300, author date: 2026-05-26 16:36:28 +0300
   --> Mikhail Kharitonov: [PGPRO-18542;PGPRO-15138] Apply changes from 64xid patch
[Elapsed,sec]:9.876557
[INFO] =======================================================================
item : 369
[Status] error build : 
74f661b64d3a6234d9a96222001974a2e520e137
   --> commit date: 2026-05-26 16:34:15 +0300, author date: 2026-05-19 08:56:25 +0300
   --> Mikhail Kharitonov: Merge tag 'MM-std-master-23.04.2026-138750dd' into 15138-ent-master
[Elapsed,sec]:9.899759
[INFO] =======================================================================
item : 370
[Status] error build : 
bb5d681609238a28bf54b2730c15e24e8a18d48e
   --> commit date: 2026-05-26 15:04:08 +0300, author date: 2026-05-26 13:57:42 +0300
   --> Karina Litskevich: PGPRO-18621; PGPRO-15138: Fix test output due to vanilla changes in error details
[Elapsed,sec]:.150387
[INFO] =======================================================================
{noformat}
 
```

```bash
$ git log ...
bb5d681609238a28bf54b2730c15e24e8a18d48e
--> commit date: 2026-05-26 15:04:08 +0300, author date: 2026-05-26 13:57:42 +0300
--> Karina Litskevich: PGPRO-18621; PGPRO-15138: Fix test output due to vanilla changes in error details
$ git checkout -f bb5d681609238a28bf54b2730c15e24e8a18d48e
Previous HEAD position was ce871253b92 PGPRO-19612 autoprepare rework
HEAD is now at bb5d6816092 PGPRO-18621; PGPRO-15138: Fix test output due to vanilla changes in error details
$ ls -l
total 184
-rw-r--r-- 1 jomikk jomikk 20 Jul 20 11:55 docker-compose.yml
-rw-r--r-- 1 jomikk jomikk 830 Jul 20 11:55 Dockerfile.tmpl
drwxr-xr-x 2 jomikk jomikk 300 Jul 20 11:55 expected
-rw-r--r-- 1 jomikk jomikk 1244 Jul 20 11:55 LICENSE
-rw-r--r-- 1 jomikk jomikk 813 Jul 20 11:55 Makefile
-rw-r--r-- 1 jomikk jomikk 1117 Jul 20 11:55 meson.build
-rwxr-xr-x 1 jomikk jomikk 279 Jul 20 11:55 mk_dockerfile.sh
-rw-r--r-- 1 jomikk jomikk 2777 Jul 20 11:55 pg_variables--1.0--1.1.sql
-rw-r--r-- 1 jomikk jomikk 4599 Jul 20 11:55 pg_variables--1.0.sql
-rw-r--r-- 1 jomikk jomikk 601 Jul 20 11:55 pg_variables--1.1--1.2.sql
-rw-r--r-- 1 jomikk jomikk 2349 Jul 20 11:55 pg_variables--1.2--1.3.sql
-rw-r--r-- 1 jomikk jomikk 85378 Jul 20 11:55 pg_variables.c
-rw-r--r-- 1 jomikk jomikk 158 Jul 20 11:55 pg_variables.control
-rw-r--r-- 1 jomikk jomikk 5778 Jul 20 11:55 pg_variables.h
-rw-r--r-- 1 jomikk jomikk 12967 Jul 20 11:55 pg_variables_record.c
-rw-r--r-- 1 jomikk jomikk 22304 Jul 20 11:55 README.md
-rwxr-xr-x 1 jomikk jomikk 3272 Jul 20 11:55 run_tests.sh
drwxr-xr-x 2 jomikk jomikk 180 Jul 20 11:55 sql
-rw-r--r-- 1 jomikk jomikk 0 Jul 20 11:55 valgrind.supp

Карина, получается по доке можно отметить два подхода с ключем --squash и без него,
 в случае этого ключа внешний репозиторий стал бы подпапкой исходного репозитория 
 и ПГ собирался бы на коммите тогда,и получается ошибки нет и в моем срипте,
  просто коммит сабтрии стал частью истории основной ветки. как то так.

git -C ${repo} rev-list ${branch} | grep bb5d681609238a28bf54b2730c15e24e8a18d48e
# > bb5d681609238a28bf54b2730c15e24e8a18d48e


как учесть git subtree при git -C ${repo} rev-list ${branch} , чтобы эти коммиты не попадали в выборку

git -C ${repo} rev-list ${branch} --grep="^git-subtree" --invert-grep | grep bb5d681609238a28bf54b2730c15e24e8a18d48e


```

```bash
{
  export branch='origin/ent-master';
  export repo=/tmp/ent-master;
  
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  export gitmsg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%n"
  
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
# Счетчик типов коммитов
counter=$(mktemp)
# Сканер
git -C ${repo} rev-list ${branch} | tail -n +1 | while read -r commit_hash; do
  git -C ${repo} ls-tree -d --name-only "${commit_hash}" | grep -qE "^(src|doc|contrib)$" && (
    printf 'P' >> "${counter}"
  ) || (
    printf 'S' >> "${counter}"
    # This is probably a subtree commit:
    git -C "${repo}" --no-pager log "${commit_hash}" -n 1 --date=iso --pretty=format:"${gitmsg}"
  )
done;
# Показания счетчика
postgres=$(tr -dc 'P' < "${counter}" | wc -c)
subtree=$(tr -dc 'S' < "${counter}" | wc -c)
# Отчет
echo "postgres : ${postgres}, probably a subtree : ${subtree}"
```


```bash
# Тест с dd
time for i in {1..1000}; do dd if=/dev/zero bs=1 count=1 of=/dev/null 2>/dev/null; done

# Тест с printf -  будет значительно быстрее.
time for i in {1..1000}; do printf '\x01' > /dev/null; done
```


```bash
token_time=$(date +%s.%6N)

# Ваши команды
ls -l
sleep 2

# Вычисляем прошедшее время
elapsed="$(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)"
# echo "elapsed: ${elapsed}"

echo "[Elapsed]:$(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)"
echo "elapsed: ${elapsed}"
```


```bash
# Поиск общей ветки, но это и так понятно та на которой мы нашли плохие коммиты
export commit_file=$(mktemp -t commits)

# Ищем строку и берем следующую строку, которая hash commit
sed -n '/This is bad commit/{n;p}' > ${commit_file}

# Читаем хеши
commits=()
while IFS= read -r line; do
    [[ -n "$line" ]] && commits+=("$line")
done < "${commit_file}"

echo "🔍 Ищем ветки, содержащие все коммиты из ${commit_file} ..."
echo 

# Получаем удалённые ветки
# git fetch --all --prune >/dev/null 2>&1

git branch -r --format='%(refname:short)' | while read -r branch; do
    # Проверяем, что ветка существует
    if ! git rev-parse --verify "$branch" >/dev/null 2>&1; then
        continue
    fi
    
    found_all=true
    for commit in "${commits[@]}"; do
        if ! git merge-base --is-ancestor "$commit" "$branch" 2>/dev/null; then
            found_all=false
            break
        fi
    done
    
    if $found_all; then
        echo "✅ $branch"
    fi
done
```

#### Тест 3

```bash
source ${notes}/bash/func-pg.sh

{
  export repo=~/issue/19063/merge-base;
  export branch=origin/ent-master;
}
env-pg ${repo} 
git-pg ${branch} -cr

commits=()
while read commit_hash; do
    git -C ${repo} rev-parse --verify "$commit_hash" >/dev/null 2>&1 && commits+=("${commit_hash}")
done < <(sed -n '/This is bad commit/{n;p}' ~/result.log)

{
  echo "🔍 Ищем какой коммит - самый последний общий предок ..."
  echo
  if [[ ${#commits[@]} -ge 2 ]]; then
    base=$(git -C ${repo} merge-base --octopus "${commits[@]}")
    echo "Общий предок: ${base}"
    git-pg ${base} -cr
    git-log
  else
    echo "❌ Нужно минимум 2 коммита"
  fi
}

```


```text
[INFO] =======================================================================
waiting for server to shut down..... done
server stopped
item : 361
This is bad commit : 
eb298ad31736090ff74efb6c1db10922268084d0
   --> commit date: 2026-05-26 16:39:10 +0300, author date: 2026-05-20 12:30:11 +0300
   --> Mikhail Kharitonov: [PGPRO-18542;PGPRO-15138] Adjust VARATT_IS_EXTENDED call
[INFO] =======================================================================
item : 362
Error build binary by make : 
bc5b2bc2db8079bc68dc7cb3fa4c0e2248d92ab1
   --> commit date: 2026-05-26 16:38:52 +0300, author date: 2026-05-19 20:02:58 +0300
   --> Mikhail Kharitonov: [PGPRO-18542;PGPRO-15138] Fix xmlParseInNodeContext call after vanilla merge
[INFO] =======================================================================
item : 363
Error build binary by make :
dfccc1cc768abd437a4d7c96a5814583854ea016
   --> commit date: 2026-05-26 16:38:47 +0300, author date: 2026-05-19 19:19:46 +0300
   --> Mikhail Kharitonov: [PGPRO-18542;PGPRO-15138] Add ProcSignals to wait_event_names.txt
[INFO] =======================================================================
item : 364
Error build binary by make : 
25088198c4d25cfb59eaf26e36db8b3e708f07a9
   --> commit date: 2026-05-26 16:37:10 +0300, author date: 2026-05-26 16:37:10 +0300
   --> Mikhail Kharitonov: [PGPRO-18542;PGPRO-15138] Apply Postgres Pro changes after func.sgml split
[INFO] =======================================================================
item : 365
Error build binary by make :
0877fbd80cc1f58655fac3d77c72edacc2131f34
   --> commit date: 2026-05-26 16:36:28 +0300, author date: 2026-05-26 16:36:28 +0300
   --> Mikhail Kharitonov: [PGPRO-18542;PGPRO-15138] Apply changes from 64xid patch
[INFO] =======================================================================
item : 366
Error build binary by make :
74f661b64d3a6234d9a96222001974a2e520e137
   --> commit date: 2026-05-26 16:34:15 +0300, author date: 2026-05-19 08:56:25 +0300
   --> Mikhail Kharitonov: Merge tag 'MM-std-master-23.04.2026-138750dd' into 15138-ent-master
[INFO] =======================================================================
item : 367
Error content repo : 
bb5d681609238a28bf54b2730c15e24e8a18d48e
   --> commit date: 2026-05-26 15:04:08 +0300, author date: 2026-05-26 13:57:42 +0300
   --> Karina Litskevich: PGPRO-18621; PGPRO-15138: Fix test output due to vanilla changes in error details
[INFO] =======================================================================
waiting for server to shut down.... done
server stopped
item : 368
This is good commit : 
ba93559a84734051af6afdca83a3c4d1e79ef56a
   --> commit date: 2026-05-26 13:27:56 +0300, author date: 2026-05-26 12:57:06 +0300
   --> e.marchenko: [DOC][PGPRO-17164] Update Revoking Superuser Access instruction
[INFO] =======================================================================
```



```bash
source ${notes}/bash/func-pg.sh
kill-pg 5555

{
  export repo=~/issue/19063/merge-base;
  export branch=origin/ent-master;
  export commit_revert1=eb298ad31736090ff74efb6c1db10922268084d0  
  export commit_revert2=eb298ad31736090ff74efb6c1db10922268084d0
  # diff
  # git -C "${repo}" show --format="" eb298ad31736090ff74efb6c1db10922268084d0
  export valgrind=${notes}/bash/pg_valgrind[dot-ci-from-repo].sh
}

env-pg ${repo}
# git-pg ${branch}
git-pg "${commit_revert1}" -cr
#git-pg "${commit_revert2}" -cr
#git -C ${repo} revert --no-edit --no-commit ${commit_revert2}
#git -C ${repo} revert --no-edit --no-commit bc5b2bc2db8079bc68dc7cb3fa4c0e2248d92ab1
#git -C ${repo} revert --no-edit --no-commit dfccc1cc768abd437a4d7c96a5814583854ea016
#git -C ${repo} revert --no-edit --no-commit 25088198c4d25cfb59eaf26e36db8b3e708f07a9
#git -C ${repo} revert --no-edit --no-commit 0877fbd80cc1f58655fac3d77c72edacc2131f34
#git -C ${repo} revert --no-edit --no-commit -m 74f661b64d3a6234d9a96222001974a2e520e137
# git -C ${repo} revert --no-edit --no-commit --strategy=recursive -X theirs 74f661b64d3a6234d9a96222001974a2e520e137
# && (
## git -C ${repo} revert --no-edit --no-commit --strategy=recursive -X theirs ${commit_revert1} && 
  install-valgrind 5555
  # install-valgrind 5555 2>&1 && echo "Ok install-valgrind" || echo "Error install-valgrind"
  init-pg
  # start-valgrind ${valgrind} 
  psql-c "select * from pg_config;"
    echo "[INFO] ======================================================================="
    echo "item : ${item}"
    test -f ${install}/bin/initdb && (
      test -f ${data}/postmaster.pid && (
        stop-pg 2>&1 >/dev/null
        [[ $(grep 'VALGRINDERROR' ${log} | wc -l) -eq 0 ]] && (
          echo "[Status] this is good commit : "
        ) || echo "[Status] this is bad commit : "
      ) || echo "[Status] error running : "
    ) || echo "[Status] error build : "
#  [[ $(grep 'VALGRINDERROR' ${log} | wc -l) -eq 0 ]] && (
#    echo "This is good commit : "
#    git-log 1
#  ) || (
#         echo "This is bad commit : "
#         git-log 1
#  )
#  stop-pg
#)
```


```bash
sed ... | while read commit_hash; do
    commits+=("${commit_hash}")   # ← это выполняется в subshell
done
# ← здесь commits снова пустой, потому что subshell завершился

✅ Как исправить
1. Использовать Process Substitution (< <(...)) вместо пайпа
bash
commits=()
while read -r commit_hash; do
    git -C "${repo}" rev-parse --verify "$commit_hash" >/dev/null 2>&1 && commits+=("$commit_hash")
done < <(sed -n '/This is bad commit/{n;p}' ~/result.log)

echo "${#commits[@]}"  # ✅ работает
```

#### Тест 4

```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19063/ent;
  export commit_branch=origin/ent-master;
  # export branch=origin/19063-ent-master;
}
env-pg ${repo}
git-pg ${commit_branch} -cr

export commits=$(mktemp)
echo "mktemp : ${commits}"
git -C ${repo} rev-list ${commit_branch} > ${commits}

git-bisect ${commits} 1184 
# Потом руками
```

```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19063/ent;
  export commit_branch=origin/ent-master;
  export valgrind=${notes}/bash/pg_valgrind[dot-ci-from-repo].sh
  # export branch=origin/19063-ent-master;
}
env-pg ${repo} ${valgrind}
git-pg ${commit_branch} -cr

export test=$(mktemp)
chmod +x ${test}

cat > ${test}<<BISECT
source ${notes}/bash/func-pg.sh
{
  export repo=~/issue/19063/ent;
  export branch=origin/ent-master;
  export valgrind=${notes}/bash/pg_valgrind[dot-ci-from-repo].sh
}
env-pg ${repo} ${valgrind}
git-log
install-valgrind
init-pg
start-pg
restart-valgrind
psql-c "select * from pg_config;"
stop-pg
echo "============================================================="
if [[ $(grep 'VALGRINDERROR' ${log} | wc -l) -eq 0 ]] then
  echo "good"
  true   # good
else
  echo "bad"
  false  # bad
fi
BISECT

cd ${repo} && (
  git bisect start
  git bisect bad HEAD
  git bisect good '58f9c4ee72de44ab8ff8cae6230c75b4f6cbc069'
  git bisect run ${test}
)
```

bb049a79d3447e97c0d4fa220600c423c4474bf9
--> commit date: 2025-08-02 21:59:46 -0400, author date: 2025-08-02 18:26:19 -0400
--> Tom Lane: Improve our support for Valgrind's leak tracking.

12efa48978c6dba5eca1b95758127181783fb217
--> commit date: 2025-08-03 10:49:03 +0900, author date: 2025-08-03 10:49:03 +0900
--> Fujii Masao: Fix assertion failure in pgbench when handling multiple pipeline sync messages.


```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19063/ent;
  export valgrind=${notes}/bash/pg_valgrind[dot-ci-from-repo].sh
  
  export commit_branch=origin/ent-master;
  # export branch=origin/19063-ent-master;
}
env-pg ${repo} ${valgrind}
git-pg ${commit_branch} -cr

export commits=$(mktemp)
echo "mktemp : ${commits}"
{
  echo '9e9190154ef204a4e814dcc99f763398f7094667';
  echo 'bb049a79d3447e97c0d4fa220600c423c4474bf9';
  echo '12efa48978c6dba5eca1b95758127181783fb217';
  echo '6a46089e458f2d700dd3b8c3f6fc782de933529a';
  echo '2106fe25a1c025a75effb7fefcbd47c68d4b9914';
  echo '37e774458542f2fc34ce3610c5fe39cf7b1d4818';  
} > ${commits}

git-bisect ${commits} 1 
git-bisect ${commits} 2 
git-bisect ${commits} 3 
git-bisect ${commits} 4 
# Потом руками

cd ${home}
```



```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/19063/ent;
  export valgrind=${notes}/bash/pg_valgrind[dot-ci-from-repo].sh
  
  export commit_branch=origin/ent-master;
  # export branch=origin/19063-ent-master;
}
env-pg ${repo} ${valgrind}
git-pg ${commit_branch} -cr

export commits=$(mktemp)
echo "mktemp : ${commits}"
{
  echo '99b2aa8d3ce142c4d79250d22ceae04189d68b64';
  echo '33a85b65fc22ed7b28e522f6ce6f468c3be6c463';
  echo 'cd6e823eab9623bf9b0308e9f88e6571e47b1376';
  echo '521fd69f3674e929228bf5959574ff2db5fcd1cf';
  echo 'c2beb9230fe6bd1f4ae099e73ecda18412aef74c';
  echo '64b0e195afaa83470c5bca741e25be760d7662b6';
  echo 'ce8a4749f6fc3a457e2b3ed33ac5b78643315195';
  echo '565d9b0e624829f3f457ea7c44bc5cd449838386';
} > ${commits}

for i in {1..8}; do git-bisect ${commits} ${i}; done

cd ${home}
```





Найти детей коммита
$ git -C ${repo} rev-list --all --parents | grep 'eb298ad31736090ff74efb6c1db10922268084d0'
9e9190154ef204a4e814dcc99f763398f7094667 bb049a79d3447e97c0d4fa220600c423c4474bf9



git -C ${repo} rev-list ${commit_branch} | grep 'bb049a79d3447e97c0d4fa220600c423c4474bf9'


git bisect start
git bisect bad HEAD
git bisect good a65c7af07b8287b3e7fb7728fc5d5fc7b5d40525
git bisect run ./test_script.sh



в чем ее отличие от git log, т.е. применяя git rev-list  
для ветки я вижу историю этой ветки как историю коммита на который указывает файл ветки гита?

Отличный вопрос! Вы правильно понимаете суть, но есть важные нюансы. Давайте разберемся по порядку.

## 📌 **Основное отличие: назначение и формат вывода**

| Характеристика | `git rev-list` | `git log` |
|----------------|----------------|-----------|
| **Назначение** | Низкоуровневая (plumbing) команда для скриптов и автоматизации | Высокоуровневая (porcelain) команда для чтения человеком |
| **Формат вывода по умолчанию** | Только хеши коммитов (каждый на новой строке) | Подробная информация: хеш, автор, дата, сообщение коммита |
| **Использование** | В скриптах, конвейерах, для обработки данных | Для просмотра истории в терминале |

## 🔍 **Про историю ветки**

Вы абсолютно правы: **`git rev-list ${branch}`** показывает историю **коммитов, достижимых из ветки** (начиная с коммита, на который указывает `${branch}`). Это те же самые коммиты, которые вы увидите в `git log ${branch}`.

Но есть одно **ключевое различие**:

### `git rev-list` показывает **все достижимые коммиты**
Это включает коммиты из **всех родителей**, т.е. всю историю слияний. Например, если у вас есть ветка `feature`, которая была создана от `main`, то `git rev-list feature` покажет:
- Коммиты из `feature`
- **Все** коммиты из `main`, которые были в момент создания ветки

### Пример для наглядности

```bash
# Допустим, у вас такая история:
# A - B - C (main)
#      \
#       D - E (feature)

git rev-list feature
# Выведет:
# E
# D
# C  <-- обратите внимание, это коммит из main
# B  <-- тоже из main
# A  <-- тоже из main

git log feature --oneline
# Выведет те же коммиты, но с сообщениями:
# E (commit message)
# D (commit message)
# C (commit message)
# B (commit message)
# A (commit message)
```

## ⚡ **Почему `git rev-list` не просто "история ветки"?**

Важная тонкость: **ветка в Git — это просто указатель (файл в `.git/refs/heads/`)**, который содержит хеш последнего коммита. Когда вы говорите "история ветки", вы на самом деле говорите "история коммитов, достижимых из этого указателя".

`git rev-list` строит граф достижимости, идя **от указателя ветки** по ссылкам `parent` в каждом коммите. Это и есть та самая "история".

## 🆚 **Ключевые различия на практике**

```bash
# 1. Управление выводом
git rev-list HEAD | wc -l          # ✅ Легко посчитать коммиты
git log --oneline | wc -l          # ⚠️ Можно, но медленнее и больше данных

# 2. Работа с диапазонами
git rev-list main..feature         # ✅ Только коммиты, которых нет в main
git log main..feature --oneline    # ✅ Тоже работает, но медленнее

# 3. Машиночитаемый вывод
git rev-list --pretty=format:"%H %an" HEAD  # ✅ Четкий парсинг
git log --format="%H %an" HEAD              # ✅ Тоже, но rev-list стабильнее для скриптов

# 4. Производительность
git rev-list --count HEAD           # ✅ Очень быстро
git log --oneline | wc -l           # ❌ Медленнее, т.к. нужно форматировать вывод
```

## 📝 **Итог**

Ваше понимание верно: `git rev-list ${branch}` показывает **историю коммитов, достижимых из указателя ветки** 
(т.е. из файла `.git/refs/heads/${branch}`).

Основные отличия от `git log`:
- **rev-list** — для скриптов (только хеши, быстрый, стабильный интерфейс)
- **log** — для людей (красивое форматирование, интерактивные опции типа `--graph`, `--patch`)

По сути, `git log` внутри себя использует `git rev-list` для получения списка коммитов, 
а затем добавляет к ним метаданные и форматирование.




