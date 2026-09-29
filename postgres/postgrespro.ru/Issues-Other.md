

## PGPRO-19370

```bash
echo "PGPRO-19370"

source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/ent;
  export branch=origin/19370-ent-master;
  export branch=origin/19370-ent-18;
  export branch=origin/19370-ent-17;
  
  export commit=$(git -C ${repo} rev-parse ${branch}~0);
  # Предыдущий коммит - дает воспроизведение проблемы. 
  # export commit=$(git -C ${repo} rev-parse ${branch}~1); 
}

env-pg ${repo}
git-pg ${commit}
ins-pg 5432

# Делаем переконфигурацию, была ошибка license_int.h:2: error: "PGLICDIR" redefined [-Werror] 
export install=${build}/install-2
ins-pg 5432

cat ${build}/src/common/license_int.h

cd ${home}
```


## PGPRO-19555

```bash
echo "PGPRO-19555"

source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/ent;
  export branch=origin/19555-ent-master;
  export commit=$(git -C ${repo} rev-parse ${branch}~0);
  # Предыдущий коммит - дает воспроизведение проблемы. 
  # export commit=$(git -C ${repo} rev-parse ${branch}~1); 
  
  export search_text="autovacuum_freeze_max_age"
  export context_lines=10
}

env-pg ${repo}
git-pg ${commit}
ins-pg 5432

init-pg
start-pg

get-guc2 "${search_text}"
get-guc2 "vacuum_failsafe_age"

cd ${repo}

## --- Проверка, что ветка существует ---
#if ! git rev-parse --verify "$branch" >/dev/null 2>&1; then
#    (echo "❌ Ошибка: ветка '$branch' не найдена"
#    exit 1)
#fi
#
## --- Проверка, что файл существует в ветке ---
#if ! git ls-tree -r "$branch" --name-only | grep -q "^$file$"; then
#    (echo "❌ Ошибка: файл '$file' не найден в ветке '$branch'"
#    exit 1)
#fi

# --- Поиск ---
rm -f /tmp/output1 /tmp/output2

export file="src/backend/utils/misc/guc_parameters.dat"
for commit in $(git rev-list "$branch" -- "$file"); do
  if git show "$commit:$file" 2>/dev/null | grep -q "$search_text"; then
    {
      echo "";
      echo -e "\U1F4CC Commit : $(git log --pretty=format:"${log_msg}" -1 "$commit")";
      echo -e "\U1F4DD Found  : --------------------";
      git show "$commit:$file" | grep -A "$context_lines" "$search_text" | head -n "$context_lines";
      echo "--------------------------------";
    } >> /tmp/output1
  fi
done

export file="src/backend/utils/misc/guc_tables.c"
for commit in $(git rev-list "$branch" -- "$file"); do
  # Проверяем, есть ли текст в файле на этом коммите
  if git show "$commit:$file" 2>/dev/null | grep -q "$search_text"; then
    {
      echo "";
      echo -e "\U1F4CC Commit : $(git log --pretty=format:"${log_msg}" -1 "$commit")";
      echo -e "\U1F4DD Found  : --------------------";
      git show "$commit:$file" | grep -A "$context_lines" "$search_text" | head -n "$context_lines";
      echo "--------------------------------";
    } >> /tmp/output2
  fi
done

cd ${home}
```

```text
Иван Михайловский (8.07.2026 15:07):
Михаил, привет.
Коротко по https://jira.postgrespro.ru/browse/PGPRO-19555, для autovacuum_freeze_max_age выставлено 10000000000,
а вот в src/backend/utils/misc/guc_tables.c значение указывалось как INT64CONST(10000000000), 
не нужно так же и в src/backend/utils/misc/guc_parameters.dat, а не просто значение?!

Михаил Харитонов (8.07.2026 15:33):
Привет Иван! Насколько я понимаю, нет. INT64CONST() был нужен в guc_tables.c, 
потому что это C-код и литерал 10000000000 без суффикса/макроса может иметь неподходящий тип на разных платформах. 
INT64CONST() как раз гарантирует, что получится константа типа int64.

А guc_parameters.dat это же не C-файл, а файл с данными, который затем обрабатывается генератором. 
Там должно быть просто числовое значение, а уже при генерации C-кода оно оборачивается в нужный макрос или приводится к нужному типу. 
Поэтому писать там INT64CONST(10000000000) не требуется (и, скорее всего, даже неправильно).
```


GCC поддерживает компиляцию с несколькими стандартами языка -std=c99, -std=c17 ... 
По умолчанию GCC использует не чистый стандарт, а его версию с расширениями (GNU extensions). 
Для большинства версий GCC (кроме 15) это -std=gnu11, 
например, ядро Linux долгое время компилировалось с -std=gnu89 и перешло на -std=gnu11 
Пример: ключевое слово: asm vs __asm__
Основное отличие ключевое слово asm в языке C является расширением GNU. 
Если компилируется код в строгом режиме, соответствующем стандарту (с флагами -std=c99, -std=c11 или -ansi), 
ключевое слово asm может быть недоступно, и компилятор выдаст ошибку.


## PGPRO-19584

```bash
echo "PGPRO-19584"

# Список правил UDP
sudo nft -a list ruleset | grep "udp"

# Запрет UDP
sudo nft add table inet block_udp &
wait
sudo nft "add chain inet block_udp input { type filter hook input priority 0; policy accept; }" &
wait
sudo nft "add chain inet block_udp output { type filter hook output priority 0; policy accept; }" &
wait
sudo nft add rule inet block_udp input meta l4proto udp drop &
wait
sudo nft add rule inet block_udp output meta l4proto udp drop &
wait

# Посмотреть все правила таблицы inet block_udp с handles
sudo nft -a list table inet block_udp
```

```bash
echo "PGPRO-19584"

sudo nft -a list table inet block_udp & 
wait 
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/ent;
  export branch=origin/19584-ent-17;
  export commit=$(git -C ${repo} rev-parse ${branch}~0);
  # Предыдущий коммит - дает воспроизведение проблемы. 
  # export commit=$(git -C ${repo} rev-parse ${branch}~1); 
}

env-pg ${repo}
git-pg ${commit} -
ins-pg 5432
init-pg
start-pg
set-guc "postmaster:enable_background_freezer:on" 2

export tokens=(
               'background freezer'
               'trying another address for background freezer'
               'could not send test message on socket for background freezer'
              );
log-pg2

stop-pg
cd ${home}
```

```bash
echo "PGPRO-19584"

# удалить всю таблицу со всеми созданными правилами целиком
sudo nft delete table inet block_udp &
wait
```

## PGPRO-12988

```bash
# T1
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/ent;
  export branch=origin/12988-std-master-actual;
  # export branch=origin/12988-std-18;
}

env-pg ${repo}
git-pg ${commit}
install-pg
init-pg
start-pg

psql-c "select * from pg_config;"

cd ${repo}

cd ${build} && (
  echo "build : $(pwd)"

  # make installcheck -sj$(nproc) -C contrib/postgres_fdw

  # echo "installcheck : src/test/regress ... "
  make -sj$(nproc) -C src/test/regress installcheck
  #
  # echo "installcheck : src/test/recovery ... "
  make -sj$(nproc) -C src/test/recovery installcheck
  
  # Получаем выполнение тестов в несколько потоков, выводы об успехе делают микс.
  # echo "installcheck : src/test/* ... "
  # make -sj$(nproc) -C src/test/ installcheck
  
  # Получаем выполнение тестов в один поток
  # echo "installcheck : src/test/* ... "
  # make -s -C src/test/ installcheck
)

cd ${install} && (

  # Этап 1: Инициализация (создание таблиц)
  ./bin/pgbench -i postgres --fillfactor=10
  
  # Этап 2: Запуск теста
  # ./bin/pgbench -j$(nproc) -c 10 -t 50 -P 10 postgres
  ./bin/pgbench -j$(nproc) -c 10 -T 360 -P 60 postgres
)

psql-c "VACUUM;"

stop-pg
cd ${home}
```

```bash
# T2
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/ent;
  export branch=origin/12988-std-master-actual;
  # export branch=origin/12988-std-18;
}

env-pg ${repo}
git-pg ${commit}
install-pg
init-pg

cd ${install} && (
  gdb -x ${notes}/case-by-qa/gdb/count-mem.gdb --args ./bin/postgres -D ${data} -l ${log}
)

```
```bash
# T2.1
{
  source ${notes}/bash/func-pg.sh;
  export repo=~/ent;
}
env-pg ${repo}
psql-c "select * from pg_config;"
```


## 19650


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
    # Чтобы эффективно использовать ccache gcc надо не делать git -C ${repo} clean -dfxq
    # git -C ${repo} reset --hard, но тогда не работает правильно логер.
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


```bash
# Поиск, воспроизведение для https://jira.postgrespro.ru/browse/PGPRO-19650
{
  export branch='origin/19650-ent-master';
  export repo=/tmp/ent;
  export result=~/result-patch-tmp.log

  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  export home=$(pwd);
  
  mkdir -p ${repo};
}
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
# Создадим файл для патча исправления
patch=$(mktemp)
: >${patch}
# Файл результата
: >${result}
# Находим все коммиты и выполняем на каждом их них тест
item=0
git -C ${repo} rev-list ${branch} | tail -n +1 | while read -r commit_hash; do
  item=$((item + 1))
  token_time=$(date +%s.%6N)
  git -C ${repo} clean -dfxq
  git -C ${repo} reset --hard
  git -C ${repo} checkout -f "${commit_hash}"
  # Для всех коммитов младше последнего накладываем патч исправление.
  [[ ${item} -eq 1 ]] && git --no-pager -C ${repo} format-patch -1 HEAD --stdout > ${patch}
  [[ ${item} -gt 1 ]] && (
    ls -hl "${patch}"
    test -f "${patch}" && (
      git -C ${repo} apply --check --allow-empty "${patch}" && (
        git -C ${repo} apply --allow-empty "${patch}" && echo "git apply ${patch}"
      )
    )
  )
  # Конфигурация и сборка на ${commit_hash}
  mkdir -p ${build};
  cd ${build} && (
    # Чтобы эффективно использовать ccache gcc надо не делать git -C ${repo} clean -dfxq
    # git -C ${repo} reset --hard, но тогда не работает правильно логер.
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
      --date=iso --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n";
    echo "[Elapsed,sec]:$(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)";
  } >> ${result}
done

cd ${home}
```

```text
[Elapsed,sec]:30.811364
[Elapsed,sec]:29.657095
[Elapsed,sec]:30.269576
[Elapsed,sec]:60.619817
[Elapsed,sec]:33.212633
[Elapsed,sec]:30.189502
[Elapsed,sec]:30.701199
[Elapsed,sec]:30.523712
[Elapsed,sec]:31.107819
[Elapsed,sec]:86.295447
[Elapsed,sec]:34.725006
[Elapsed,sec]:33.830119
[Elapsed,sec]:32.674964
[Elapsed,sec]:79.356413
[Elapsed,sec]:34.644401
[Elapsed,sec]:34.881987
[Elapsed,sec]:35.372352
[Elapsed,sec]:37.058662
[Elapsed,sec]:32.430981
[Elapsed,sec]:83.176401
[Elapsed,sec]:91.227309
[Elapsed,sec]:34.797908
[Elapsed,sec]:32.788517
[Elapsed,sec]:35.999385
[Elapsed,sec]:32.296448
[Elapsed,sec]:83.757737
[Elapsed,sec]:35.146597
[Elapsed,sec]:69.348444
[Elapsed,sec]:32.325522
[Elapsed,sec]:68.740108
[Elapsed,sec]:33.488261
[Elapsed,sec]:32.849515
[Elapsed,sec]:33.308355
[Elapsed,sec]:35.521823
[Elapsed,sec]:32.633311
[Elapsed,sec]:33.173978
[Elapsed,sec]:34.911809
[Elapsed,sec]:36.750262
[Elapsed,sec]:81.680511
[Elapsed,sec]:71.102077
[Elapsed,sec]:32.960799
[Elapsed,sec]:13.683140
[Elapsed,sec]:17.284171
[Elapsed,sec]:16.886916
[Elapsed,sec]:14.017395
[Elapsed,sec]:78.083651
[Elapsed,sec]:32.003651
[Elapsed,sec]:33.008735
[Elapsed,sec]:33.301258
```


## PGPRO-20015

```bash
{
  echo "PGPRO-20015"
  {
    source ${notes}/bash/func-pg.sh
  } 
  {
    killall postgres
    kill-pg 5432
  }
  {
    env-pg ~/issue/20015/ent
    git-pg origin/20015-ent-master;
    patch-pg ${notes}/patch/task/20015-v-add-log-enter-1.patch
  }
  {
    install-pg 5432
    # install-valgrind
  
    init-pg
    start-pg
    # restart-valgrind
   
    psql-c "select * from pg_config;"  
  }


  cd ${build} && (
 
    tokens=(
      'INTO : RelationTruncate'
      'INTO : RelationTruncate : 1'
      'INTO : RelationTruncate : 2'
      'INTO : RelationTruncate : 3'
      'INTO : RelationTruncate : 4'
      'ENTER'
    );
    
    # echo "build : $(pwd)"
    # make installcheck -sj$(nproc) -C contrib/postgres_fdw
    
    echo "installcheck : contrib/fasttrun ... "
    make installcheck -sj$(nproc) -C contrib/fasttrun
    log-token-pg
    
    # echo "installcheck : src/test/regress ... "
    # make -sj$(nproc) -C src/test/regress installcheck
    # log-token-pg
    
    # echo "installcheck : src/test/recovery ... "
    # make -sj$(nproc) -C src/test/recovery installcheck
    # log-token-pg
 
    # # Получаем выполнение тестов в несколько потоков, выводы об успехе делают микс.
    # echo "installcheck : src/test/* ... "
    # make -sj$(nproc) -C src/test/ installcheck

    # # Получаем выполнение тестов в один поток
    # echo "installcheck : src/test/* ... "
    # make -s -C src/test/ installcheck
  )
  #count-VALGRINDERROR
  coredumpctl --no-pager --since="25 minutes ago"
  cd ${home}
}
```

```bash
{
  echo "PGPRO-20015"
  {
    source ${notes}/bash/func-pg.sh
  } 
  {
    env-pg ~/issue/20015/ent
  
    tokens=(
      'INTO : RelationTruncate'
      'INTO : RelationTruncate : 1'
      'INTO : RelationTruncate : 2'
      'INTO : RelationTruncate : 3'
      'INTO : RelationTruncate : 4'
      'ENTER'
    );
    log-token-pg
    # stop-pg
  }
}

```


```text

	/*
	 * We need all segments to be opened before smgrtruncate call.
	 *
	 * Vanilla relies on smgrnblocks call, which is opening all the segments.
	 * But in EE we have tempbuffers optimization, which is caching *TEMP*
	 * relation's size for each fork. Thus, even after smgrnblocks call some
	 * segments may be still not be opened.
	 */
	elog(LOG, "smgrtruncate: START, md_num_open_segs[MAIN]=%d, old_blocks=%d, nblocks=%d",
			 reln->md_num_open_segs[MAIN_FORKNUM],
			 old_blocks[0],
			 nblocks);
	if (SmgrIsTemp(reln))
	{
		for (int i = 0; i < nforks; i++)
		{
			BlockNumber nsegments =
				(old_blocks[i] + RELSEG_SIZE - 1) / RELSEG_SIZE;
			elog(LOG, "smgrtruncate: fork=%d, nsegments=%d, md_num_open_segs=%d",
						 forks[i], nsegments, reln->md_num_open_segs[forks[i]]);
			if (reln->md_num_open_segs[forks[i]] < nsegments)
			{
				elog(LOG, "smgrtruncate: OPENING segments up to %d", nsegments - 1);
				smgropensegments(reln, forks[i], nsegments - 1);
			}
		}
	}
```


```text
$ lsof /home/jomikk/issue/20015/ent-master/build/install/data/base_temp/5/t1_16398
lsof: WARNING: can't stat() tracefs file system /sys/kernel/debug/tracing
      Output information may be incomplete.
COMMAND    PID   USER   FD   TYPE DEVICE SIZE/OFF      NODE NAME
postgres 21703 jomikk   68u   REG   0,53     8192 326784327 /home/jomikk/issue/20015/ent-master/build/install/data/base_temp/5/t1_16398

$ ls -l /proc/21703/fd | grep [b]ase_temp
lr-x------ Aug 13 08:06 26 -> master/build/install/data/base_temp/5
lrwx------ Aug 13 08:26 68 -> master/build/install/data/base_temp/5/t1_16398


```


```text
# Найти PID бэкенда, который будет выполнять TRUNCATE
SELECT pg_backend_pid();

# Запустить strace для этого PID
sudo strace -f -e trace=open,openat,unlink,unlinkat,ftruncate,close -p <PID> 2>&1 | tee ~/truncate.log

sudo strace -f -e trace=open,openat,unlink,unlinkat,ftruncate,close -p 21703 2>&1 | tee ~/truncate.log

# Выполнить TRUNCATE в другой сессии
TRUNCATE TABLE test;

```

как сделать такую ситуацию:
размер закэширован, smgrnblocks (функция, которая возвращает количество блоков) может не открыть все файлы на диске, 
а просто взять число из кэша. В результате, к моменту вызова smgrtruncate, 
PostgreSQL может не знать, 
сколько сегментов у таблицы на самом деле, и сколько из них нужно удалить.

```text
До правки: 

Вот тест, видим попытку удалить несуществующую t1_16460.2, причина: кэшированный размер
До INSERT таблица занимала 33 МБ → old_blocks = 1 сегмент, 
После INSERT размер вырос до 1.7 ГБ → 2 сегмента, 
но old_blocks в памяти всё ещё хранит старое значение (33 МБ)
smgrtruncate использует old_blocks для вычисления количества сегментов

Если old_blocks показывает 1 сегмент, а на диске их 2 → попытка удалить .2:

drop table if exists test;
create temp table if not exists test as select generate_series(1, 1000000) as id;

select f.line, pg_relation_size('test') as size from ls('test') as f;
/home/master/build/install/data,33038336
-rw------- 1 jomikk jomikk 33038336 Aug 13 15:05 /home/master/build/install/data/base_temp/5/t1_16460,33038336


insert into test select generate_series(1, 50000000);

select f.line from ls('test') as f;
-rw------- 1 jomikk jomikk 1073741824 Aug 13 15:07 /home/master/build/install/data/base_temp/5/t1_16460
-rw------- 1 jomikk jomikk  766967808 Aug 13 15:07 /home/master/build/install/data/base_temp/5/t1_16460.1
-rw------- 1 jomikk jomikk          0 Aug 13 15:06 /home/master/build/install/data/base_temp/5/t1_16460_fsm

$ strace -f -e trace=open,openat,unlink,unlinkat,ftruncate,close -p 46828 2>&1 | tee ~/truncate.log
openat(40, "t1_16474", O_RDWR|O_CREAT|O_EXCL|O_CLOEXEC, 0600) = 183
close(183)                              = 0
unlink("base_temp/5/t1_16460")          = 0
unlink("base_temp/5/t1_16460.cfm")      = -1 ENOENT (No such file or directory)
unlink("base_temp/5/t1_16460.1")        = 0
unlink("base_temp/5/t1_16460.1.cfm")    = -1 ENOENT (No such file or directory)
unlink("base_temp/5/t1_16460.2")        = -1 ENOENT (No such file or directory)
unlink("base_temp/5/t1_16460_fsm")      = 0
unlink("base_temp/5/t1_16460_fsm.1")    = -1 ENOENT (No such file or directory)
unlink("base_temp/5/t1_16460_vm")       = -1 ENOENT (No such file or directory)
unlink("base_temp/5/t1_16460_init")     = -1 ENOENT (No such file or directory)
unlink("base_temp/5/t1_16460_idx")      = -1 ENOENT (No such file or directory)




BlockNumber nsegments = (old_blocks[i] + RELSEG_SIZE - 1) / RELSEG_SIZE;
int         nsegments = (old_blocks[fork] + RELSEG_SIZE - 1) / RELSEG_SIZE;
```


## PGPRO-20270

```text
$ git show --no-patch --pretty=format:"%H" ent-18.4.1-release
2a1f89e263218857de2d163f08d02ba9c394d58d
```

#### Clean test

Отправка сообщений BF происходит через сокет UDP с использованием интерфейсов

```c++
/*
* Public interface to send page changed message to background freezer.
*/
void
bf_send_page_change(Relation relation, Buffer buffer)
{  
  ...
  _bf_send(HeapPageChangedFreezerMsgType, &msg, sizeof(bf_Msg));
  ...
}
```
Интерфейс применяется: heap_insert_ext, heap_update_ext, heap_delete, ...

```c++
/*
 * Public interface to inform background freezer about transaction finish.
 */
void
bf_send_transaction_finished(void)
{
  ...
  _bf_send(TransactionFinishedMsgType, &msg, sizeof(bf_MsgHdr));
  ...
}
```
Интерфейс применяется: finish_xact_command

При получении сообщения через UDP сокет в BF происходит выбор действия, в зависимости от типа 
сообщения - HeapPageChangedFreezerMsgType, TransactionFinishedMsgType

```c++
switch (msg->msg_hdr.m_type)
{
	case HeapPageChangedFreezerMsgType:
		if (msg->msg_hdr.m_size == sizeof(bf_Msg))
			_bf_addToPageCollection(&msg->pageDesc);
		break;

	case TransactionFinishedMsgType:
		if (msg->msg_hdr.m_size == sizeof(bf_MsgHdr))
			_bf_processCollectionsOfRelations();
		break;

	default:
		elog(LOG, "background freezer cannot process message with type %d",
			 (int) msg->msg_hdr.m_type);
		break;
}
```
Перед этим оператором можно разместить логер 
```c++
#ifdef TRACE_BGFREEZER
				if (msg->pageDesc.rd_id > 16000)
					ereport(LOG,
						errmsg("BgFreezerMain for i = %d, nmsgs = %d, xid %d, relfilenode %d, on block %d, relation %d (database %d), msg type = %d",
							   i, nmsgs,
							   msg->pageDesc.xid, 
							   msg->pageDesc.relInfo.rd_locator.relNumber, 
							   msg->pageDesc.blockNum, 
							   msg->pageDesc.rd_id, 
							   msg->pageDesc.relInfo.rd_locator.dbOid, 
							   (int)msg->msg_hdr.m_type)
							  );
#endif
```

Основные функции *background freezer*:
* функция \_bf_addToPageCollection выполняет поиск элемента отношения 
  в хэш-таблице pageCollections.rels_hashtable 
  и добавление страницы в очередь страниц найденного элемента.
* функция \_bf_processCollectionsOfRelations осуществляет очистку модифицированных страниц в памяти.

src/backend/postmaster/bgfreezer.c

```bash
# Main test
{
  export sandbox=~/test/20270
  export checkout=origin/20270-ent-master;
  # export checkout=origin/20270-ent-18.4.1-wip;
  export master=5432
  export slave=54321
  
  # -----------------------------------------------------------------------------
  # Function
  # -----------------------------------------------------------------------------
  kill-pg() {
    local port="${1:-5432}"
    local pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    echo "kill-pg ..."
    [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
  }
  env-pg() {
    export repo="${1:-~}";
    export build=${repo}/build;
    export install=${build}/install;
    export data=${install}/data;

    export log=${data}/postgresql.log;
    export conf=${data}/postgresql.conf;

    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    export home=$(pwd);
    mkdir -p ${repo};
  }
  git-pg() {
    # $1 - Switch branches or commits.
    # $2 - Options of the additional action
    # -------------------------------------------------------
    cd ${repo} && (
      hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
      hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
      echo "repo : $(pwd)"
      (ls -A . 1>/dev/null 2>&1) && (
        test -z "$(ls -A . )" && (
          git clone ${hub1} . || git clone ${hub2} .
        )
      )
      local opts=${2:-'-crf'}
      [[ "${opts}" =~ [cC] ]] && git clean -dfxq
      [[ "${opts}" =~ [rR] ]] && git reset --hard
      [[ "${opts}" =~ [fF] ]] && git fetch --all
      local checkout=${1:-"origin/master"}
      git rev-parse --verify "${checkout}" >/dev/null 2>&1 && (
        git checkout -f "${checkout}"
        git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        mkdir -p ${build}
      ) || echo "${checkout} is not verify"
    )
    cd ${home}
  }
  patch-pg() {
    local patch="${1:-/tmp/empty.patch}"
    test -d "${repo}" && (
      : >/tmp/empty.patch
      test -f "${patch}" && (
        git -C ${repo} apply --check --allow-empty "${patch}" && (
          git -C ${repo} apply --allow-empty "${patch}" && echo "git apply ${patch}"
        ) || exit 0
      )
    )
  }
  install-pg() {
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-D_GNU_SOURCE -DTRACE_BGFREEZER=1" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
         --prefix="${install}" \
         --with-pgport="${port}" \
         --enable-debug \
         --enable-cassert \
         --enable-tap-tests \
         --quiet
         # --enable-pgpro-tune \
         # --enable-injection-points \
      echo "install ..."
      make -sj$(nproc) install-world-bin
      # make -sj$(nproc) -C src/test/modules/injection_points install
    )
    cd ${home}
  }
  init-pg() {
    cd ${install} && ./bin/initdb -D ${data} -k 2> initdb.log
    cd ${home}
  }
  start-pg() {
    cd ${install} && ./bin/pg_ctl start -D ${data} -l ${log}
    cd ${home}
  }
  stop-pg() {
    cd ${install} && ./bin/pg_ctl stop -D ${data}
    cd ${home}
  }
  set-conf() {
    input="${1:-"error:off"}"
    IFS=':' read -r guc value <<< ${input}
    echo "Try set guc : ${guc} with value : ${value}"
    if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]]
    then
      echo "${guc} = ${value}" >> ${conf}
    else
      sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}
    fi
    echo "Check guc (by ${conf})"
    sed -n "/^#\?${guc}/{=;p}" ${conf}
  }
  psql-c() {
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -X -q -c "$2"
    cd ${home}
  }  
  psql-tAq() {   
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -t -A -q -c "$2"
    cd ${home}
  }
  sql_create() {
    echo "
      drop table if exists test cascade;
      create table test (id serial, value int not null)
        with (fillfactor = 70);
      create index test_val on test(value);
      create or replace function ls(rel text) returns table(line text) as
      \$\$
      begin
          create temp table if not exists ls_output (line text);
          execute format(
                  'copy ls_output from program ''pwd; ls -l ''%L''* '' with (format text, delimiter E''\b'', encoding ''utf-8'')',
                  (select current_setting('data_directory') || '/' || pg_relation_filepath(rel))
                  );
      
          return query select ls_output.line from ls_output;
          drop table ls_output;
      end
      \$\$
      language plpgsql;
    "
  }
  sql_insert() {
    echo "
      insert into test (value)
      select (10000 * random())::int
        from generate_series(1, 500000) as g;"
  }
  sql_update() {
    echo "
      update test
         set value = (10000 * random())::int
       where value < (5000 * random())::int;"
  }
  sql_test() {
    echo "
      insert into test (value) select 1 from generate_series(1, 5000) as g;
      update test set value = 2 where id < 5000;"
  }
  for func in kill-pg env-pg git-pg patch-pg install-pg \
              start-pg stop-pg set-conf psql-c psql-tAq\
              sql_create sql_insert sql_update; do
    export -f "${func}"
  done

  # -----------------------------------------------------------------------------
  # Create
  # -----------------------------------------------------------------------------
  token_time=$(date +%s.%6N)
  killall postgres
  {
    echo "Master, Create."
    # -------------------------------------------------------
    kill-pg ${master}
    env-pg ${sandbox}/master
    git-pg ${checkout}
    # patch-pg ${notes}/patch/task/20270-v-injec-1.patch
    # patch-pg ${notes}/patch/task/20270-v-log-2.patch
    # patch-pg ${notes}/patch/task/20270-v-fiv-2.patch
    install-pg ${master}
    init-pg
    set-conf "log_line_prefix:'%m [%p] XID:[(%x)] VTXID:%v '"
    set-conf "log_min_messages:debug5"
    set-conf "log_min_error_statement:debug5"
    set-conf "log_statement:'all'"
    set-conf "log_connections:on"
    set-conf "log_disconnections:on"
    set-conf "log_lock_waits:on"
    set-conf "log_lock_failures:on"
    set-conf "wal_compression:on"
    set-conf "log_replication_commands:on"
    # set-conf "ignore_invalid_pages:on"
    # set-conf "autovacuum:off"
    set-conf "enable_background_freezer:on"
    set-conf "bgfreezer_log:1"
    set-conf "bgfreezer_pages_per_rel_to_clean:0"
    start-pg
    psql-c ${master} "
      create role replicator with login replication;
      show data_directory;
      select version();
      show pgpro_build;"
  }
  {
    echo "Slave #1, Create"
    # -------------------------------------------------------
    kill-pg ${slave}
    env-pg ${sandbox}/slave1
    git-pg ${checkout}
    # patch-pg ${notes}/patch/task/20270-v-fiv-2.patch
    install-pg ${slave}
    init-pg
    rm -rf ${data}/*
    ${install}/bin/pg_basebackup \
      --host=localhost \
      --port=${master} \
      --username=replicator \
      --pgdata="${data}" \
      --format=plain \
      --wal-method=stream \
      --write-recovery-conf \
      --create-slot \
      --slot=slave1 \
      --progress \
      --verbose
    start-pg
    psql-c ${slave} "
      show pgpro_build;
      show data_directory;  
      select pg_is_in_recovery();"
  }
  {
    echo "Master, Check Replication"
    # -------------------------------------------------------
    env-pg ${sandbox}/master
    psql-c ${master} "select application_name, sync_state, state FROM pg_stat_replication;"
    echo "[Elapsed Create, sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)."
    echo
    echo "Need to run <inotifywait>, if necessary you have 15 seconds."
    sleep 20
  }
  # -----------------------------------------------------------------------------
  # Test
  # -----------------------------------------------------------------------------
  {
    echo "Slave #1, Setup."
    # -------------------------------------------------------
    env-pg ${sandbox}/slave1
    psql-c ${master} "$(sql_create)"
  }
  {
    echo "Slave #1, PgBench."
    # -------------------------------------------------------  
    env-pg ${sandbox}/slave1
   
    ${install}/bin/pgbench \
      -p ${master} \
      -d postgres \
      -n \
      -c 1 \
      -j 1 \
      -T 84600 \
      --max-tries=5 \
      -f <(echo "$(sql_insert)") \
      -f <(echo "$(sql_update)") &
    echo "$!" > /tmp/pgbench.pid
    # ${install}/bin/pgbench \
    #   -p ${master} \
    #   -d postgres \
    #   -n \
    #   -c 12 \
    #   -j 4 \
    #   -T 84600 \
    #   --max-tries=5 \
    #   -f <(echo "$(sql_insert)") \
    #   -f <(echo "$(sql_update)") &
    # echo "$!" > /tmp/pgbench.pid
  }
  {
    echo "Slave #1, Count and Truncate."
    # -------------------------------------------------------  
    env-pg ${sandbox}/slave1
    rm -f ~/test.stop
    token_time=$(date +%s.%6N)
    while true; do
      if [ -f ~/test.stop ] || grep -q "PANIC:" ${log} 1>/dev/null 2>&1; then
        [ -f /tmp/pgbench.pid ] && kill -9 "$(cat /tmp/pgbench.pid)" 1>/dev/null 2>&1
        [ -f /tmp/pgbench2.pid ] && kill -9 "$(cat /tmp/pgbench2.pid)" 1>/dev/null 2>&1
        rm -f ~/test.stop /tmp/pgbench.pid /tmp/pgbench2.pid
        echo
        if grep -q "PANIC:" "${log}" 2>/dev/null; then
          echo "[Result]: PANIC : $(grep -n "PANIC:" "${log}" | head -1)"
        else
          echo "[Result]: Ok"
        fi
        echo "[Elapsed Test, sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)."
        echo
        break
      fi
      count=$(psql-tAq ${master} "select count(*) from test;" | tr -d ' ')
      echo "$(date +'%Y-%m-%d %H:%M:%S.%3N'), count test : ${count}" 
      [ ${count} -gt 3000000 ] && (
        # psql-c ${master} "set lock_timeout = '60s';truncate test;" && echo "truncate table test;" || echo "$(date -Is) truncate failed"
        # v1
        psql-c ${master} "select pg_backend_pid(); select oid, relfilenode from pg_class where relname = 'test'; truncate test;" \
          && echo "$(date +'%Y-%m-%d %H:%M:%S.%3N'), truncate test;" || echo "$(date +'%Y-%m-%d %H:%M:%S.%3N') ERROR - truncate test"
        psql-c ${master} "vacuum;"
        # psql-c ${master} "select pg_backend_pid(); select f.line from ls('test') as f; truncate test;" && echo "$(date), truncate test;" || echo "$(date -Is) truncate failed"
        # v2
        # psql-c ${master} "select pg_backend_pid(); copy (select pg_backend_pid()) to program 'cat > /tmp/trunc.pid' with (format text); select pg_sleep(5); select f.line from ls('test') as f;truncate test;" && echo "$(date), truncate test;" || echo "$(date -Is) truncate failed" &
        # bash_pid=$!;
        # while [ ! -f /tmp/trunc.pid ]; do
        #   sleep 0.5
        # done
        # sudo strace -tt -T -f -e trace=open,openat,unlink,unlinkat,ftruncate,close -p "$(cat /tmp/trunc.pid | tr -d ' ')" 2>&1 | tee ~/truncate.log &
        # strace_pid=$!
        # wait ${bash_pid};
        # [ -f /tmp/trunc.pid ] && kill -9 "${strace_pid}" 1>/dev/null 2>&1
        # rm -f /tmp/trunc.pid
      )
      sleep 5
    done
  }
  {
    echo "Slave #1, Stop."
    # -------------------------------------------------------  
    env-pg ${sandbox}/slave1
    stop-pg
  
    echo "Master, Stop."
    # -------------------------------------------------------  
    env-pg ${sandbox}/master
    stop-pg
  }
}

```

```markdown

#### Настройка временного окна для sudo (timestamp_timeout)

Чтобы `sudo` не запрашивал пароль повторно в рамках одной сессии,
нужно настроить **время кэширования пароля**.

Поведение `sudo` по умолчанию хранит введенный пароль в кэше в течение **5 минут**. 
Это время можно изменить, отредактировав файл `/etc/sudoers` с помощью команды `visudo`.

1.  Открыть файл для редактирования `sudo visudo`

2.  Найти строку, начинающуюся с `Defaults env_reset`, изменить или добавить параметр `timestamp_timeout`,
    Например, чтобы увеличить время до **15 минут** `Defaults env_reset, timestamp_timeout=15`.
    Значение указывается в минутах. Сохранить изменения.

Специальные значения:

- **`timestamp_timeout=0`**: Пароль будет запрашиваться при каждом выполнении `sudo`.
- **`timestamp_timeout=-1`**: Время кэширования никогда не истекает до перезагрузки системы.

Важно: связь с терминальной сессией:

В современных системах параметр `tty_tickets` включен по умолчанию. Это означает,
что **каждое окно терминала или вкладка имеют свой собственный кэш пароля**. 
Настройка `timestamp_timeout` будет применяться к каждой отдельной сессии, 
и ввод пароля в одном окне не даст вам прав в другом.
```

```bash
{
  ss -xlp | grep .s.PGSQL.
  ps aux | grep -E "[b]ackground freezer"
  coredumpctl --no-pager --since="25 minutes ago"
}
```

```bash
pglog=/home/jomikk/test/20270/master/build/install/data/postgresql.log
sed -n '446989,448397{/tuples deleted/{=;p}}' ${pglog} > ~/test/20270/upload/tuples_deleted.log
sed -n '657612,659180{/tuples deleted/{=;p}}' ${pglog} >> ~/test/20270/upload/tuples_deleted.log
```

```bash
log=~/test/20270/master/build/install/data/postgresql.log
tuples=~/test/20270/upload/tuples_deleted.log

:> ${tuples}
mapfile -t pid_lines < <(grep "truncate test" "${log}")
if [ ${#pid_lines[@]} -gt 0 ]; then
  pids=()
  for line in "${pid_lines[@]}"; do
    #echo "$line"
    pid=$(echo "$line" | grep -o '\[[0-9]*\]' | grep -o '[0-9]*')
    if [ -n "$pid" ]; then
        pids+=("$pid")
    fi
  done
  # 'pids' is multiset, make the set
  pids=($(printf '%s\n' "${pids[@]}" | sort -u))
  if [ ${#pids[@]} -gt 0 ]; then
    for pid in "${pids[@]}"; do
      echo "Action - PID: $pid"
      # without 'head -1' output multilines
      conn_line=$(sed -n "/\[$pid\].*connection/=" "$log" | head -1)
      disconn_line=$(sed -n "/\[$pid\].*disconnection/=" "$log" | head -1)
    
      if [ -z "$conn_line" ] || [ -z "$disconn_line" ]; then
        echo "Not found connection or disconnection for PID : $pid"
        continue
      fi
    
      echo "  Connection on line: $conn_line"
      echo "  Disconnection on line: $disconn_line"
    
      if [ "$conn_line" -lt "$disconn_line" ]; then
        start=$conn_line
        end=$disconn_line
      else
        start=$disconn_line
        end=$conn_line
      fi
      
      patterns="_bf_processCollectionsOfRelations \[CANNOT LOCK\]|_bf_processCollectionsOfRelations \[NEED LOCK\] on|_bf_cleanupPage xid|truncate|tuples deleted|96567"

      sed -n "${start},${end}p" "$log" | grep -n -E "${patterns}" | while IFS=: read n content; do
        actual=$((start + n - 1))
        echo "[$pid] $actual: $content" >> ${tuples}
      done
    
      echo "---"
    done
  else
    echo "Sessions is not found."
  fi
else
  echo "Statement 'truncate test' not found."
fi
```

```bash
# Observer kernel operations on files in a specified directory
# --timefmt - required and is not empty
inotifywait -m -e create -e delete -e move \
  --format '%T %w %f %e' \
  --timefmt ":" \
  ~/test/20270/master/build/install/data/base/5/ | ts '[%Y-%m-%d %H:%M:%.S]'
```

```bash
inotifywait -m -e create -e delete -e move \
  --format '%T %w %f %e' \
  --timefmt ":" \
  ~/test/20270/slave1/build/install/data/base/5/ | ts '[%Y-%m-%d %H:%M:%.S]'
```


```bash
ps ax -o pid,cmd | grep  "[b]ackground freezer"
```
```bash
ps ax -o pid,cmd | grep  "[b]ackground freezer" | sed 's/^ *\([0-9]*\).*/\1/' | xargs -I {} sh -c 'echo "PID: {}"; ls -l /proc/{}/fd/'
```
```bash
ps ax -o pid,cmd | grep  "[b]ackground freezer" | sed 's/^ *\([0-9]*\).*/\1/' | xargs -I {} sh -c 'echo "PID: {}"; cat /proc/{}/status'
```
```bash
ps ax -o pid,cmd | grep  "[b]ackground freezer" | sed 's/^ *\([0-9]*\).*/\1/' | xargs -I {} sh -c 'echo "PID: {}"; cat /proc/{}/status | grep -E "VmRSS|VmSize|VmPeak"'
```

```bash
ps ax -o pid,cmd | grep  "[b]ackground freezer" | sed 's/^ *\([0-9]*\).*/\1/' | xargs -I {} sh -c 'echo "PID: {}"; cat /proc/{}/status | grep -E "VmRSS|VmSize|VmPeak"' | awk -v date=$(date +%s) '{print date","$1","$2","$3}' 
```

```bash
# Сбор данных в CSV для построения графиков
:> ~/freezer_mem.csv
while true; do
    ps -o rss,vsz,pcpu -p $(pgrep -f "background freezer") --no-headers \
        | awk -v date=$(date +%s) '{print date","$1","$2","$3}' >> ~/freezer_mem.csv
    sleep 10
done
```

```bash
ps ax -o pid,cmd | \
grep  "[b]ackground freezer" | \
sed 's/^ *\([0-9]*\).*/\1/' | \
xargs -I {} sh -c 'echo "PID: {}"; sudo lsof -p {} | grep [U]DP'
```

```bash
# Кто пишет в UDP порт холодильника
# -------------------------------------------------------------------------------------------------
bf_pid=$(ps ax -o pid,cmd | grep  "[b]ackground freezer" | sed 's/^ *\([0-9]*\).*/\1/')
echo "PID: ${bf_pid}"
sudo lsof -p ${bf_pid} | grep [U]DP
udp=$(sudo lsof -p ${bf_pid} | grep [U]DP | grep -o ":[0-9]*->" | sed "s/->//")
echo "UDP: ${udp}"
pids=($(sudo lsof -i "${udp}" 2>/dev/null | awk 'NR>1 {print $2}' | sort -u))

# Трассировка всех процессов, пишущих в этот UDP порт (кроме самого BgFreezer)
:> /tmp/strace.pid
:> ~/strace-udp.log
for pid in "${pids[@]}"; do
 echo "=== Checking PID: ${pid} ==="
 sudo strace -s 65536 -e trace=sendto -p ${pid} 2>&1 | ts "%Y-%m-%d %H:%M:%.S [${pid}]" >> ~/strace-udp.log &
 strace_pid=$!
 echo "${strace_pid}" >> /tmp/strace.pid
done

# sudo lsof -i "${udp}"
```

```bash
[ -f /tmp/strace.pid ] && kill -9 $(cat /tmp/strace.pid) 2>/dev/null
cat /tmp/strace.pid
```


```bash

ps ax -o pid,cmd | grep  "[b]ackground freezer"

# pid bf
sudo lsof -p 412431 | grep [U]DP

# port udp
sudo lsof -i :59811

for pid in 412423 412424 412425 412427 412428 412429 412430 412432 412433 423732 423916 423917 423918 423919 423922 423925 423926 423927 423928 423929 423931 423933; do
    echo "=== Checking PID: $pid ==="
    sudo strace -e trace=sendto -p $pid 2>&1 | head -5 &
done


# 2. Найти все сокеты этого процесса
sudo lsof -p 412431 | grep sock

# 3. Найти процессы, которые пишут в этот сокет
sudo ss -tulpn | grep "$(sudo lsof -p 378044 -a -d 4-20 -F n | grep -o '[0-9]*')"

# 4. Или найти все процессы, подключенные к BgFreezer
sudo netstat -anp | grep "$(sudo lsof -p 378044 | grep UNIX | awk '{print $8}')"

# Найти все процессы PostgreSQL, которые не BgFreezer
ps aux | grep postgres | grep -v "BgFreezer" | grep -v "grep"

# Посмотреть их активность
for pid in $(pgrep -f "postgres"); do
    echo "=== PID: $pid ==="
    ps -p $pid -o comm=,pid=,ppid=,args=
done

# Отследить, кто отправляет сообщения в сокет
sudo strace -f -e trace=sendto,sendmsg,writev -p $(pgrep -f "BgFreezer" | head -1) 2>&1 | head -100
```



```bash
prefix=ex-panic-090dc698b1c
dat=~/test/20270/upload
log=~/test/20270/master/build/install/data/postgresql.log
# cp ${dat}/tuples_deleted.log ${dat}/${prefix}-tuples_deleted.log 
cp ~/test/20270/master/build/install/data/postgresql.log ${dat}/${prefix}-master-postgresql.log
cp ~/test/20270/master/build/install/data/postgresql.conf ${dat}/${prefix}-master-postgresql.conf
cp ~/test/20270/slave1/build/install/data/postgresql.log ${dat}/${prefix}-slave1-postgresql.log
```

```bash
# 1. Очистить кеш
ccache --clear

# 2. Проверить статистику (должна быть пустая)
ccache -s

# 3. После можно собрать PostgreSQL
make clean && make -j$(nproc)

# 4. Посмотреть статистику после сборки
ccache -s


# Очистить кеш и сбросить статистику
ccache --clear --zero-stats
# или
ccache -C -z


1 - +ERROR:  out of shared memory
2 - ok
3 - +ERROR:  out of shared memory
4 - ok
5 - ok
6 - ok
7 - ok
8 - ok
9 - https://jira.postgrespro.ru/browse/PGPRO-20502

check : src/test/recovery ... t/027_stream_regress.pl
# +++ tap check in src/test/recovery +++
t/027_stream_regress.pl .. ok    
All tests successful.
Files=1, Tests=11, 58 wallclock secs ( 0.01 usr  0.01 sys +  2.92 cusr  3.69 csys =  6.63 CPU)
Result: PASS
# +++ tap check in src/test/recovery +++
t/027_stream_regress.pl .. 2/? # WAIT FOR LSN returned 'timeout'
# pg_stat_replication on upstream:
# 570498|10|jomikk|standby_1|||-1|2026-09-01 11:28:08.839226+03||streaming|0/2FCCE3A0|0/2FCCE3A0|0/2FCCE3A0|0/06F1E6C8|00:00:00.000155|00:00:00.000156|00:03:33.501514|0|async|2026-09-01 11:31:50.234971+03
# die: WAIT FOR LSN 'standby_replay' to '0/2D64EE48' returned 'timeout' at t/027_stream_regress.pl line 97.
# Looks like your test exited with 29 just after 4.
t/027_stream_regress.pl .. Dubious, test returned 29 (wstat 7424, 0x1d00)
All 4 subtests passed 

Test Summary Report
-------------------
t/027_stream_regress.pl (Wstat: 7424 (exited 29) Tests: 4 Failed: 0)
  Non-zero exit status: 29
Files=1, Tests=4, 229 wallclock secs ( 0.01 usr  0.00 sys +  2.41 cusr  3.06 csys =  5.48 CPU)
Result: FAIL

10 - ok


1 -  ok
2 -  ok
3 -  out of shared memory
4 -  out of shared memory
5 -  ok
6 -  ok
7 -  ok
8 -  https://jira.postgrespro.ru/browse/PGPRO-20502
9 -  ok
10 - ok
11 - ok
12 - ok
13 - ok
14 - ok
15 - ok
16 - ok
17 - ok
18 - ok
19 - ok
20 - ok


```

```bash
# Main test, loop, installcheck
# До коммита 090dc698b1cfdb62d5a6473174dc9578a7ae87a0 падение на origin/20270-ent-18.4.1-wip, 
# например на 8321a665910ce4a2cbfd839332c905d69cbf20c6 или 7d687b737ff72887d18ffcf189e3a85b8737253c
{
  export sandbox=~/test/20270
  # export checkout=origin/ent-master;
  # export checkout=8321a665910ce4a2cbfd839332c905d69cbf20c6;
  # export checkout=7d687b737ff72887d18ffcf189e3a85b8737253c; 
  # export checkout=origin/20270-ent-18.4.1-wip;
  # export checkout=origin/20270-ent-18.6;
  export checkout=origin/20270-ent-master;
  export master=5432
  export slave=54321
  
  # -----------------------------------------------------------------------------
  # Function
  # -----------------------------------------------------------------------------
  kill-pg() {
    local port="${1:-5432}"
    local pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    echo "kill-pg ..."
    [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
  }
  env-pg() {
    export repo="${1:-~}";
    export build=${repo}/build;
    export install=${build}/install;
    export data=${install}/data;

    export log=${data}/postgresql.log;
    export conf=${data}/postgresql.conf;

    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    export home=$(pwd);
    mkdir -p ${repo};
  }
  git-pg() {
    # $1 - Switch branches or commits.
    # $2 - Options of the additional action
    # -------------------------------------------------------
    cd ${repo} && (
      hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
      hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
      echo "repo : $(pwd)"
      (ls -A . 1>/dev/null 2>&1) && (
        test -z "$(ls -A . )" && (
          git clone ${hub1} . || git clone ${hub2} .
        )
      )
      local opts=${2:-'-crf'}
      [[ "${opts}" =~ [cC] ]] && git clean -dfxq
      [[ "${opts}" =~ [rR] ]] && git reset --hard
      [[ "${opts}" =~ [fF] ]] && git fetch --all
      local checkout=${1:-"origin/master"}
      git rev-parse --verify "${checkout}" >/dev/null 2>&1 && (
        git checkout -f "${checkout}"
        git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        mkdir -p ${build}
      ) || echo "${checkout} is not verify"
    )
    cd ${home}
  }
  patch-pg() {
    local patch="${1:-/tmp/empty.patch}"
    test -d "${repo}" && (
      : >/tmp/empty.patch
      test -f "${patch}" && (
        git -C ${repo} apply --check --allow-empty "${patch}" && (
          git -C ${repo} apply --allow-empty "${patch}" && echo "git apply ${patch}"
        ) || exit 0
      )
    )
  }
  install-pg() {
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-D_GNU_SOURCE -DTRACE_BGFREEZER=1" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
         --prefix="${install}" \
         --with-pgport="${port}" \
         --enable-debug \
         --enable-cassert \
         --enable-tap-tests \
         --quiet
         # --enable-pgpro-tune --enable-svt5 \
         # --enable-injection-points \
      echo "install ..."
      make -sj$(nproc) install-world-bin
      # make -sj$(nproc) install
    )
    cd ${home}
  }
  install-pg-O2() {
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O2 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-D_GNU_SOURCE -DTRACE_BGFREEZER=1 -D_FORTIFY_SOURCE=3" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
         --prefix="${install}" \
         --with-pgport="${port}" \
         --enable-svt5 --enable-injection-points --enable-crash-info --enable-cassert --enable-debug --enable-tap-tests --disable-cassert --enable-pgpro-tune \
         --quiet
      echo "install ..."
      make -sj$(nproc) install-world-bin
    )
    cd ${home}
  }
  init-pg() {
    cd ${install} && ./bin/initdb -D ${data} -k 2> initdb.log
    cd ${home}
  }
  start-pg() {
    cd ${install} && ./bin/pg_ctl start -D ${data} -l ${log}
    cd ${home}
  }
  stop-pg() {
    cd ${install} && ./bin/pg_ctl stop -D ${data}
    cd ${home}
  }
  set-conf() {
    input="${1:-"error:off"}"
    IFS=':' read -r guc value <<< ${input}
    echo "Try set guc : ${guc} with value : ${value}"
    if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]]
    then
      echo "${guc} = ${value}" >> ${conf}
    else
      sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}
    fi
    echo "Check guc (by ${conf})"
    sed -n "/^#\?${guc}/{=;p}" ${conf}
  }
  psql-c() {
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -X -q -c "$2"
    cd ${home}
  }  
  psql-tAq() {   
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -t -A -q -c "$2"
    cd ${home}
  }

  for func in kill-pg env-pg git-pg patch-pg install-pg install-pg-O2 \
              start-pg stop-pg set-conf psql-c psql-tAq; do
    export -f "${func}"
  done
  
ccache --clear --zero-stats
wait
ccache -s | tee -a ~/test.output

for item in $(seq 20); do
  echo "# ============================================================ #"
  echo "Test item : ${item}, [$(date +'%Y-%m-%d %H:%M:%S.%3N')]" | tee -a ~/test.output
  
  # -----------------------------------------------------------------------------
  # Create
  # -----------------------------------------------------------------------------
  token_time=$(date +%s.%6N)
  killall postgres
  {
    echo "Master, Create."
    # -------------------------------------------------------
    kill-pg ${master}
    env-pg ${sandbox}/master
    git-pg ${checkout}
    git --no-pager -C ${repo} log -n 1 --date=iso --pretty=format:"${gitmsg}" | tee -a ~/test.output
    patch-pg ${notes}/patch/task/20270-v-shared-assert-1.patch
    # install-pg ${master}
    install-pg-O2 ${master}
    init-pg
    set-conf "log_line_prefix:'%m [%p] XID:[(%x)] VTXID:%v '"
    set-conf "log_min_messages:debug5"
    set-conf "log_min_error_statement:debug5"
    set-conf "log_statement:'all'"
    set-conf "log_connections:on"
    set-conf "log_disconnections:on"
    set-conf "log_lock_waits:on"
    set-conf "log_lock_failures:on"
    set-conf "wal_compression:on"
    set-conf "log_replication_commands:on"
    # set-conf "ignore_invalid_pages:on"
    set-conf "autovacuum:off"
    set-conf "enable_background_freezer:on"
    set-conf "bgfreezer_log:1"
    set-conf "bgfreezer_pages_per_rel_to_clean:0"
    start-pg
    psql-c ${master} "
      create role replicator with login replication;
      show data_directory;
      select version();
      show pgpro_build;"
  }
  {
    echo "Slave #1, Create"
    # -------------------------------------------------------
    kill-pg ${slave}
    env-pg ${sandbox}/slave1
    git-pg ${checkout}
    # install-pg ${slave}
    install-pg-O2 ${slave}
    init-pg
    rm -rf ${data}/*
    ${install}/bin/pg_basebackup \
      --host=localhost \
      --port=${master} \
      --username=replicator \
      --pgdata="${data}" \
      --format=plain \
      --wal-method=stream \
      --write-recovery-conf \
      --create-slot \
      --slot=slave1 \
      --progress \
      --verbose
    start-pg
    psql-c ${slave} "
      show pgpro_build;
      show data_directory;  
      select pg_is_in_recovery();"
  }
  {
    echo "Master, Check Replication"
    # -------------------------------------------------------
    env-pg ${sandbox}/master
    psql-c ${master} "select application_name, sync_state, state FROM pg_stat_replication;"
    echo "[Elapsed Create, sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)." | tee -a ~/test.output
    echo
  }
  # -----------------------------------------------------------------------------
  # Test
  # -----------------------------------------------------------------------------
  {
    echo "Slave #1, Setup."
    # -------------------------------------------------------
    env-pg ${sandbox}/master
    
    token_time=$(date +%s.%6N)
    cd ${build} && (
      # Выполнение тестов в несколько потоков, выводы делает микс.
      # echo "installcheck : src/test/* ... "
      # make -sj$(nproc) -C src/test/ installcheck
      
      # echo "check : src/test/* ... "
      # make -sj$(nproc) -C src/test/ check 
      # make -s -C src/test/ check 
      # make -s check
      # echo "check : src/test/recovery ... "
      # make -s -C src/test/recovery check
      
      for item2 in $(seq 1); do
        # echo "Item : ${item2}, [$(date +'%Y-%m-%d %H:%M:%S.%3N')], check : src/test/recovery ... t/027_stream_regress.pl" | tee -a ~/test.output
        make -s -C src/test/recovery check PROVE_TESTS="t/027_stream_regress.pl" 2>&1 | tee -a ~/test.output
      done
    )
    cd ${home} 
    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    {
      ccache -s
      echo
      echo "[Elapsed Test, sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)."
      coredumpctl --no-pager --since="${since_time}" --until="now"
      echo
    } | tee -a ~/test.output
  }

  {
    echo "Slave #1, Stop."
    # -------------------------------------------------------
    env-pg ${sandbox}/slave1
    stop-pg
  
    echo "Master, Stop."
    # -------------------------------------------------------  
    env-pg ${sandbox}/master
    stop-pg
    
    upload=~/test/20270/upload
    prefix_copy="${item}-$(date +%s)"
    cp ${sandbox}/master/build/install/data/postgresql.conf ${upload}/test-${prefix_copy}-master-postgresql.conf
    cp ${sandbox}/master/build/install/data/postgresql.log ${upload}/test-${prefix_copy}-master-postgresql.log
    wait
    cp ${sandbox}/slave1/build/install/data/postgresql.log ${upload}/test-${prefix_copy}-slave1-postgresql.log
    wait
  }
done
}
```
```bash
{
  ss -xlp | grep .s.PGSQL.
  ps aux | grep -E "[b]ackground freezer"
  coredumpctl --no-pager --since="25 minutes ago"
  # coredumpctl --no-pager --since=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S') --until="now"
  ps ax -o pid,cmd | grep  "[b]ackground freezer" | sed 's/^ *\([0-9]*\).*/\1/' | xargs -I {} sh -c 'echo "PID: {}"; cat /proc/{}/status | grep -E "VmRSS|VmSize|VmPeak"'
}
```


```bash
# Test, without replication, loop 027_stream_regress.pl
{
  export sandbox=~/test/20270
  # export checkout=origin/ent-master;
  # export checkout=8321a665910ce4a2cbfd839332c905d69cbf20c6;
  # export checkout=7d687b737ff72887d18ffcf189e3a85b8737253c; 
  # export checkout=origin/20270-ent-18.4.1-wip;
  # export checkout=origin/20270-ent-18.6;
  export checkout=origin/20270-ent-master;
  export master=5432
  export slave=54321
  
  # -----------------------------------------------------------------------------
  # Function
  # -----------------------------------------------------------------------------
  kill-pg() {
    local port="${1:-5432}"
    local pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    echo "kill-pg ..."
    [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
  }
  env-pg() {
    export repo="${1:-~}";
    export build=${repo}/build;
    export install=${build}/install;
    export data=${install}/data;

    export log=${data}/postgresql.log;
    export conf=${data}/postgresql.conf;

    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    export home=$(pwd);
    mkdir -p ${repo};
  }
  git-pg() {
    # $1 - Switch branches or commits.
    # $2 - Options of the additional action
    # -------------------------------------------------------
    cd ${repo} && (
      hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
      hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
      echo "repo : $(pwd)"
      (ls -A . 1>/dev/null 2>&1) && (
        test -z "$(ls -A . )" && (
          git clone ${hub1} . || git clone ${hub2} .
        )
      )
      local opts=${2:-'-crf'}
      [[ "${opts}" =~ [cC] ]] && git clean -dfxq
      [[ "${opts}" =~ [rR] ]] && git reset --hard
      [[ "${opts}" =~ [fF] ]] && git fetch --all
      local checkout=${1:-"origin/master"}
      git rev-parse --verify "${checkout}" >/dev/null 2>&1 && (
        git checkout -f "${checkout}"
        git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        mkdir -p ${build}
      ) || echo "${checkout} is not verify"
    )
    cd ${home}
  }
  patch-pg() {
    local patch="${1:-/tmp/empty.patch}"
    test -d "${repo}" && (
      : >/tmp/empty.patch
      test -f "${patch}" && (
        git -C ${repo} apply --check --allow-empty "${patch}" && (
          git -C ${repo} apply --allow-empty "${patch}" && echo "git apply ${patch}"
        ) || exit 0
      )
    )
  }
  install-pg() {
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-D_GNU_SOURCE -DTRACE_BGFREEZER=1" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
         --prefix="${install}" \
         --with-pgport="${port}" \
         --enable-debug \
         --enable-cassert \
         --enable-tap-tests \
         --enable-pgpro-tune \
         --quiet
         # --enable-pgpro-tune --enable-svt5 \
         # --enable-injection-points \
      echo "install ..."
      make -sj$(nproc) install-world-bin
      # make -sj$(nproc) install
    )
    cd ${home}
  }
  install-pg-O2() {
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O2 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-D_GNU_SOURCE -DTRACE_BGFREEZER=1 -D_FORTIFY_SOURCE=3" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
         --prefix="${install}" \
         --with-pgport="${port}" \
         --enable-svt5 --enable-injection-points --enable-crash-info --enable-cassert --enable-debug --enable-tap-tests --enable-pgpro-tune \
         --quiet
      echo "install ..."
      make -sj$(nproc) install-world-bin
    )
    cd ${home}
  }
  init-pg() {
    cd ${install} && ./bin/initdb -D ${data} -k 2> initdb.log
    cd ${home}
  }
  start-pg() {
    cd ${install} && ./bin/pg_ctl start -D ${data} -l ${log}
    cd ${home}
  }
  stop-pg() {
    cd ${install} && ./bin/pg_ctl stop -D ${data}
    cd ${home}
  }
  set-conf() {
    input="${1:-"error:off"}"
    IFS=':' read -r guc value <<< ${input}
    echo "Try set guc : ${guc} with value : ${value}"
    if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]]
    then
      echo "${guc} = ${value}" >> ${conf}
    else
      sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}
    fi
    echo "Check guc (by ${conf})"
    sed -n "/^#\?${guc}/{=;p}" ${conf}
  }
  psql-c() {
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -X -q -c "$2"
    cd ${home}
  }
  psql-tAq() {   
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -t -A -q -c "$2"
    cd ${home}
  }

  for func in kill-pg env-pg git-pg patch-pg install-pg install-pg-O2 \
              start-pg stop-pg set-conf psql-c psql-tAq; do
    export -f "${func}"
  done
  
  ccache --clear --zero-stats
  wait
  ccache -s | tee -a ~/test.output

  # if rebuilding is required
  for item in $(seq 1); do
    echo "# ============================================================ #"
    echo "Test item : ${item}, [$(date +'%Y-%m-%d %H:%M:%S.%3N')]" | tee -a ~/test.output
  
    # -----------------------------------------------------------------------------
    # Create
    # -----------------------------------------------------------------------------
    token_time=$(date +%s.%6N)
    killall postgres
    {
      echo "Master, Create."
      # -------------------------------------------------------
      kill-pg ${master}
      env-pg ${sandbox}/master
      git-pg ${checkout}
      git --no-pager -C ${repo} log -n 1 --date=iso --pretty=format:"${gitmsg}" | tee -a ~/test.output
      # patch-pg ${notes}/patch/task/20270-v-shared-assert-2.patch
      install-pg ${master}
      # install-pg-O2 ${master}
      init-pg
      set-conf "log_line_prefix:'%m [%p] XID:[(%x)] VTXID:%v '"
      set-conf "log_min_messages:debug5"
      set-conf "log_min_error_statement:debug5"
      set-conf "log_statement:'all'"
      set-conf "log_connections:on"
      set-conf "log_disconnections:on"
      set-conf "log_lock_waits:on"
      set-conf "log_lock_failures:on"
      set-conf "wal_compression:on"
      set-conf "log_replication_commands:on"
      # set-conf "ignore_invalid_pages:on"
      set-conf "autovacuum:off"
      set-conf "enable_background_freezer:on"
      set-conf "bgfreezer_log:1"
      set-conf "bgfreezer_pages_per_rel_to_clean:0"
      start-pg
    }  
    {
      echo "Master"
      # -------------------------------------------------------
      env-pg ${sandbox}/master
      echo "[Elapsed Create, sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)." | tee -a ~/test.output
      echo
    }
    # -----------------------------------------------------------------------------
    # Test
    # -----------------------------------------------------------------------------
    {
      echo "Master, installcheck."
      # -------------------------------------------------------
      env-pg ${sandbox}/master
      
      # if repeating of test is required
      for item2 in $(seq 100); do
        {
          echo "Item : ${item2}, [$(date +'%Y-%m-%d %H:%M:%S.%3N')], installcheck : t/027_stream_regress.pl"
          
          token_time=$(date +%s.%6N)
          make -s -C ${build}/src/test/recovery installcheck PROVE_TESTS="t/027_stream_regress.pl" PG_TEST_NOCLEAN=1 2>&1
          echo
          # ccache -s
          echo "[Elapsed Test, sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)."
          echo
          since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
          coredumpctl --no-pager --since="${since_time}" --until="now"
          echo
        } | tee -a ~/test.output
        upload=~/test/20270/upload
        prefix_copy="${item2}-$(date +%s)"
        cp ${build}/src/test/recovery/tmp_check/log/027_stream_regress_primary.log ${upload}/test-${prefix_copy}-master-postgresql.log
      done
    }
    {    
      echo "Master, Stop."
      # -------------------------------------------------------  
      env-pg ${sandbox}/master
      stop-pg
      
#      upload=~/test/20270/upload
#      prefix_copy="${item}-$(date +%s)"
#      cp ${sandbox}/master/build/install/data/postgresql.conf ${upload}/test-${prefix_copy}-master-postgresql.conf
#      cp ${sandbox}/master/build/install/data/postgresql.log ${upload}/test-${prefix_copy}-master-postgresql.log
#      wait
    }
  done
}
```

```bash
# Main test, installcheck
{
  export sandbox=~/test/20270
  # export checkout=origin/ent-master;
  # export checkout=origin/20270-ent-18.4.1-wip;
  export checkout=origin/20270-ent-master;
  export master=5432
  export slave=54321
  
  # -----------------------------------------------------------------------------
  # Function
  # -----------------------------------------------------------------------------
  kill-pg() {
    local port="${1:-5432}"
    local pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    echo "kill-pg ..."
    [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
  }
  env-pg() {
    export repo="${1:-~}";
    export build=${repo}/build;
    export install=${build}/install;
    export data=${install}/data;

    export log=${data}/postgresql.log;
    export conf=${data}/postgresql.conf;

    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    export home=$(pwd);
    mkdir -p ${repo};
  }
  git-pg() {
    # $1 - Switch branches or commits.
    # $2 - Options of the additional action
    # -------------------------------------------------------
    cd ${repo} && (
      hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
      hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
      echo "repo : $(pwd)"
      (ls -A . 1>/dev/null 2>&1) && (
        test -z "$(ls -A . )" && (
          git clone ${hub1} . || git clone ${hub2} .
        )
      )
      local opts=${2:-'-crf'}
      [[ "${opts}" =~ [cC] ]] && git clean -dfxq
      [[ "${opts}" =~ [rR] ]] && git reset --hard
      [[ "${opts}" =~ [fF] ]] && git fetch --all
      local checkout=${1:-"origin/master"}
      git rev-parse --verify "${checkout}" >/dev/null 2>&1 && (
        git checkout -f "${checkout}"
        git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        mkdir -p ${build}
      ) || echo "${checkout} is not verify"
    )
    cd ${home}
  }
  patch-pg() {
    local patch="${1:-/tmp/empty.patch}"
    test -d "${repo}" && (
      : >/tmp/empty.patch
      test -f "${patch}" && (
        git -C ${repo} apply --check --allow-empty "${patch}" && (
          git -C ${repo} apply --allow-empty "${patch}" && echo "git apply ${patch}"
        ) || exit 0
      )
    )
  }
  install-pg() {
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-D_GNU_SOURCE -DTRACE_BGFREEZER=1" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
         --prefix="${install}" \
         --with-pgport="${port}" \
         --enable-debug \
         --enable-cassert \
         --enable-tap-tests \
         --quiet
         # --enable-pgpro-tune \
         # --enable-injection-points \
      echo "install ..."
      make -sj$(nproc) install-world-bin
      # make -sj$(nproc) -C src/test/modules/injection_points install
    )
    cd ${home}
  }
  init-pg() {
    cd ${install} && ./bin/initdb -D ${data} -k 2> initdb.log
    cd ${home}
  }
  start-pg() {
    cd ${install} && ./bin/pg_ctl start -D ${data} -l ${log}
    cd ${home}
  }
  stop-pg() {
    cd ${install} && ./bin/pg_ctl stop -D ${data}
    cd ${home}
  }
  set-conf() {
    input="${1:-"error:off"}"
    IFS=':' read -r guc value <<< ${input}
    echo "Try set guc : ${guc} with value : ${value}"
    if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]]
    then
      echo "${guc} = ${value}" >> ${conf}
    else
      sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}
    fi
    echo "Check guc (by ${conf})"
    sed -n "/^#\?${guc}/{=;p}" ${conf}
  }
  psql-c() {
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -X -q -c "$2"
    cd ${home}
  }  
  psql-tAq() {   
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -t -A -q -c "$2"
    cd ${home}
  }
  sql_create() {
    echo "
      drop table if exists test cascade;
      create table test (id serial, value int not null)
        with (fillfactor = 70, autovacuum_enabled = false, vacuum_index_cleanup = off);
      create index test_val on test(value);
      create or replace function ls(rel text) returns table(line text) as
      \$\$
      begin
          create temp table if not exists ls_output (line text);
          execute format(
                  'copy ls_output from program ''pwd; ls -l ''%L''* '' with (format text, delimiter E''\b'', encoding ''utf-8'')',
                  (select current_setting('data_directory') || '/' || pg_relation_filepath(rel))
                  );
      
          return query select ls_output.line from ls_output;
          drop table ls_output;
      end
      \$\$
      language plpgsql;
    "
  }
  sql_insert() {
    echo "
      insert into test (value)
      select (10000 * random())::int
        from generate_series(1, 500) as g;"
  }
  sql_update() {
    echo "
      update test
         set value = (10000 * random())::int
       where value < (5000 * random())::int;"
  }
  sql_test() {
    echo "
      insert into test (value) select 1 from generate_series(1, 5000) as g;
      update test set value = 2 where id < 5000;"
  }
  for func in kill-pg env-pg git-pg patch-pg install-pg \
              start-pg stop-pg set-conf psql-c psql-tAq\
              sql_create sql_insert sql_update; do
    export -f "${func}"
  done

  # -----------------------------------------------------------------------------
  # Create
  # -----------------------------------------------------------------------------
  token_time=$(date +%s.%6N)
  killall postgres
  {
    echo "Master, Create."
    # -------------------------------------------------------
    kill-pg ${master}
    env-pg ${sandbox}/master
    git-pg ${checkout}
    git --no-pager -C ${repo} log -n 1 --date=iso --pretty=format:"${gitmsg}" | tee -a ~/test.output
    # patch-pg ${notes}/patch/task/20270-v-injec-1.patch
    # patch-pg ${notes}/patch/task/20270-v-log-3.patch
    # patch-pg ${notes}/patch/task/20270-v-fiv-2.patch
    install-pg ${master}
    init-pg
    set-conf "log_line_prefix:'%m [%p] XID:[(%x)] VTXID:%v '"
    set-conf "log_min_messages:debug5"
    set-conf "log_min_error_statement:debug5"
    set-conf "log_statement:'all'"
    set-conf "log_connections:on"
    set-conf "log_disconnections:on"
    set-conf "log_lock_waits:on"
    set-conf "log_lock_failures:on"
    set-conf "wal_compression:on"
    set-conf "log_replication_commands:on"
    # set-conf "ignore_invalid_pages:on"
    # set-conf "autovacuum:off"
    set-conf "enable_background_freezer:on"
    set-conf "bgfreezer_log:1"
    set-conf "bgfreezer_pages_per_rel_to_clean:0"
    start-pg
    psql-c ${master} "
      create role replicator with login replication;
      show data_directory;
      select version();
      show pgpro_build;"
  }
  {
    echo "Slave #1, Create"
    # -------------------------------------------------------
    kill-pg ${slave}
    env-pg ${sandbox}/slave1
    git-pg ${checkout}
    # patch-pg ${notes}/patch/task/20270-v-fiv-2.patch
    install-pg ${slave}
    init-pg
    rm -rf ${data}/*
    ${install}/bin/pg_basebackup \
      --host=localhost \
      --port=${master} \
      --username=replicator \
      --pgdata="${data}" \
      --format=plain \
      --wal-method=stream \
      --write-recovery-conf \
      --create-slot \
      --slot=slave1 \
      --progress \
      --verbose
    start-pg
    psql-c ${slave} "
      show pgpro_build;
      show data_directory;  
      select pg_is_in_recovery();"
  }
  {
    echo "Master, Check Replication"
    # -------------------------------------------------------
    env-pg ${sandbox}/master
    psql-c ${master} "select application_name, sync_state, state FROM pg_stat_replication;"
    echo "[Elapsed Create, sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)." | tee -a ~/test.output
    echo
    echo "Need to run <inotifywait>, if necessary you have 15 seconds."
    sleep 20
  }
  # -----------------------------------------------------------------------------
  # Test
  # -----------------------------------------------------------------------------
  {
    echo "Slave #1, Setup."
    # -------------------------------------------------------
    env-pg ${sandbox}/master
    
    token_time=$(date +%s.%6N)
    cd ${build} && (
      echo "build : $(pwd)"
    
      # make installcheck -sj$(nproc) -C contrib/postgres_fdw
    
      # echo "installcheck : src/test/regress ... "
      # make -sj$(nproc) -C src/test/regress installcheck
      #
      # echo "installcheck : src/test/recovery ... "
      # make -sj$(nproc) -C src/test/recovery installcheck
      
      # Получаем выполнение тестов в несколько потоков, выводы об успехе делают микс.
      # echo "installcheck : src/test/* ... "
      make -sj$(nproc) -C src/test/ installcheck
      
      # Получаем выполнение тестов в один поток
      # echo "installcheck : src/test/* ... "
      make -s -C src/test/ installcheck
    )
    cd ${home}
    echo "[Elapsed Test, sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)." | tee -a ~/test.output
    echo
    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    coredumpctl --no-pager --since="${since_time}" --until="now" | tee -a ~/test.output
    echo | tee -a ~/test.output
  }
  {
    echo "Slave #1, Stop."
    # -------------------------------------------------------  
    env-pg ${sandbox}/slave1
    stop-pg
  
    echo "Master, Stop."
    # -------------------------------------------------------  
    env-pg ${sandbox}/master
    stop-pg
  }
}

```



```text
Нормальный процесс TRUNCATE:
bash
# PostgreSQL должен сделать:
1. Создать новый файл (16418, 16419)
2. Записать в WAL
3. Обновить pg_class (relfilenode = 16418)
4. Удалить СТАРЫЙ основной файл: unlink("base/5/16410")
5. Удалить СТАРЫЙ основной файл: unlink("base/5/16409")
6. Удалить служебные файлы: unlink("base/5/16410_fsm"), unlink("base/5/16410_vm"), и т.д.
Что произошло на самом деле:
bash
1. ✅ Создать новый файл (16418, 16419)
2. ✅ Записать в WAL
3. ✅ Обновить pg_class (relfilenode = 16418)
4. ❌ Удалить СТАРЫЙ основной файл: unlink("base/5/16410") - ПРОПУЩЕНО!
5. ❌ Удалить СТАРЫЙ основной файл: unlink("base/5/16409") - ПРОПУЩЕНО!
6. ✅ Удалить служебные файлы: unlink("base/5/16410_fsm"), unlink("base/5/16409_fsm"), unlink("base/5/16409_vm")
Почему основные файлы не удалились?
Возможные причины:
Файлы были открыты другими процессами - холодильником

bash
# pgbench с 12 клиентами держал файлы открытыми
# Поэтому unlink() не сработал или был пропущен

```

```bash
# Копирование с хоста на ВМ
sshpass -p 'packer' scp ${notes}/bash/20270-main-installcheck-v1.sh packer@10.5.56.57:~/upload
# Подготовка
sshpass -p 'packer' ssh -T packer@10.5.56.57 "chmod +x ~/upload/20270-main-installcheck-v1.sh; ls -la ~/upload;"
```
```bash
# Погоняем тест на ВМ
sshpass -p 'packer' ssh packer@10.5.56.57
```
```bash
# Новая сессия:
tmux new-session -d -s jmk
tmux new-session -s jmk

# Подключится к сессии:
tmux attach -t <имя>
tmux a -t <имя>
```

```bash
# Для истории, что работало и было первым вариантом
  {
    echo "Slave #1, Count of table."
    # -------------------------------------------------------  
    env-pg ${sandbox}/slave1
    :> ~/truncate.start
    rm -f ~/test.stop
    token_time=$(date +%s.%6N)
    while true; do
      if [ -f ~/test.stop ] || grep -q "PANIC:" ${log} 1>/dev/null 2>&1; then
        [ -f /tmp/pgbrnch.pid ] && kill -9 "$(cat /tmp/pgbrnch.pid)" 1>/dev/null 2>&1
        [ -f /tmp/truncate.pid ] && kill -9 "$(cat /tmp/truncate.pid)" 1>/dev/null 2>&1
        rm -f ~/test.stop /tmp/pgbrnch.pid /tmp/truncate.pid
        if grep -q "PANIC:" "${log}" 2>/dev/null; then
          echo "[Result]: PANIC : $(grep -n "PANIC:" "${log}" | head -1)"
        else
          echo "[Result]: Ok"
        fi
        echo "[Elapsed,sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc) sec."
        break
      fi
      count=$(psql-tAq ${master} "select count(*) from test;" | tr -d ' ')
      echo "$(date), count : ${count}" 
      [ ${count} -gt 300000 ] && [ -f ~/truncate.start ] && (
        echo "truncate.start ... "
        psql-c ${master} "set lock_timeout = '60s';truncate test;" && echo "truncate test;" || echo "$(date -Is) truncate failed"
        
        # rm ~/truncate.start
        # (
        #   echo "truncate.start 2 ... "
        #   while true; do
        #     vacuum=$(
        #       psql-tAq ${master} "
        #         select p.pid || ' phase=' || p.phase
        #           from pg_stat_progress_vacuum as p
        #           join pg_stat_activity as a using (pid)
        #          where p.relid = 'test'::regclass
        #            and a.backend_type = 'autovacuum worker'
        #          limit 1;"
        #     )
        #     if [ -n "$vacuum" ]; then
        #       echo "$(date -Is) autovacuum detected: $vacuum"
        #       psql-c ${master} "set lock_timeout = '60s';truncate test;" || echo "$(date -Is) truncate failed"
        #       sleep 2
        #     else
        #       sleep 0.2
        #     fi
        #   done
        # ) & 
        # echo "$!" > /tmp/truncate.pid
      )
      sleep 5
    done
  }
  
    sql_create() {
    echo "
      drop table if exists test;
      create table test (
        id  bigint generated by default as identity,
        val int not null
      ) with (
          fillfactor = 70,
          autovacuum_enabled = false,
          vacuum_index_cleanup = off
      );
      create index test_val on test(val);
      create or replace function ls(rel text) returns table(line text) as
      \$\$
      begin
          create temp table if not exists ls_output (line text);
          execute format(
                  'copy ls_output from program ''pwd; ls -l ''%L''* '' with (format text, delimiter E''\b'', encoding ''utf-8'')',
                  (select current_setting('data_directory') || '/' || pg_relation_filepath(rel))
                  );
      
          return query select ls_output.line from ls_output;
          drop table ls_output;
      end
      \$\$
      language plpgsql;
    "
  }
  sql_insert() {
    echo "
      insert into test (val)
      select (10000 * random())::int
        from generate_series(1, 500) as g;"
  }
  sql_update() {
    echo "
      update test
         set val = (10000 * random())::int
       where val < (5000 * random())::int;"
  }
  sql_delete() {
    echo "
      delete from test
       where val < (50 * random())::int;"
  }
```


```bash
{
  export sandbox=~/test/20270
  
  echo "Slave #1, Count of table."
  # -------------------------------------------------------  
  source ${notes}/bash/func-pg.sh
  env-pg  ${sandbox}/slave1
  psql-tAq "
    select p.pid || ' phase=' || p.phase
      from pg_stat_progress_vacuum as p
      join pg_stat_activity as a using (pid)
     where p.relid = 'test'::regclass
       and a.backend_type = 'autovacuum worker'
     limit 1;"
}
```

```bash
{
  export sandbox=~/test/20270
  
  echo "Slave #1, Stop."
  # -------------------------------------------------------  
  source ${notes}/bash/func-pg.sh
  env-pg ${sandbox}/slave1
  ${install}/bin/pg_stat
  psql-c ${slave} "select 1" && echo "ok" || echo "err"
  stop-pg
  
  echo "Master, Stop."
  # -------------------------------------------------------  
  source ${notes}/bash/func-pg.sh
  env-pg ${sandbox}/master
  
  stop-pg
}
```




#### Localhost-test

```bash
{
  echo "Master, Create."
  # -------------------------------------------------------
  source ${notes}/bash/func-pg.sh
  killall postgres
  kill-pg 5432

  env-pg ~/issue/20270/master
  # git-pg 2a1f89e263218857de2d163f08d02ba9c394d58d
  # git-pg origin/ent-master
  git-pg origin/20270-ent-18.4.1-wip
  install-pg-v3-20270 5432
  init-pg
  
#  wait
#  export hba=${data}/pg_hba.conf
#  sed -i "s/^host\s*all\s*all\s*127\.0\.0\.1\/32.*/host  all  all  0.0.0.0\/0  trust/" ${hba}
#  sed -i "s/^host\s*replication\s*all\s*127\.0\.0\.1\/32.*/host  replication  all  0.0.0.0\/0  trust/" ${hba}
#  # Проверка сделанных настроек - pg_hba.conf
#  sed -n '/^host\s*all\s*all\s*/{=;p}' ${hba}
#  sed -n '/^host\s*replication\s*all\s*/{=;p}' ${hba}
#  wait
  # set-conf "enable_background_freezer:off"
  start-pg
#  ${install}/bin/psql -X -v -d postgres <<'SQL'
#    ALTER SYSTEM SET listen_addresses = '*';
#    ALTER SYSTEM SET max_connections = 400;
#    ALTER SYSTEM SET wal_level = 'replica';
#    ALTER SYSTEM SET max_wal_senders = 5;
#    ALTER SYSTEM SET max_replication_slots = 2;
#    ALTER SYSTEM SET wal_keep_size = '1GB';
#    ALTER SYSTEM SET max_slot_wal_keep_size = '4GB';
#    ALTER SYSTEM SET hot_standby = on;
#    ALTER SYSTEM SET logging_collector = on;
#    ALTER SYSTEM SET log_autovacuum_min_duration = 0;
#    ALTER SYSTEM SET log_lock_waits = on;
#    ALTER SYSTEM SET log_checkpoints = on;
#    ALTER SYSTEM SET lc_messages = 'C';
#SQL
#  wait
#  restart-pg
  wait
  psql-c "CREATE ROLE replicator WITH LOGIN REPLICATION;"
  psql-c "
    select current_setting('pgpro_version'); 
    show data_directory;
    show pgpro_build;
    select application_name, sync_state, state FROM pg_stat_replication;"
}
# ```

# ```bash
{
  echo "Slave #1, Create"
  # -------------------------------------------------------
  source ${notes}/bash/func-pg.sh
  kill-pg 54321

  env-pg ~/issue/20270/slave1
  # git-pg 2a1f89e263218857de2d163f08d02ba9c394d58d
  # git-pg origin/ent-master
  git-pg origin/20270-ent-18.4.1-wip
  install-pg-v3-20270 54321
  init-pg

  rm -rf ${data}/*
  ${install}/bin/pg_basebackup \
    --host=localhost \
    --port 5432 \
    --username=replicator \
    --pgdata="${data}" \
    --format=plain \
    --wal-method=stream \
    --write-recovery-conf \
    --create-slot \
    --slot=slave1 \
    --progress \
    --verbose

  wait
  start-pg
  wait
  psql-c  "
    select current_setting('pgpro_version');
    show data_directory;
    show pgpro_build;
    select pg_is_in_recovery();"
}
```

```bash
{
  echo "Master, Stat Replication"
  # -------------------------------------------------------
  source ${notes}/bash/func-pg.sh
  env-pg ~/issue/20270/master
  
  psql-c "select application_name, sync_state, state FROM pg_stat_replication;"
}
# ```

# ```bash
{
  echo "Slave #1, Setup."
  # -------------------------------------------------------
  source ${notes}/bash/func-pg.sh
  env-pg ~/issue/20270/slave1
  
  ${notes}/case-by-qa/autovacuum-test/run_setup.sh
}
# ```

# ```bash
{
  echo "Slave #1, PgBench."
# -------------------------------------------------------  
  source ${notes}/bash/func-pg.sh
  env-pg ~/issue/20270/slave1
  
  ${notes}/case-by-qa/autovacuum-test/run_pgbench.sh
}
```
```bash
{
  echo "Slave #1, Count of table."
  # -------------------------------------------------------  
  source ${notes}/bash/func-pg.sh
  env-pg ~/issue/20270/slave1
  :> ~/run_truncate.start
  while true; do
    count=$(psql-tAq "select count(*) from xpress.msgarchivestore;" | tr -d ' ')
    echo "$(date), count : ${count}"
    wait
    sleep 5
  done 
}
```
```bash
{
  echo "20270 : Slave 1, Truncate."
  # -------------------------------------------------------  
  source ${notes}/bash/func-pg.sh
  env-pg ~/issue/20270/slave1
  
  ${notes}/case-by-qa/autovacuum-test/run_truncate.sh
}
```

```bash
{
  echo "Slave #1, Count of table."
  # -------------------------------------------------------  
  source ${notes}/bash/func-pg.sh
  env-pg ~/issue/20270/master
  :> ~/run_truncate.start
  while true; do
    count=$(psql-tAq "select count(*) from xpress.msgarchivestore;" | tr -d ' ')
    echo "$(date), count : ${count}"
    wait
    sleep 5
  done 
}
```

```bash
{
  echo "Slave #1, Count of table."
  # -------------------------------------------------------  
  source ${notes}/bash/func-pg.sh
  env-pg ~/issue/20270/slave1
  :> ~/run_truncate.start
  while true; do
    # v1
    # psql-tAq "select count(*) from xpress.msgarchivestore;"
    
    # v2
    count=$(psql-tAq "select count(*) from xpress.msgarchivestore;" | tr -d ' ')
    echo "$(date), count : ${count}"
    [ ${count} -gt 300000 ] && (
      echo "run_truncate ... "
      
      ${notes}/case-by-qa/autovacuum-test/run_truncate.sh
    )
    wait
    sleep 5
  done 
}
```

```bash
{
  echo "20270 : Slave 1, Truncate."
  # -------------------------------------------------------  
  source ${notes}/bash/func-pg.sh
  env-pg ~/issue/20270/slave1
  
  ${notes}/case-by-qa/autovacuum-test/run_truncate.sh
}
```
```bash
{
  echo "Slave #1, Count of table."
  # -------------------------------------------------------  
  source ${notes}/bash/func-pg.sh
  env-pg ~/issue/20270/slave1
  while true; do
    # v1
    psql-tAq "select count(*) from xpress.msgarchivestore;"
    wait
    sleep 5
  done 
}
```
```bash
{
  echo "Slave #1, Stop."
  # -------------------------------------------------------  
  source ${notes}/bash/func-pg.sh
  env-pg ~/issue/20270/slave1
  
  stop-pg
  
  echo "Master, Stop."
  # -------------------------------------------------------  
  source ${notes}/bash/func-pg.sh
  env-pg ~/issue/20270/master
  
  stop-pg
}
```

```bash
coredumpctl --no-pager --since="12 minutes ago"
```

```bash
ss -xlp | grep .s.PGSQL.
```

#### Biha

```bash
echo "Master (Leader)"

source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/20270/master;
  # export branch=origin/ent-master;
  export branch=2a1f89e263218857de2d163f08d02ba9c394d58d;
}

env-pg ${repo}
git-pg ${branch}
install-pg 5432
# init-pg

echo "Biha by Master"
git-biha origin/ent-18-2.2.1
build-biha
install-biha

```

```bash
echo "Biha by Master, part 2"

source ${notes}/bash/func-pg.sh

{
  export repo=~/issue/20270/master;
  export branch=2a1f89e263218857de2d163f08d02ba9c394d58d;
}

env-pg ${repo}

echo '*:*:*:biha_replication_user:123456' > ~/.pgpass

# rm -rf ${data}/*

cd ${install}/bin && (
  ./bihactl cluster init \
    --biha-node-id=1 \
    --host=localhost \
    --port=5432 \
    --biha-port=5433 \
    --nquorum=2 \
    --pgdata=${data} 
  echo "RetVal : $?"
)

start-pg
```

```bash
echo "Biha by Master, part 3, check"

source ${notes}/bash/func-pg.sh

{
  export repo=~/issue/20270/master;
  export branch=2a1f89e263218857de2d163f08d02ba9c394d58d;
}

env-pg ${repo}
psql-c "SELECT * FROM biha.status_v;"

ss -xlp | grep .s.PGSQL.
```



```bash
echo "Slave 1"

source ${notes}/bash/func-pg.sh
kill-pg 54321

{
  export repo=~/issue/20270/slave1;
  export branch=2a1f89e263218857de2d163f08d02ba9c394d58d;
}

env-pg ${repo}
git-pg ${branch}
install-pg 54321

echo "Biha by Slave 1"
git-biha origin/ent-18-2.2.1
build-biha
install-biha

cd ${install}/bin && (
  ./bihactl node add \
    --biha-node-id=2 \
    --host=localhost \
    --port=54321 \
    --biha-port=54322 \
    --use-leader "host=localhost port=5432 biha-port=5433" \
    --pgdata=${data}
  echo "RetVal : $?"
)

start-pg
```

```bash
echo "Slave 2"

source ${notes}/bash/func-pg.sh
kill-pg 54331

{
  export repo=~/issue/20270/slave2;
  export branch=2a1f89e263218857de2d163f08d02ba9c394d58d;
}

env-pg ${repo}
git-pg ${branch}
install-pg 54331

echo "Biha by Slave 2"
# git-biha origin/ent-18-2.2.1
# build-biha
install-biha

cd ${install}/bin && (
  ./bihactl node add \
    --biha-node-id=3 \
    --host=localhost \
    --port=54331 \
    --biha-port=54332 \
    --use-leader "host=localhost port=5432 biha-port=5433" \
    --pgdata=${data}
  echo "RetVal : $?"
)

start-pg
```




```bash
echo "PGPRO-20270"

source ${notes}/bash/func-pg.sh
{
  export repo=~/issue/20270/master;
  
  env-pg ${repo}
  ${notes}/case-by-qa/autovacuum-test/run_setup.sh
}
```

```bash
echo "PGPRO-20270"

source ${notes}/bash/func-pg.sh
{
  export repo=~/issue/20270/slave1;
  
  env-pg ${repo}
  ${notes}/case-by-qa/autovacuum-test/run_pgbench.sh
}
```

```bash
echo "PGPRO-20270"

source ${notes}/bash/func-pg.sh

{
  export repo=~/issue/20270/master;
}
env-pg ${repo}
psql-c "select count(*) from xpress.msgarchivestore;"

```


```bash
echo "PGPRO-20270"

source ${notes}/bash/func-pg.sh
{
  export repo=~/issue/20270/slave2;
  
  env-pg ${repo}
  ${notes}/case-by-qa/autovacuum-test/run_truncate.sh
}
```

```bash
ss -xlp | grep .s.PGSQL.
```

#### VM


```bash
# Master
sshpass -p 'q12345678' ssh administrator@10.128.31.8
```

```bash
# Master
{
  sudo systemctl stop postgrespro-ent-18
  wait
  sudo systemctl status postgrespro-ent-18 --no-pager
  sudo rm -rf /var/lib/pgpro/ent-18/data/
  sudo mkdir -p /var/lib/pgpro/ent-18/data
  sudo chown -R postgres:postgres /var/lib/pgpro/ent-18
  sudo chmod 0700 /var/lib/pgpro/ent-18/data
  wait
  sudo /opt/pgpro/ent-18/bin/pg-setup initdb
  wait
  sudo -iu postgres bash <<'EOF'
    export hba=/var/lib/pgpro/ent-18/data/pg_hba.conf
    sed -i "s/^host\s*all\s*all\s*127\.0\.0\.1\/32.*/host  all  all  0.0.0.0\/0  trust/" ${hba}
    sed -i "s/^host\s*replication\s*all\s*127\.0\.0\.1\/32.*/host  replication  all  0.0.0.0\/0  trust/" ${hba}
    # Проверка сделанных настроек - pg_hba.conf
    sed -n '/^host\s*all\s*all\s*/{=;p}' ${hba}
    sed -n '/^host\s*replication\s*all\s*/{=;p}' ${hba}
EOF
  wait
  sudo systemctl start postgrespro-ent-18.service
  sudo -u postgres psql -X -v ON_ERROR_STOP=1 <<'SQL'
    ALTER SYSTEM SET listen_addresses = '*';
    ALTER SYSTEM SET max_connections = 400;
    ALTER SYSTEM SET wal_level = 'replica';
    ALTER SYSTEM SET max_wal_senders = 5;
    ALTER SYSTEM SET max_replication_slots = 2;
    ALTER SYSTEM SET wal_keep_size = '1GB';
    ALTER SYSTEM SET max_slot_wal_keep_size = '4GB';
    ALTER SYSTEM SET hot_standby = on;
    ALTER SYSTEM SET logging_collector = on;
    ALTER SYSTEM SET log_autovacuum_min_duration = 0;
    ALTER SYSTEM SET log_lock_waits = on;
    ALTER SYSTEM SET log_checkpoints = on;
    ALTER SYSTEM SET lc_messages = 'C';
SQL
  wait
  sudo systemctl restart postgrespro-ent-18.service
  wait
  sudo -u postgres psql -c "CREATE ROLE replicator WITH LOGIN REPLICATION;"
  sudo -u postgres psql -x -c "
    select current_setting('pgpro_version'); 
    show data_directory; 
    show pgpro_build;
    select * from pg_stat_replication;"
}
```

```bash
# Master
{
  sudo -u postgres psql -x -c "
    select current_setting('pgpro_version'); 
    show data_directory; 
    show pgpro_build;
    select * from pg_stat_replication;"
}  
```

```bash
# Master
sudo -iu postgres
# Master
{
  psql --pset=pager=off -c "
    select * from pg_config;"
}
# Master
{
  psql -x -c "
    select current_setting('pgpro_version'); 
    show data_directory; 
    show pgpro_build;
    select * from pg_stat_replication;"
} 
# Master
{
  psql -x -c "
    create database xpress;"
}  
```


```bash
# Slave #1
sshpass -p 'q12345678' ssh administrator@10.128.30.180
```

```bash
# Slave #1
{
  sudo systemctl stop postgrespro-ent-18
  wait
  sudo systemctl status postgrespro-ent-18 --no-pager
  sudo rm -rf /var/lib/pgpro/ent-18/data/
  sudo mkdir -p /var/lib/pgpro/ent-18/data
  sudo chown -R postgres:postgres /var/lib/pgpro/ent-18
  sudo chmod 0700 /var/lib/pgpro/ent-18/data
  wait
  sudo -u postgres /opt/pgpro/ent-18/bin/pg_basebackup \
    --host=dprs-ent18-trn-11 \
    --port=5432 \
    --username=replicator \
    --pgdata=/var/lib/pgpro/ent-18/data \
    --format=plain \
    --wal-method=stream \
    --write-recovery-conf \
    --create-slot \
    --slot=dprs_ent18_trn_12 \
    --progress \
    --verbose
  wait
  sudo systemctl start postgrespro-ent-18
  wait
  sudo -u postgres psql -x -c "
    select current_setting('pgpro_version'); 
    show data_directory; 
    show pgpro_build;
    select pg_is_in_recovery();"
}
```

```bash
# Slave #1
sudo -iu postgres
# Slave #1
{
  cd ~/autovacuum-test/
  ./run_setup.sh
}
# Slave #1
{
  psql -d xpress -x -c "
    select count(*) from xpress.msgarchivestore;"
}
# Slave #1
{
  cd ~/autovacuum-test/
  ./run_pgbench.sh
}
# Slave #1
{
  cd ~/autovacuum-test/
  ./run_truncate.sh
}

```




```bash
# Slave #1
sshpass -p 'q12345678' ssh administrator@10.128.30.180
dministrator@dprs-ent18-trn-12:~$ sudo -iu postgres
[sudo] пароль для administrator: q12345678
postgres@dprs-ent18-trn-12:~$

 
```


#### Other


```bash
{
  echo "Master, Create."
  # -------------------------------------------------------
  source ${notes}/bash/func-pg.sh
  killall postgres
  kill-pg 5432

  env-pg ~/issue/20270/master
  git-pg 2a1f89e263218857de2d163f08d02ba9c394d58d
  install-pg-v1-20270 5432
  
  # ${install}/bin/pg-setup initdb
  init-pg
  
  wait
  export hba=${data}/pg_hba.conf
  sed -i "s/^host\s*all\s*all\s*127\.0\.0\.1\/32.*/host  all  all  0.0.0.0\/0  trust/" ${hba}
  sed -i "s/^host\s*replication\s*all\s*127\.0\.0\.1\/32.*/host  replication  all  0.0.0.0\/0  trust/" ${hba}
  # Проверка сделанных настроек - pg_hba.conf
  sed -n '/^host\s*all\s*all\s*/{=;p}' ${hba}
  sed -n '/^host\s*replication\s*all\s*/{=;p}' ${hba}
  wait
  start-pg
  ${install}/bin/psql -X -v -d postgres <<'SQL'
    ALTER SYSTEM SET listen_addresses = '*';
    ALTER SYSTEM SET max_connections = 400;
    ALTER SYSTEM SET wal_level = 'replica';
    ALTER SYSTEM SET max_wal_senders = 5;
    ALTER SYSTEM SET max_replication_slots = 2;
    ALTER SYSTEM SET wal_keep_size = '1GB';
    ALTER SYSTEM SET max_slot_wal_keep_size = '4GB';
    ALTER SYSTEM SET hot_standby = on;
    ALTER SYSTEM SET logging_collector = on;
    ALTER SYSTEM SET log_autovacuum_min_duration = 0;
    ALTER SYSTEM SET log_lock_waits = on;
    ALTER SYSTEM SET log_checkpoints = on;
    ALTER SYSTEM SET lc_messages = 'C';
SQL
  wait
  restart-pg
  wait
  psql-c "CREATE ROLE replicator WITH LOGIN REPLICATION;"
  psql-c "
    select current_setting('pgpro_version'); 
    show data_directory; 
    show pgpro_build;
    select * from pg_stat_replication;"
  
  
#  init-pg
#  set-conf "listen_addresses:'*'"
#  set-conf "max_connections:400"
#  set-conf "wal_level:replica"
#  set-conf "max_wal_size:8GB"
#  set-conf "max_wal_senders:5"
#  set-conf "max_replication_slots:2"
#  set-conf "wal_keep_size:'1GB'"
#  set-conf "max_slot_wal_keep_size:'4GB'"
#  set-conf "hot_standby:on"
#  set-conf "wal_log_hints:on"
#  set-conf "synchronous_commit:on"
#  # set-conf "logging_collector:on"
#  set-conf "log_autovacuum_min_duration:0"
#  set-conf "log_lock_waits:on"
#  set-conf "log_checkpoints:on"
#  start-pg
#  psql-c "CREATE USER replicator WITH REPLICATION ENCRYPTED PASSWORD '123456';
#          SELECT * FROM pg_create_physical_replication_slot('slave1_slot');"
#  #psql-c "CREATE USER replicator WITH REPLICATION ENCRYPTED PASSWORD '123456';
  #        SELECT * FROM pg_create_physical_replication_slot('slave1_slot');
  #        SELECT * FROM pg_create_physical_replication_slot('slave2_slot');"
}
# ```


# ```bash
{
  echo "Slave #1, Create"
  # -------------------------------------------------------
  source ${notes}/bash/func-pg.sh
  kill-pg 54321

  env-pg ~/issue/20270/slave1
  git-pg 2a1f89e263218857de2d163f08d02ba9c394d58d
  install-pg-v1-20270 54321
  init-pg

  rm -rf ${data}/*
  ${install}/bin/pg_basebackup \
    --host=localhost \
    --port 5432 \
    --username=replicator \
    --pgdata="${data}" \
    --format=plain \
    --wal-method=stream \
    --write-recovery-conf \
    --create-slot \
    --slot=slave1 \
    --progress \
    --verbose

  wait
  start-pg
  wait
  psql-c  "
    select current_setting('pgpro_version'); 
    show data_directory; 
    show pgpro_build;
    select pg_is_in_recovery();"
    
#  # Добавляем primary_slot_name вручную
#  echo "primary_slot_name = 'slave1_slot'" >> ${data}/postgresql.auto.conf
#  
#  # Добавляем application_name
#  echo "primary_conninfo = 'host=localhost port=5432 user=replicator password=123456 application_name=slave1'" >> ${data}/postgresql.auto.conf
#  
#  set-conf "max_wal_size:8GB"
#  set-conf "hot_standby_feedback:on"
#  set-conf "max_standby_streaming_delay:30s"
#  set-conf "max_standby_archive_delay:30s"
#  set-conf "hot_standby:on"
#  start-pg
#  psql-c "SELECT pg_is_in_recovery();"
#  psql-c "SELECT version();"
}
```


```bash
echo "Slave 2"

source ${notes}/bash/func-pg.sh
kill-pg 54322

{
  export repo=~/issue/20270/slave2;
#  export branch=origin/ent-master;
  export branch=2a1f89e263218857de2d163f08d02ba9c394d58d;
}

env-pg ${repo}
git-pg ${branch}
install-pg 54322
init-pg

rm -rf ${data}/*
{
  ${install}/bin/pg_basebackup -h 'localhost' -p 5432 -D "${data}" -U 'replicator' -R -P -v -X stream
}

# Добавляем primary_slot_name вручную
echo "primary_slot_name = 'slave2_slot'" >> ${data}/postgresql.auto.conf

# Добавляем application_name
echo "primary_conninfo = 'host=localhost port=5432 user=replicator password=123456 application_name=slave2'" >> ${data}/postgresql.auto.conf

# Настройки для слейва
set-conf "hot_standby_feedback:on"
set-conf "max_standby_streaming_delay:30s"
set-conf "max_standby_archive_delay:30s"
set-conf "hot_standby:on"

start-pg
psql-c "SELECT pg_is_in_recovery();"
psql-c "SELECT version();"

```

```bash
echo "Master"

source ${notes}/bash/func-pg.sh

{
  export repo=~/issue/20270/master;
}
env-pg ${repo}
set-conf "synchronous_standby_names:'FIRST 2 (slave1, slave2)'"
psql-c "select pg_reload_conf();"
psql-c "select application_name, sync_state, state FROM pg_stat_replication;"
# Ожидаемый вывод:
# application_name | sync_state |   state   
#------------------+------------+-----------
# slave1           | sync       | streaming
# slave2           | sync       | streaming
```

#### GDB Remote.

Да, подключить GDB к удаленному хосту по SSH можно. Это стандартный и очень распространенный подход для отладки программ, работающих в окружении, отличном от вашего локального, например, на встраиваемых системах или серверах с ограниченными ресурсами.

Это реализуется с помощью `gdbserver` на удаленной машине и локального GDB, который подключается к нему.

### 📋 Общая схема работы

Процесс можно разделить на три основных этапа: подготовка удаленной машины, подготовка локальной машины и соединение .

```mermaid
flowchart TD
    A[На удаленной машине<br>запустить gdbserver] --> B[На локальной машине<br>запустить gdb с отладочными символами];
    B --> C[В gdb подключиться к gdbserver<br>командой target remote];
    C --> D[Начать сессию отладки];
```

### 🛠️ Пошаговая инструкция

1.  **Подготовка удаленной машины (Target)**
    *   Убедитесь, что на ней установлен пакет `gdbserver` .
    *   На удаленной машине запустите вашу программу под управлением `gdbserver`. Он будет ожидать входящего соединения от GDB.
        ```bash
        # Запустить программу и ждать соединения на порту 1234
        gdbserver :1234 /path/to/your_program

        # Или, если программа уже запущена, "прикрепиться" к её PID
        gdbserver :1234 --attach <PID_процесса>
        ```
        После запуска `gdbserver` сообщит, что слушает указанный порт .

2.  **Подготовка локальной машины (Host)**
    *   На локальной машине вам понадобится GDB с теми же отладочными символами, что и у программы на удаленной машине. Для этого проще всего использовать ту же самую отладочную сборку бинарного файла.
    *   Запустите GDB, указав ему этот локальный файл с символами :
        ```bash
        gdb /path/to/your_program_with_symbols
        ```

3.  **Установка соединения (Connecting)**
    *   В командной строке GDB подключитесь к серверу `gdbserver` на удаленной машине:
        ```bash
        (gdb) target remote <IP_адрес_удаленной_машины>:1234
        ```
        В этот момент GDB установит соединение, и вы сможете использовать все стандартные команды для отладки (`break`, `step`, `continue` и т.д.) .

### 🔒 Как использовать SSH-туннель

Прямое подключение по TCP может быть небезопасным или невозможным из-за сетевых экранов. В этом случае можно пробросить порт через уже существующее SSH-соединение .

1.  На удаленной машине запустите `gdbserver` как обычно:
    ```bash
    gdbserver :1234 /path/to/your_program
    ```

2.  На **локальной** машине откройте новый терминал и создайте SSH-туннель:
    ```bash
    ssh -L 1234:localhost:1234 user@<IP_адрес_удаленной_машины>
    ```
    Эта команда перенаправляет любой трафик с локального порта `1234` на порт `1234` удаленной машины.

3.  Теперь на локальной машине запустите `gdb` и подключитесь к **своему локальному порту**, как будто `gdbserver` работает прямо у вас:
    ```bash
    (gdb) target remote localhost:1234
    ```

### 🧠 Важные замечания

*   **Символы отладки:** Для комфортной отладки программа на удаленной машине должна быть скомпилирована с ключом `-g` .
*   **Безопасность:** Использование SSH-туннеля решает проблему открытия портов в брандмауэре и шифрует трафик отладки .
*   **Современные IDE:** Этот метод широко поддерживается интегрированными средами разработки, такими как CLion и Visual Studio Code. Они часто автоматизируют процесс создания SSH-туннеля и запуска `gdbserver`, что делает его более удобным .

### 💎 Итог: GDB + SSH

Подключение GDB к удаленному хосту по SSH — это мощный и гибкий метод, который эффективно решает задачу отладки в сложных окружениях. Использование связки `gdbserver` + SSH-туннель является одним из самых надежных и безопасных способов для этого.

## PGPRO-20327

```bash
source ${notes}/bash/func-pg.sh
killall postgres
kill-pg 5432

{
  export repo=~/issue/20327/ent;
  export branch=origin/20327-std-18.6-02-test-extra;
}

env-pg ${repo}
git-pg ${branch}
install-pg 5432
cd ${build} && (
  echo "build : $(pwd)"
  make -sj$(nproc) -C src/test/modules/injection_points install
#  make -sj$(nproc) -C contrib/pg_stat_kcache install

#  echo "check : contrib/pg_stat_kcache ... "
#  make -sj$(nproc) -C contrib/pg_stat_kcache check

  mkdir -p ${install}
)
  
init-pg

cd ${install} && (
  echo 'postgresql.conf ...'
#  sed -i "s/^#\?shared_preload_libraries = .*$/shared_preload_libraries = 'pg_stat_statements,pg_stat_kcache'/" ${conf}
## sed -i "s/^#\?compute_query_id = .*$/compute_query_id = 'regress'/" ${conf}
## sed -i "s/^#\?max_prepared_transactions = .*$/max_prepared_transactions = 5/" ${conf}
#
#  sed -n '/^shared_preload_libraries/{=;p}' ${conf}              
#  sed -n '/^compute_query_id/{=;p}' ${conf}
# sed -n '/^max_prepared_transactions/{=;p}' ${conf}
)
  
start-pg
cd ${build} && (
  echo "build : $(pwd)"
  echo "installcheck : contrib/pg_stat_kcache ... "
  # export PG_TEST_EXTRA="pg_stat_kcache"
  make -sj$(nproc) -C contrib/pg_stat_kcache installcheck
)

cd ${home}
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```

## PGPRO-20627
группа управления репозиторием
группа интеграции репозиторием
группа интеграции систем контроля версий исходного кода.

```bash
{
  echo "PGPRO-20627"
  {
    source ${notes}/bash/func-pg.sh
  } 
  {
    killall postgres
    kill-pg
  }
  {
    env-pg ~/issues/20627/ent
    git-pg origin/20627-ent-14;
    # git-pg '0ed03e2b4a2a8c94a600791152610c1ebab7ab6f';
    # patch-pg ${notes}/patch/task/20015-v-add-log-enter-1.patch
  }
  {
    install-pg
    # install-valgrind
  
    init-pg
    start-pg
    # restart-valgrind
   
    psql-c "select * from pg_config;"  
  }
  # {
  #   mkdir -p /tmp/postgres/test_tmp && chmod 700 /tmp/postgres/test_tmp
  #   psql-f ${notes}/sql-by-tasks/20627-min_repro.sql
  # }

  cd ${build} && (
    
    # echo "installcheck : src/test/regress ... "
    # make -sj$(nproc) -C src/test/regress installcheck
    # log-token-pg
    
    # echo "installcheck : src/test/recovery ... "
    # make -sj$(nproc) -C src/test/recovery installcheck
    # log-token-pg
 
    # # Получаем выполнение тестов в несколько потоков, выводы об успехе делают микс.
    # echo "installcheck : src/test/* ... "
    # make -sj$(nproc) -C src/test/ installcheck

    # # Получаем выполнение тестов в один поток
    # echo "installcheck : src/test/* ... "
    # make -s -C src/test/ installcheck
    
    # # Получаем выполнение тестов в один поток
    echo "installcheck : src/test/atx/t/007_atx_tempfiles ... "
    make -s -C src/test/atx installcheck
    
    for f in `find ${repo}/src/test/regress \( -name *.source -o -name *.sql -o -name *.out \)`; do 
      echo $f; 
      perl -pe 's/BEGIN TRANSACTION;/BEGIN TRANSACTION;\nBEGIN AUTONOMOUS TRANSACTION;/i; s/BEGIN TRANSACTION /BEGIN TRANSACTION;\nBEGIN AUTONOMOUS TRANSACTION /i; s/BEGIN ISOLATION /BEGIN TRANSACTION;\nBEGIN AUTONOMOUS TRANSACTION ISOLATION /i; s/BEGIN WORK;/BEGIN WORK;\nBEGIN AUTONOMOUS;/i; s/BEGIN;/BEGIN;\nBEGIN AUTONOMOUS;/i; s/START TRANSACTION /START TRANSACTION;\nSTART AUTONOMOUS TRANSACTION /; s/COMMIT TRANSACTION;/COMMIT AUTONOMOUS;\nCOMMIT TRANSACTION;/i; s/\bCOMMIT;/COMMIT AUTONOMOUS;\nCOMMIT;/i; s/ABORT;/ABORT AUTONOMOUS;\nABORT;/i; s/ROLLBACK;/ROLLBACK AUTONOMOUS;\nROLLBACK;/i; s/ROLLBACK WORK;/ROLLBACK AUTONOMOUS;\nROLLBACK;/i' -i $f; 
    done

    for f in `find ${repo}/src/test/regress \( -name abstime.* -o -name create_index.* -o -name portals.* -o -name transactions.* -o -name hash_index.* -o -name privileges.* -o -name tablesample.* -o -name largeobject.* \)`; do 
      echo $f; perl -i -pe 's/END;$/COMMIT AUTONOMOUS;\nEND;/;' $f; 
    done

    for f in `find ${repo}/src/test/regress \( -name plpgsql.* \)`; do 
      echo $f; 
      perl -0777 -i -pe 's/(end \$\$;\s+)end;/$1COMMIT AUTONOMOUS;\nEND;/gms' $f;
    done

    make -s installcheck 
    
  )
  #count-VALGRINDERROR
  coredumpctl --no-pager --since="25 minutes ago"
  cd ${home}
}
```

```bash
{
  echo "PGPRO-20627"
  {
    source ${notes}/bash/func-pg.sh
  } 
  {
    env-pg ~/issues/20627/ent
  }
  cd ${build} && (
    echo "installcheck : src/test/regress ... "
    make -sj$(nproc) -C src/test/regress installcheck
  )
}
```




```bash
{
  echo "PGPRO-20015"
  {
    source ${notes}/bash/func-pg.sh
  } 
  {
    env-pg ~/issue/20015/ent
  
    tokens=(
      'INTO : RelationTruncate'
      'INTO : RelationTruncate : 1'
      'INTO : RelationTruncate : 2'
      'INTO : RelationTruncate : 3'
      'INTO : RelationTruncate : 4'
      'ENTER'
    );
    log-token-pg
    # stop-pg
  }
}

```


## PGPRO-20740

```bash
coredumpctl --no-pager --since="12 minutes ago"
```

```bash
ss -xlp | grep .s.PGSQL.
```

#### Biha

```text
Добрый вечер.
Кто-то може подсказать рецепт успеха, что надо сделать

Собираем

git-pg origin/20623-ent-18.6
git-biha origin/ent-18

и получаем при  ./bihactl cluster init
Flag --host has been deprecated, use --biha-listen-addresses instead
  INFO    creating config
  INFO    deploying config
  DEBUG   checking "initdb" version
  INFO    running "master/build/install/bin/initdb --pgdata=master/build/install/data --no-instructions --username=jomikk"
  INFO    password for user "biha_replication_user" was taken from pgpass
  ERROR   getting monitor password: getting password from pgpass: password not found: no entry for "biha_monitor_user" in pgpass
  ERROR   getting monitor password: getting password from pgpass: password not found: no entry for "biha_monitor_user" in pgpass
bihactl: error: running init: getting monitor password: getting password from pgpass: password not found: no entry for "biha_monitor_user" in pgpass
RetVal : 1

ранее и сейчас успешно собирали

# (HEAD, tag: ent-18.4.1-release)
git-pg 2a1f89e263218857de2d163f08d02ba9c394d58d
git-biha origin/ent-18-2.2.1

пассворд задавали:  echo '*:*:*:biha_replication_user:123456' > ~/.pgpass

недоставало
echo '*:*:*:biha_monitor_user:123456' >> ~/.pgpass
видимо доработка была.
```


```bash
{
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    # ---------------------------------------------------------------------------
    echo "Node #1 (Start leader)"
    kill-pg 5432
    env-pg ~/issues/20740/node_1
    ## git-pg origin/20623-ent-18.6
    # git-pg origin/20740-ent-17 Ok
    # git-pg origin/20740-ent-18 Ok
    # git-pg origin/ent-19 Ok
    git-pg origin/ent-master
    # patch-pg ${notes}/patch/task/20740-v-fix-v1.patch
    # patch-pg ${notes}/patch/task/20740-v-fix-v4.patch
    install-pg 5432
    # Use valgrind :
    # install-valgrind 5432

    echo "Biha, Node #1"
    git-biha origin/ent-18
    build-biha
    install-biha
    
    echo '*:*:*:biha_replication_user:123456' > ~/.pgpass
    echo '*:*:*:biha_monitor_user:123456' >> ~/.pgpass
    
    cd ${install}/bin && (
      ./bihactl cluster init \
        --biha-node-id=1 \
        --host=localhost \
        --port=5432 \
        --biha-port=5433 \
        --nquorum=2 \
        --pgdata=${data} 
      echo "RetVal : $?"
    )
    start-pg
    # Use valgrind :
    # export valgrind=${notes}/bash/pg_valgrind[dot-ci-from-repo].sh
    # start-valgrind
  }
  {
    # ---------------------------------------------------------------------------
    echo "Node #2"
    kill-pg 54321
    env-pg ~/issues/20740/node_2
    ## git-pg origin/20623-ent-18.6
    # git-pg origin/20740-ent-17
    # git-pg origin/20740-ent-18
    # git-pg origin/ent-19
    git-pg origin/ent-master 
    install-pg 54321

    echo "Biha, Node #2"
    install-biha
    
    cd ${install}/bin && (
      ./bihactl node add \
        --biha-node-id=2 \
        --host=localhost \
        --port=54321 \
        --biha-port=54322 \
        --use-leader "host=localhost port=5432 biha-port=5433" \
        --pgdata=${data}
      echo "RetVal : $?"
    )
    start-pg
  }
  {
    # ---------------------------------------------------------------------------
    echo "Node #3"
    kill-pg 54331
    env-pg ~/issues/20740/node_3
    ## git-pg origin/20623-ent-18.6
    # git-pg origin/20740-ent-17
    # git-pg origin/20740-ent-18
    # git-pg origin/ent-19
    git-pg origin/ent-master
    install-pg 54331

    echo "Biha, Node #3"
    install-biha
    
    cd ${install}/bin && (
      ./bihactl node add \
        --biha-node-id=3 \
        --host=localhost \
        --port=54331 \
        --biha-port=54332 \
        --use-leader "host=localhost port=5432 biha-port=5433" \
        --pgdata=${data}
      echo "RetVal : $?"
    )
    start-pg
  }
}
```


```bash
{
  {
    source ${notes}/bash/func-pg.sh
  } 
  {
    echo "Biha, Nodes, check"
    env-pg ~/issues/20740/node_1
    psql-biha-c "select * from biha.status_v;"
    ss -xlp | grep .s.PGSQL.
  }
}
```

#### Test 1 

```bash
{
  # Master (Leader)
  # ---------------------------------------------------------------------------
  {
    source ${notes}/bash/func-pg.sh
  } 
  {
    echo "Biha, Master, pgbench"
    env-pg ~/issues/20740/master
    
    psql-c "create database pgbench"
    ${install}/bin/pgbench -h localhost --initialize --scale 50 pgbench
    while true; do
      ${install}/bin/pgbench \
        "port=5432 dbname=pgbench target_session_attrs=read-write connect_timeout=3" \
        -c 1 -j 1 -T 300 -P 1 --verbose-errors
      echo "$(date -Is) next try"
      sleep 1
    done
  }
}
```

```bash
{
  cd ${notes}/bash
  ./20740-biha_rotate_leader_v2.sh
}
```


#### Test 2

```bash
{
  {
    source ${notes}/bash/func-pg.sh
  } 
  {
    # ---------------------------------------------------------------------------
    echo "Biha, Node #1"
    env-pg ~/issues/20740/node_1
    
    psql-biha-c "select * from biha.status_v;"
    psql-c "drop table if exists test cascade; create table test (id int not null) with (fillfactor = 70);"
    psql-c "checkpoint;"
    
    # ---------------------------------------------------------------------------
    echo "Biha, Node #2"
    env-pg ~/issues/20740/node_2
      
    psql-biha-c "select biha.set_leader(2);"
    # дождитесь, пока назначенный узел изменит своё состояние на LEADER_RO/LEADER_RW или, 
    # если повышение по какой-то причине не удалось, обратно на FOLLOWER.
    sleep 25
    psql-biha-c "select * from biha.status_v;"
    psql-c "checkpoint;"
    
    # ---------------------------------------------------------------------------
    echo "Biha, Node #1"
    env-pg ~/issues/20740/node_1
    
    psql-biha-c "select biha.set_leader(1);"
    sleep 25
    psql-biha-c "select * from biha.status_v;"
    psql-c "truncate test;"
    
    log-pg
  }
}
```
```bash
# Вариант получения корки через Valgrind
{
  {
    source ${notes}/bash/func-pg.sh
  } 
  {
     env-pg ~/issues/20740/node_1
     gdb ${install}/bin/postgres ${data}/vgcore.110035
  }
}
```


```bash
ss -xlp | grep .s.PGSQL.
```


```bash
# https://jira.postgrespro.ru/browse/PGPRO-20749
{
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    echo "Ent ... "
    kill-pg 5432
    env-pg ~/issues/20740/ent
    # git-pg origin/20740-ent-17
    git-pg 87e5272014efbdf3bc923389bc852fd6212f4021
    # patch-pg ${notes}/patch/task/20740-v-fix-v1.patch
    # patch-pg ${notes}/patch/task/20740-v-fix-v4.patch
    install-pg 5432
    init-pg
    start-pg
  }
}
```


```sql
CREATE TABLE t(id int);
select * from pg_backend_pid();

-- kill -9 69464


DROP TABLE t;
select * from pg_backend_pid();
```


## PGPRO-PGPRO-18928



## PGPRO-20912


```bash
# https://jira.postgrespro.ru/browse/PGPRO-20749
{
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    echo "Ent ... "
    kill-pg 5432
    env-pg ~/issues/20912/ent
    # git-pg origin/20912-ent-master
    git-pg origin/20912-ent-19.1
    install-pg
    init-pg
    start-pg
  }
  cd ${build} && (
    echo "build : $(pwd)"

    # make installcheck -sj$(nproc) -C contrib/postgres_fdw

    # echo "installcheck : src/test/regress ... "
    make -sj$(nproc) -C src/test/regress installcheck
  
    # echo "installcheck : src/test/recovery ... "
    # make -sj$(nproc) -C src/test/recovery installcheck
  
    # Получаем выполнение тестов в несколько потоков, выводы об успехе делают микс.
    # echo "installcheck : src/test/* ... "
    # make -sj$(nproc) -C src/test/ installcheck
  
    # Получаем выполнение тестов в один поток
    # echo "installcheck : src/test/* ... "
    # make -s -C src/test/ installcheck
  )

  cd ${install} && (

    # Этап 1: Инициализация (создание таблиц)
    ./bin/pgbench -i postgres --fillfactor=10
  
    # Этап 2: Запуск теста
    # ./bin/pgbench -j$(nproc) -c 10 -t 50 -P 10 postgres
    ./bin/pgbench -j$(nproc) -c 10 -T 360 -P 60 postgres
  )

  psql-c "VACUUM;"

  stop-pg
  cd ${home}
}
```

## PGPRO-20933

```text
Option
 --enable-coverage \
need
sudo dnf install lcov -y
```

```bash
{
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    echo "Ent ... "
    kill-pg
    env-pg ~/issues/20933/ent
    # git-pg fe50a2c6083eaf09c5c62c9d3f7e24f5192267f0
    # patch-pg ${notes}/patch/task/20933-v-assert-v4.patch    
    # git-pg origin/ent-master
    git-pg origin/std-master
    # git-pg 92690262927699e893fed310fe26621d4e0f1e37
    # git-pg origin/master
    patch-pg ${notes}/patch/task/20933-v-assert-v5.patch
    install-pg-v2
  }
  {
    mkdir -p ${repo}/../pgreplay
    cd ${repo}/../pgreplay && (
      echo "repo pgreplay : $(pwd)"
      hub1='git@github.com:laurenz/pgreplay.git'
      hub2='https://github.com/laurenz/pgreplay.git'
      (ls -A . 1>/dev/null 2>&1) && (
        test -z "$(ls -A . )" && (
          git clone ${hub1} . || git clone ${hub2} .
        )
      )
      git clean -dfxq
      git reset --hard
      echo "configure ..."
      ./configure --prefix=$(pwd) --quiet
      echo "make ..."
      make -sj$(nproc)
      make -sj$(nproc) install
    )
  }
  {
    i=0
    while true; do
      token_time=$(date +%s.%6N)
      stop-pg-v2
      rm -rf ${data} || true
      init-pg-v2
       set-conf-v2 "log_line_prefix:'%m [%p] XID:[(%x)] VTXID:%v '"
       set-conf-v2 "log_min_messages:debug5"
       set-conf-v2 "log_min_error_statement:debug5"
       set-conf-v2 "log_statement:'all'"
       set-conf-v2 "log_connections:on"
       set-conf-v2 "log_disconnections:on"
       set-conf-v2 "log_lock_waits:on"
       set-conf-v2 "log_lock_failures:on"
       # set-conf-v2 "log_line_prefix:'%m|%u|%d|%c|'"
       set-conf-v2 "lock_timeout:'5s'"
       set-conf-v2 "enable_async_append:'off'"
       set-conf-v2 "enable_bitmapscan:'off'"
       set-conf-v2 "enable_distinct_reordering:'on'"
       set-conf-v2 "enable_gathermerge:'off'"
       set-conf-v2 "enable_group_by_reordering:'off'"
       set-conf-v2 "enable_hashagg:'on'"
       set-conf-v2 "enable_hashjoin:'on'"
       set-conf-v2 "enable_incremental_sort:'off'"
       set-conf-v2 "enable_indexonlyscan:'off'"
       set-conf-v2 "enable_indexscan:'off'"
       set-conf-v2 "enable_material:'on'"
       set-conf-v2 "enable_mergejoin:'on'"
       set-conf-v2 "enable_nestloop:'off'"
       set-conf-v2 "enable_parallel_append:'off'"
       set-conf-v2 "enable_parallel_hash:'off'"
       set-conf-v2 "enable_partitionwise_aggregate:'on'"
       set-conf-v2 "enable_partitionwise_join:'off'"
       set-conf-v2 "enable_partition_pruning:'off'"
       set-conf-v2 "enable_presorted_aggregate:'on'"
       # set-conf-v2 "enable_self_join_elimination:'on'"
       set-conf-v2 "enable_seqscan:'on'"
       set-conf-v2 "enable_sort:'on'"
       set-conf-v2 "enable_tidscan:'on'"
       # set-conf-v2 "escape_string_warning:'on'"
       set-conf-v2 "extra_float_digits:'-2'"
       set-conf-v2 "full_page_writes:'on'"
       set-conf-v2 "geqo:'off'"
       set-conf-v2 "geqo_effort:'8'"
       set-conf-v2 "geqo_generations:'6445'"
       set-conf-v2 "geqo_pool_size:'32438'"
       set-conf-v2 "geqo_seed:'0.122021'"
       set-conf-v2 "geqo_selection_bias:'1.561011'"
       set-conf-v2 "geqo_threshold:'7257'"
       set-conf-v2 "jit:'on'"
       set-conf-v2 "jit_above_cost:'21935629555903669922116727820329931800881483196827845323733036659180950121378418253218871777369135100228341375386094082479902424738015000447729915511681667345966412598187309889109631927567117074560165431301155437646519724597747283421413525454862285941901797618954339340894594793492535936293071230271039209472.000000'"
       set-conf-v2 "jit_dump_bitcode:'off'"
       set-conf-v2 "jit_expressions:'off'"
       set-conf-v2 "jit_inline_above_cost:'21935629555903669922116727820329931800881483196827845323733036659180950121378418253218871777369135100228341375386094082479902424738015000447729915511681667345966412598187309889109631927567117074560165431301155437646519724597747283421413525454862285941901797618954339340894594793492535936293071230271039209472.000000'"
       set-conf-v2 "jit_optimize_above_cost:'21935629555903669922116727820329931800881483196827845323733036659180950121378418253218871777369135100228341375386094082479902424738015000447729915511681667345966412598187309889109631927567117074560165431301155437646519724597747283421413525454862285941901797618954339340894594793492535936293071230271039209472.000000'"
       set-conf-v2 "jit_profiling_support:'off'"
       set-conf-v2 "jit_provider:'llvmjit'"
       set-conf-v2 "jit_tuple_deforming:'off'"
       set-conf-v2 "join_collapse_limit:'13220'"
       # set-conf-v2 "enable_background_freezer:off"
       # set-conf-v2 "bgfreezer_log:1"
       # set-conf-v2 "bgfreezer_pages_per_rel_to_clean:0"
      start-pg
      
      
      cd ${build} && (
        echo "_"
        # make -sj$(nproc) -C src/test/regress installcheck
        # psql-f ${repo}/src/test/regress/sql/temp.sql
      )  
        
      # v1  
      psql-c "
        select version();
        CREATE SCHEMA test_schema1;
        CREATE TABLE test_schema1.test_table (id int);

        insert into test_schema1.test_table select g FROM generate_series(1, 300000) g;"
        
      for j in `seq 1`;do
        # Запуск сервера должен быть под тем пользователем/ролью под которой писался лог для реплая
        # либо заменить пользователя в повторяемых логах на пользователя созданного по умолчанию при создании сервера
        LD_LIBRARY_PATH=${install}/lib  ${repo}/../pgreplay/bin/pgreplay -h localhost -p 5432 -D postgres -U jomikk ${repo}/../logfile;
      done
      
      for j in `seq 100`;do
        psql-c "
          set search_path to public;
          do \$\$
              begin
                  for i in 1..1 loop
                          perform * from generate_series(1, 1);
                      end loop;
              end \$\$;
          select count(*) from test_schema1.test_table;" &
          
        psql-c "
          select set_config('search_path', 'test_schema1', false);
          do \$\$
              begin
                  for i in 1..1 loop
                          perform * from generate_series(1, 1);
                      end loop;
              end \$\$;
          select count(*) from test_table;" &
      done  
      wait 
      
      cp ${data}/postgresql.log ${repo}/../upload/postgresql_${token_time}.log
      
        # v2   
        # psql-c "select * from pg_config;"
        # psql-f "${notes}/upload/20933/20933_init"
        # for ((count=1; count <= 1; count++))
        # do
        #   echo "Step ${count}"
        #   psql-f "${notes}/upload/20933/20933_2" &
        #   psql-f "${notes}/upload/20933/20933_1" &
        #   psql-f "${notes}/upload/20933/20933_2" &
        #   psql-f "${notes}/upload/20933/20933_2" &
        #   wait
        # done
        # echo "End of test"
 
      # v3
      # cd ${build} && (
      #   psql-c "
      #     /*+ Set(cpu_tuple_cost 0.013) Set(cpu_operator_cost 0.01) */
      #     CREATE SCHEMA autopart_schema;
      #     CREATE SCHEMA user_schema;
      #     /*+ Set(min_parallel_table_scan_size 1GB) Set(enable_indexscan on) */
      #     CREATE EXTENSION pgpro_autopart SCHEMA autopart_schema;"
      #   
      #   psql-c "
      #     /*+ Set(parallel_tuple_cost 0.523) NoIndexScan(user_schema.t_month) Rows(user_schema.t_month *653) */
      #     CREATE TABLE user_schema.t_month (dt date PRIMARY KEY, t text) PARTITION BY RANGE (dt);"
      #           
      #   psql-c "
      #     DO  \$\$
      #     BEGIN
      #       FOR i IN 1..15 LOOP
      #         SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');
      #       END LOOP;
      #     END  \$\$;" &
      #     
      #   psql-c "
      #     DO  \$\$
      #     BEGIN
      #       FOR i IN 1..15 LOOP
      #         SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');
      #       END LOOP;
      #     END  \$\$;" &
      #     
      #   wait  
      # )
      
      sleep 5
      
      i=$((i + 1))
      since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
      # if coredumpctl --no-pager --since="${since_time}" --until="now" && grep -q "SearchPathMatchesCurrentEnvironment" ${log} ; then
      if coredumpctl --no-pager --since="${since_time}" --until="now" ; then
        {
          echo ">"
          git -C ${repo} --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}"
          coredumpctl --no-pager --since="${since_time}" --until="now"
          echo "step : ${i}, time : ${since_time} - $(date +'%Y-%m-%d %H:%M:%S')"
        } >> ~/20933.log
        break
      fi
      echo ">"
      echo "step : ${i}, time : ${since_time} - $(date +'%Y-%m-%d %H:%M:%S')"
      echo "------------------------------------------------------------"
      echo
    done
  }
  cd ${home}
}
# coredumpctl --no-pager --since="20 minutes ago" --until="now"
```
```text
frame <n>
print *plansource
print plansource->is_valid
print plansource->search_path
```


```text
Replay statistics
=================

Speed factor for replay: 1.000
Total run time: 1 minutes 4.136 seconds
Maximum lag behind schedule: 51 seconds
Calls to the server: 532
(8.295 calls per second)
Total number of connections: 18
Maximum number of concurrent connections: 7
Average number of concurrent connections: 0.907
Average session idle percentage: 4.103%
SQL statements executed: 380
(67 or 17.632% of these completed with error)
Maximum number of concurrent SQL statements: 6
Average number of concurrent SQL statements: 0.870
Average SQL statement duration: 0.113 seconds
Maximum SQL statement duration: 55.205 seconds
Statement duration histogram:
  0    to 0.02 seconds: 98.790%
  0.02 to 0.1  seconds: 1.008%
  0.1  to 0.5  seconds: 0.000%
  0.5  to 2    seconds: 0.000%
     over 2    seconds: 0.202%
step : 2, time : 2026-09-18 13:21:50

```

```text
background freezer
    set-conf "log_line_prefix:'%m [%p] XID:[(%x)] VTXID:%v '"
    set-conf "log_min_messages:debug5"
    set-conf "log_min_error_statement:debug5"
    set-conf "log_statement:'all'"
    set-conf "log_connections:on"
    set-conf "log_disconnections:on"
    set-conf "log_lock_waits:on"
    set-conf "log_lock_failures:on"
    set-conf "wal_compression:on"
    set-conf "log_replication_commands:on"
    # set-conf "ignore_invalid_pages:on"
    # set-conf "autovacuum:off"
    set-conf "enable_background_freezer:on"
    set-conf "bgfreezer_log:1"
    set-conf "bgfreezer_pages_per_rel_to_clean:0"

cat >> ${data}/postgresql.auto.conf <<'EOF'
lock_timeout = '5s'
enable_async_append = 'off'
enable_bitmapscan = 'off'
enable_distinct_reordering = 'on'
enable_gathermerge = 'off'
enable_group_by_reordering = 'off'
enable_hashagg = 'on'
enable_hashjoin = 'on'
enable_incremental_sort = 'off'
enable_indexonlyscan = 'off'
enable_indexscan = 'off'
enable_material = 'on'
enable_mergejoin = 'on'
enable_nestloop = 'off'
enable_parallel_append = 'off'
enable_parallel_hash = 'off'
enable_partitionwise_aggregate = 'on'
enable_partitionwise_join = 'off'
enable_partition_pruning = 'off'
enable_presorted_aggregate = 'on'
enable_self_join_elimination = 'on'
enable_seqscan = 'on'
enable_sort = 'on'
enable_tidscan = 'on'
escape_string_warning = 'on'
extra_float_digits = '-2'
full_page_writes = 'on'
geqo = 'off'
geqo_effort = '8'
geqo_generations = '6445'
geqo_pool_size = '32438'
geqo_seed = '0.122021'
geqo_selection_bias = '1.561011'
geqo_threshold = '7257'
jit = 'on'
jit_above_cost = '21935629555903669922116727820329931800881483196827845323733036659180950121378418253218871777369135100228341375386094082479902424738015000447729915511681667345966412598187309889109631927567117074560165431301155437646519724597747283421413525454862285941901797618954339340894594793492535936293071230271039209472.000000'
jit_dump_bitcode = 'off'
jit_expressions = 'off'
jit_inline_above_cost = '21935629555903669922116727820329931800881483196827845323733036659180950121378418253218871777369135100228341375386094082479902424738015000447729915511681667345966412598187309889109631927567117074560165431301155437646519724597747283421413525454862285941901797618954339340894594793492535936293071230271039209472.000000'
jit_optimize_above_cost = '21935629555903669922116727820329931800881483196827845323733036659180950121378418253218871777369135100228341375386094082479902424738015000447729915511681667345966412598187309889109631927567117074560165431301155437646519724597747283421413525454862285941901797618954339340894594793492535936293071230271039209472.000000'
jit_profiling_support = 'off'
jit_provider = 'llvmjit'
jit_tuple_deforming = 'off'
join_collapse_limit = '13220'
EOF


переделать по примеру: 
    
set-conf-v2 "lock_timeout:'5s'"

```






```bash
# Main test PGPRO-21172
{
  export sandbox=~/test/20270
  export checkout=d40366398ec24edc04f533ab5f1ad77f3982688b;
  # origin/ent-18.7.0;
  export master=5432
  export slave=54321
  
  # -----------------------------------------------------------------------------
  # Function
  # -----------------------------------------------------------------------------
  kill-pg() {
    local port="${1:-5432}"
    local pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    echo "kill-pg ..."
    [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
  }
  env-pg() {
    export repo="${1:-~}";
    export build=${repo}/build;
    export install=${build}/install;
    export data=${install}/data;

    export log=${data}/postgresql.log;
    export conf=${data}/postgresql.conf;

    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    export home=$(pwd);
    mkdir -p ${repo};
  }
  git-pg() {
    # $1 - Switch branches or commits.
    # $2 - Options of the additional action
    # -------------------------------------------------------
    cd ${repo} && (
      hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
      hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
      echo "repo : $(pwd)"
      (ls -A . 1>/dev/null 2>&1) && (
        test -z "$(ls -A . )" && (
          git clone ${hub1} . || git clone ${hub2} .
        )
      )
      local opts=${2:-'-crf'}
      [[ "${opts}" =~ [cC] ]] && git clean -dfxq
      [[ "${opts}" =~ [rR] ]] && git reset --hard
      [[ "${opts}" =~ [fF] ]] && git fetch --all
      local checkout=${1:-"origin/master"}
      git rev-parse --verify "${checkout}" >/dev/null 2>&1 && (
        git checkout -f "${checkout}"
        git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        mkdir -p ${build}
      ) || echo "${checkout} is not verify"
    )
    cd ${home}
  }
  patch-pg() {
    local patch="${1:-/tmp/empty.patch}"
    test -d "${repo}" && (
      : >/tmp/empty.patch
      test -f "${patch}" && (
        git -C ${repo} apply --check --allow-empty "${patch}" && (
          git -C ${repo} apply --allow-empty "${patch}" && echo "git apply ${patch}"
        ) || exit 0
      )
    )
  }
  install-pg() {
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-D_GNU_SOURCE -DTRACE_BGFREEZER=1" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
         --prefix="${install}" \
         --with-pgport="${port}" \
         --enable-debug \
         --enable-cassert \
         --enable-tap-tests \
         --quiet
         # --enable-pgpro-tune --enable-svt5 \
         # --enable-injection-points \
      echo "install ..."
      make -sj$(nproc) install-world-bin
      # make -sj$(nproc) install
    )
    cd ${home}
  }
  install-pg-O2() {
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O2 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-D_GNU_SOURCE -DTRACE_BGFREEZER=1 -D_FORTIFY_SOURCE=3" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
         --prefix="${install}" \
         --with-pgport="${port}" \
         --enable-svt5 --enable-injection-points --enable-crash-info --enable-cassert --enable-debug --enable-tap-tests --disable-cassert --enable-pgpro-tune \
         --quiet
      echo "install ..."
      make -sj$(nproc) install-world-bin
    )
    cd ${home}
  }
  init-pg() {
    cd ${install} && ./bin/initdb -D ${data} -k 2> initdb.log
    cd ${home}
  }
  start-pg() {
    cd ${install} && ./bin/pg_ctl start -D ${data} -l ${log}
    cd ${home}
  }
  stop-pg() {
    cd ${install} && ./bin/pg_ctl stop -D ${data}
    cd ${home}
  }
  set-conf() {
    input="${1:-"error:off"}"
    IFS=':' read -r guc value <<< ${input}
    echo "Try set guc : ${guc} with value : ${value}"
    if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]]
    then
      echo "${guc} = ${value}" >> ${conf}
    else
      sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}
    fi
    echo "Check guc (by ${conf})"
    sed -n "/^#\?${guc}/{=;p}" ${conf}
  }
  psql-c() {
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -X -q -c "$2"
    cd ${home}
  }  
  psql-tAq() {   
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -t -A -q -c "$2"
    cd ${home}
  }

  for func in kill-pg env-pg git-pg patch-pg install-pg install-pg-O2 \
              start-pg stop-pg set-conf psql-c psql-tAq; do
    export -f "${func}"
  done
  
  # ccache --clear --zero-stats
  # wait
  # ccache -s | tee -a ~/test.output

  echo "# ============================================================ #"
  echo "Test item : 1, [$(date +'%Y-%m-%d %H:%M:%S.%3N')]" | tee -a ~/test.output
  
  # -----------------------------------------------------------------------------
  # Create
  # -----------------------------------------------------------------------------
  token_time=$(date +%s.%6N)
  killall postgres
  {
    echo "Master, Create."
    # -------------------------------------------------------
    kill-pg ${master}
    env-pg ${sandbox}/master
    git-pg ${checkout}
    git --no-pager -C ${repo} log -n 1 --date=iso --pretty=format:"${gitmsg}" | tee -a ~/test.output
    # patch-pg ${notes}/patch/task/20270-v-shared-assert-1.patch
    install-pg ${master}
    # install-pg-O2 ${master}
    init-pg
    set-conf "log_line_prefix:'%m [%p] XID:[(%x)] VTXID:%v '"
    # set-conf "log_min_messages:debug5"
    # set-conf "log_min_error_statement:debug5"
    # set-conf "log_statement:'all'"
    # set-conf "log_connections:on"
    # set-conf "log_disconnections:on"
    # set-conf "log_lock_waits:on"
    # set-conf "log_lock_failures:on"
    # set-conf "wal_compression:on"
    # set-conf "log_replication_commands:on"
    # set-conf "ignore_invalid_pages:on"
    # set-conf "autovacuum:off"
    # set-conf "enable_background_freezer:on"
    # set-conf "bgfreezer_log:1"
    # set-conf "bgfreezer_pages_per_rel_to_clean:0"
    set-conf "wal_level:logical"
    start-pg
    psql-c ${master} "
      create role replicator with login replication;
      show data_directory;
      select version();
      show pgpro_build;"
      
    psql-c ${master} "
      show wal_level ;
      CREATE TABLE test_replica_identity6 (id int);
      INSERT INTO test_replica_identity6 VALUES (1), (NULL);
      ALTER TABLE test_replica_identity6 ADD CONSTRAINT id_nn NOT NULL id NOT VALID;
      CREATE UNIQUE INDEX test_replica_identity6_idx ON test_replica_identity6 (id);
      DELETE FROM test_replica_identity6 WHERE id IS NULL;"
  }
  {
    echo "Slave #1, Create"
    # -------------------------------------------------------
    kill-pg ${slave}
    env-pg ${sandbox}/slave1
    git-pg ${checkout}
    install-pg ${slave}
    # install-pg-O2 ${slave}
    init-pg
    rm -rf ${data}/*
    ${install}/bin/pg_basebackup \
      --host=localhost \
      --port=${master} \
      --username=replicator \
      --pgdata="${data}" \
      --format=plain \
      --wal-method=stream \
      --write-recovery-conf \
      --create-slot \
      --slot=slave1 \
      --progress \
      --verbose
    start-pg
    psql-c ${slave} "
      show pgpro_build;
      show data_directory;  
      select pg_is_in_recovery();"
  }
  {
    echo "Master, Check Replication"
    # -------------------------------------------------------
    env-pg ${sandbox}/master
    psql-c ${master} "select application_name, sync_state, state FROM pg_stat_replication;"
    echo "[Elapsed Create, sec]: $(echo "scale=6; $(date +%s.%6N) - ${token_time}" | bc)." | tee -a ~/test.output
    echo
  }
  # -----------------------------------------------------------------------------
  # Test
  # -----------------------------------------------------------------------------
  {
    echo "Slave #1, Setup."
    # -------------------------------------------------------
    env-pg ${sandbox}/master
    
    cd ${build} && (
      # Выполнение тестов в несколько потоков, выводы делает микс.
      echo "installcheck : src/test/regress ... "
      make -s -C src/test/regress installcheck
      
      # echo "check : src/test/* ... "
      # make -sj$(nproc) -C src/test/ check 
      # make -s -C src/test/ check 
      # make -s check
      # echo "check : src/test/recovery ... "
      # make -s -C src/test/recovery check
    )
    psql-c ${master} "
      show wal_level ;
      CREATE TABLE test_replica_identity6 (id int);
      INSERT INTO test_replica_identity6 VALUES (1), (NULL);
      ALTER TABLE test_replica_identity6 ADD CONSTRAINT id_nn NOT NULL id NOT VALID;
      CREATE UNIQUE INDEX test_replica_identity6_idx ON test_replica_identity6 (id);
      DELETE FROM test_replica_identity6 WHERE id IS NULL;"
  }

  {
    echo "Slave #1, Stop."
    # -------------------------------------------------------
    env-pg ${sandbox}/slave1
    stop-pg
  
    echo "Master, Stop."
    # -------------------------------------------------------  
    env-pg ${sandbox}/master
    stop-pg
  }
}
```
```bash
{
  ss -xlp | grep .s.PGSQL.
  ps aux | grep -E "[b]ackground freezer"
  coredumpctl --no-pager --since="25 minutes ago"
  # coredumpctl --no-pager --since=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S') --until="now"
  ps ax -o pid,cmd | grep  "[b]ackground freezer" | sed 's/^ *\([0-9]*\).*/\1/' | xargs -I {} sh -c 'echo "PID: {}"; cat /proc/{}/status | grep -E "VmRSS|VmSize|VmPeak"'
}
```


```text

 - d40366398ec (HEAD) Merge remote-tracking branch 'origin/ent-18.6' into ent-18.7.0
7d30208a8c3 (origin/20623-ent-18.7.0) Merge remote-tracking branch 'origin/20623-ent-18.6' into 20623-ent-18.7.0
00ffba68c48 Merge remote-tracking branch 'origin/std-18.7.0' into 20623-ent-18.7.0
6395a6d25ae Merge remote-tracking branch 'origin/20623-ent-18.6' into 20623-ent-18.7.0
2b297d4643d Merge remote-tracking branch 'origin/20623-std-18.7.0' into 20623-ent-18.7.0
a4a18038f2d Merge remote-tracking branch 'origin/20623-ent-18.6' into 20623-ent-18.7.0
  cdc3f55df7a (origin/20270-ent-18.7.0) Merge remote-tracking branch 'origin/20270-ent-18.6' into 20270-ent-18.7.0
da7b21bf476 Merge remote-tracking branch 'origin/20270-ent-18.6' into 20270-ent-18.7.0
3de78005ae4 Merge remote-tracking branch 'origin/20270-ent-18.6' into 20270-ent-18.7.0
 ? 4fe70b104f8 Merge remote-tracking branch 'origin/ent-18.6' into ent-18.7.0
a2e2e2ebdcf [PGPRO-20558] Merge branch '20558-ent-18.6' into 20558-ent-18.7.0
e491a09fcdf (origin/20516-ent-18.7.0) Merge remote-tracking branch 'origin/20516-ent-18.6' into 20516-ent-18.7.0
cf383a71195 (origin/17780-ent-18.7.0-merge) [PGPRO-17780] Merge branch '17780-ent-18.6-merge' into 17780-ent-18.7.0-merge
378c809b68b (origin/20337-ent-18.7.0-merge) Merge branch '20337-ent-18.6-merge' into 20337-ent-18.7.0-merge
b5b5991cbe3 (origin/20540-ent-18.7.0) Merge remote-tracking branch 'origin/20540-std-18.7.0' into 20540-ent-18.7.0
f335079651b Merge remote-tracking branch 'origin/std-18.6' into ent-18.6
6c48de8f00e [DOC][PGPRO-20033] Update the biha-solution doc in accordance with the new config
eaf10926892 (origin/19250-ent-18.6-merge) [PGPRO-19250] Fix CREATE PACKAGE wrapping
 - c2ac6304a25 (origin/20293-ent-18.6) Merge remote-tracking branch 'origin/ent-18.6' into 20293-ent-18.6
30c522bd579 Merge remote-tracking branch 'origin/19630-ent-18' into 20293-ent-18.6
3973efdd572 Merge remote-tracking branch 'origin/19316-ent-18' into 20293-ent-18.6
2284a14549e Merge remote-tracking branch 'origin/17351-ent-18' into 20293-ent-18.6
1035d53abf7 Merge remote-tracking branch 'origin/19841-ent-18' into 20293-ent-18.6
0a556bbe57a Merge remote-tracking branch 'origin/19054-ent-18.5' into 20293-ent-18.6
0a8caa06fe2 Merge remote-tracking branch 'origin/std-18.6' into 20293-ent-18.6
46d2c2826f1 [DOC][PGPRO-20043] Update mysql_fdw Wording and Titles
8b10e045be4 (origin/18888-ent-18.6-08-merge-request) Merge remote-tracking branch 'origin/18888-std-18.6-07-merge-16677-18926-pgws-queryenv' into 18888-ent-18.6-08-merge-request
511fdc398f5 [PGPRO-18888] Turn some tests off
382e07504f9 Merge branch '18888-std-18.6-07-merge-16677-18926-pgws-queryenv' into 18888-ent-18.6-08-merge-request
820bbe5bee1 [DOC][PGPRO-19205]Describe using aqo with AQE
89dab4c3db3 [DOC][PGPRO-20146]Fix name in pgpro_temp_stats example
85c86320840 [DOC][PGPRO-20146]Update pgpro_temp_stats example
9ec659d998a (origin/2026-08-20-ent-18.6) Merge remote-tracking branch 'origin/ent-18.6' into 2026-08-20-ent-18.6
737ee05a736 Merge branch '2026-08-20-std-18.6' into 2026-08-20-ent-18.6
19734cf0762 (origin/20207-ent-18.6) Merge remote-tracking branch 'origin/20207-std-18.6' into 20207-ent-18.6
aa2e7b77867 Merge remote-tracking branch 'origin/ent-18.6' into 20207-ent-18.6
117e606a1fd Merge remote-tracking branch 'origin/ent-18.6.0' into 20207-ent-18.6
826d755d506 Merge remote-tracking branch 'origin/20347-ent-18.6' into 20207-ent-18.6
63af127aed5 Merge remote-tracking branch 'origin/19293-ent-18.5' into 20207-ent-18.6
47f277018f6 Merge remote-tracking branch 'origin/18123-ent-18' into 20207-ent-18.6
17690e619a7 Merge remote-tracking branch 'origin/18450-ent-18' into 20207-ent-18.6
ba5e5835968 Merge remote-tracking branch 'origin/19338-ent-18.5' into 20207-ent-18.6
60d4e506251 Merge remote-tracking branch 'origin/19337-ent-18' into 20207-ent-18.6
0ac0ef8a964 Merge remote-tracking branch 'origin/18968-ent-18.5' into 20207-ent-18.6
e365565501b [DOC][PGPRO-19616] Update product version in release notes for 18.6
1f550129ae5 [DOC][PGPRO-18868]Update aqo.dsm_size_max parameter
10c214e413f [DOC][PGPRO-19075]Add info about using pgpro_multiplan for queries with hints
d5dc9180357 [DOC][PGPRO-18453]Add example of using pgpro_multiplan template plans
7d41e2bfbe9 [DOC][PGPRO-20080]Add info to pgpro_multiplan about storing and using plans
31b2b081bfc (origin/20073-ent-18.6) Merge remote-tracking branch 'origin/20073-std-18.6' into 20073-ent-18.6
bdebfcdb970 Merge remote-tracking branch 'origin/19927-ent-18' into 20073-ent-18.6
8af99b96f1b PGPRO-20073, PGPRO-5348: fix copy2.notemp.*diffs for 023_regress_notemp.pl
6a252893e11 Merge remote-tracking branch 'origin/18241-ent-18' into 20073-ent-18.6
e44ff6f79f3 Merge remote-tracking branch 'origin/19816-ent-18' into 20073-ent-18.6
3cfe9e6dc8b Merge remote-tracking branch 'origin/19534-ent-18' into 20073-ent-18.6
260e9713c73 Merge remote-tracking branch 'origin/PGPRO-17801-ent-18.5-merge' into 20073-ent-18.6
debdaa33d4e Merge remote-tracking branch 'origin/5348-ent-18' into 20073-ent-18.6
357ba64f8fb Merge remote-tracking branch 'origin/19468-ent-18' into 20073-ent-18.6
652a93cebc5 (origin/18025-ent-18) PGPRO-18025: Support a list of relations in multi_segment_relname
a5e34811208 [DOC][PGPRO-19442] Fix duplicate descriptions for biha_monitor_user and pg_monitor
971a4108eaa [DOC][PGPRO-18596] Add information about new KVik counters and update release notes
b5b3ed71059 [DOC][PGPRO-19566] Add information about proxima and remove duplicate BiHA description in the High Availability section
d711d7066c9 [DOC][PGPRO-16876][PGPRO-18540][PGPRO-19285]Update pgpro_temp_stats docs
73208f0c041 [DOC][PGPRO-18453]Add example of using pgpro_multiplan template plans
 - 974e2acfcee (origin/20327-ent-18.6-doc-fix) PGPRO-20327: remove conflict marker from biha doc
e582ad73a78 Merge remote-tracking branch 'origin/std-18.6' into ent-18.6
fc9e94a6321 (origin/18747-ent-18.6) [PGPRO-18747]: add TDE, In-Memory Catalog GUC groups
549dbfe16ef PGPRO-19580 fix autoprepare_memory_limit
cc2573440c7 (origin/PGPRO-19600-ent-18.6) [PGPRO-19600] Improve joinsel calculation in case of subqueries with distinctness
efe81fa02d1 [PGPRO-19600] Refactor use_multicolumn_statistic
d2a4e2ac9f1 [DOC][PGPRO-20043] Add mysql_fdw documentation
adc6363b90c (origin/20073-ent-18.6-2026-08-12) Merge remote-tracking branch 'origin/20073-std-18.6-2026-08-12' into 20073-ent-18.6-2026-08-12
81ed3ab5e3c Merge remote-tracking branch 'origin/ent-18.6' into 20073-ent-18.6-2026-08-12
abd58043a36 Merge remote-tracking branch 'origin/20073-std-18.6-2026-08-12' into 20073-ent-18.6-2026-08-12
b5ab460ece4 Merge remote-tracking branch 'origin/20073-ent-18.6.0-2026-08-12' into 20073-ent-18.6-2026-08-12
ff58b1ea6f1 (origin/ent-18.5, origin/20073-ent-18.5-2026-08-11) Merge remote-tracking branch 'origin/20073-std-18.5-2026-08-11' into 20073-ent-18.5-2026-08-11
da63382bc30 PGPRO-20073: add "\." after "COPY FROM STDIN" commands that we expect to fail
01305f7fe28 Merge remote-tracking branch 'origin/20073-ent-18.5.0-2026-08-11' into 20073-ent-18.5-2026-08-11
4f5ee00d66e Merge branch '20073-std-18.5-2026-08-11' into 20073-ent-18.5-2026-08-11
3523580c2b3 Merge remote-tracking branch 'origin/20073-ent-18.5.0-2026-08-11' into 20073-ent-18.5-2026-08-11
8561ad02062 [DOC][PGPRO-16524]Describe pulling up EXISTS subqueries
209b34f001b (origin/20073-ent-18.5-2026-08-10) Merge remote-tracking branch 'origin/20073-std-18.5-2026-08-10' into 20073-ent-18.5-2026-08-10
d18cc610a0b Merge remote-tracking branch 'origin/ent-18.5' into 20073-ent-18.5-2026-08-10
3e9ba6575a0 Merge branch '20073-std-18.5-2026-08-10' into 20073-ent-18.5-2026-08-10
c6d4daaec38 Merge remote-tracking branch 'origin/20073-ent-18.5.0-2026-08-10' into 20073-ent-18.5-2026-08-10
1d9a367882a [DOC][PGPRO-19163]Update info about OS and add RN
bba6a4f0174 (origin/19784-ent-18.5) Merge remote-tracking branch 'origin/ent-18.5.0' into 19784-ent-18.5
9ad7b8aade6 Merge remote-tracking branch 'origin/19784-std-18.5' into 19784-ent-18.5
b3e8c372af1 Merge remote-tracking branch 'origin/ent-18.5' into 19784-ent-18.5
1bd65239e33 PGPRO-19784, PGPRO-18827: fix _mdfd_lazyopenseg function after merge
c3523eee921 Merge remote-tracking branch 'origin/19784-std-18.5' into 19784-ent-18.5
39bd89f5cba Merge branch '19784-std-18.5' into 19784-ent-18.5
7aef3e13afa Merge remote-tracking branch 'origin/19784-ent-18.5.0' into 19784-ent-18.5
b65ef97bacd Merge remote-tracking branch 'origin/18149-ent-18.5-merge' into 19784-ent-18.5
0753e70f210 Merge remote-tracking branch 'origin/17919-ent-18.5-merge' into 19784-ent-18.5
71eefccb039 Merge remote-tracking branch 'origin/19063-ent-18' into 19784-ent-18.5
bdbb42c6f8a Merge remote-tracking branch 'origin/19651-ent-18' into 19784-ent-18.5
ff87dfec49e Merge remote-tracking branch 'origin/20049-ent-18.5' into 19784-ent-18.5
a2eace0e1a3 [DOC] [PGPRO-19653] Update installation instructions for 1C Enterprise
dd82e892719 [DOC] [PGPRO-18066] Add release notes for PGPRO-18065
50ba1907abb [DOC][PGPRO-19625]Remove note about end of support for OS
372a88c4e1c [DOC] [PGPRO-18066] Describe the bgfreezer_max_msg_size and bgfreezer_min_send_size configuration parameters
d1210aeb6f8 (origin/19592-ent-18.5) PGPRO-19592 Merge remote-tracking branch 'origin/19592-std-18.5' into 19592-ent-18.5
a2af343917b PGPRO-19592 Merge remote-tracking branch 'origin/ent-18.5' into 19592-ent-18.5
192f133a5fd PGPRO-19592 Merge remote-tracking branch 'origin/19592-std-18.5' into 19592-ent-18.5
b52411bd5ed PGPRO-19592 Merge remote-tracking branch 'origin/19592-ent-18.5.0' into 19592-ent-18.5
c695c8cbfa3 PGPRO-19592 Merge remote-tracking branch 'origin/ent-18.5' into 19592-ent-18.5
6822e705780 PGPRO-19592 Merge remote-tracking branch 'origin/19370-ent-18' into 19592-ent-18.5
8793d904d42 PGPRO-19592 Merge remote-tracking branch 'origin/12050-ent-18' into 19592-ent-18.5
ca1ff22a7d9 PGPRO-19592 Merge remote-tracking branch 'origin/18938-ent-18' into 19592-ent-18.5
dcf9495e932 (origin/18145-ent-18.5-merge) [PGPRO-18145] Add GUC enable_security_officer (true by default) Tags:sec_officer
0072a9f5ca0 [PGPRO-19310] Stabilize pgpro_queue tests.
6554c6fec9e [PGPRO-19310] Make pgpro_queue.database_with_managed_retry parameter deprecated.
e154049126b (origin/PGPRO-18946-ent-18.5) [PGPRO-18946] Consider processed_groupClause and processed_distinctClause while checking joins uniqueness with subqueries
90ac29454bb [DOC][PGPRO-18499] Add release notes for proxima.kvik_ssl_port
bf378560034 [DOC][PGPRO-18499] Document the proxima.kvik_ssl_port guc
4ef632b65a7 (origin/PGPRO-19907-ent-18.5) Merge remote-tracking branch 'origin/PGPRO-19907-ent-18.5.0' into PGPRO-19907-ent-18.5
852f5126167 [DOC][PGPRO-18872] Document the proxima.add_ip_to_application_name parameter
cabc163e6c8 [DOC][PGPRO-19936] Amend a limitation about replication support in proxima
1c64b655656 (origin/PGPRO-16512-ent-18.5) [PGPRO-16512] Pull-up EXISTS subqueries with INNER JOINs
838f6c9d617 [PGPRO-16782] Filter catcache invals using TempRelOidCache
92500f5f936 (origin/19479-ent-18.5) Merge remote-tracking branch 'origin/ent-18.5' into 19479-ent-18.5
246f3dae648 Merge remote-tracking branch 'origin/19479-std-18.5' into 19479-ent-18.5
508e23af619 Merge remote-tracking branch 'origin/19479-ent-18.5.0' into 19479-ent-18.5
626f9de7050 Merge remote-tracking branch 'origin/19335-ent-18' into 19479-ent-18.5
cb3823be357 Merge remote-tracking branch 'origin/19108-ent-18' into 19479-ent-18.5
acba48c90f5 Merge remote-tracking branch 'origin/19584-ent-18' into 19479-ent-18.5
d82d40ba76e Merge remote-tracking branch 'origin/19260-ent-18' into 19479-ent-18.5
ca3d25d7291 Merge remote-tracking branch 'origin/18666-ent-18' into 19479-ent-18.5
b7c46a7d9d0 Merge remote-tracking branch 'origin/14540-ent-18.5-merge' into 19479-ent-18.5
120c65aae97 Merge remote-tracking branch 'origin/19274-ent-18.5' into 19479-ent-18.5
7fa8b3d1034 PGPRO-19612 autoprepare rework
5ca23dbc8b2 PGPRO-18150: add GUC pgpro_wrap
4cf1c313545 Merge branch 'PGPRO-19530-19195-std-18.5' into PGPRO-19530-19195-ent-18.5
56c00d92f00 (origin/PGPRO-19438-ent-18.5) [PGPRO-19438] Fix ambiguous sort ordering in join_predicate_pushdown tests
c1aafe5b3e5 [PGPRO-18614]: Add some adapted regression tests which use savepoints.
49b258e6330 [PGPRO-18614]: Add subtransactions support to the tempcat.
6b63ddb3670 [DOC][PGPRO-19616]Add dummy RN text for Enterprise 18.5.1
582e87c3633 Merge remote-tracking branch 'origin/ent-18.5.0' into ent-18.5
36b7c1bffd8 (origin/19590-ent-18.5) Merge remote-tracking branch 'origin/19590-std-18.5' into 19590-ent-18.5
b5abfc0b684 Merge remote-tracking branch 'origin/19590-ent-18.5.0' into 19590-ent-18.5
d277696e00f [PGPRO-18306] Add statistic views into the test_temp_memory_catalog extension.
961c9f5223f [PGPRO-18306, BENCH-976] Disable stats collector for temp tables if enable_temp_memory_catalog is enabled.
996f4aa1ef4 Merge remote-tracking branch 'origin/std-18.5' into ent-18.5
706f281fc29 (origin/19290-ent-18.5) Merge remote-tracking branch 'origin/19290-std-18.5' into 19290-ent-18.5
fcc356b7fcd Merge remote-tracking branch 'origin/19291-ent-18' into 19290-ent-18.5
ce96426438d Merge remote-tracking branch 'origin/18574-ent-18' into 19290-ent-18.5
289f71763a2 Merge remote-tracking branch 'origin/ent-18.4' into ent-18.5
5735efbbaba Merge remote-tracking branch 'origin/ent-18.4' into ent-18.5
74cfa306830 Merge remote-tracking branch 'origin/std-18.5' into ent-18.5
6c9d1e81665 [DOC] [PGPRO-19493] Edit description of the bgfreezer_log configuration parameter
8ab0d82a8ca [PGPRO-14385] Use AVX2 for calculating page checksums where available
6b28ad9e766 Merge remote-tracking branch 'origin/ent-18.4' into ent-18.5
1065af201b6 Merge remote-tracking branch 'origin/ent-18.4' into ent-18.5
fa9ce844437 Merge remote-tracking branch 'origin/std-18.5' into ent-18.5
a137f67d98c PGPRO-19417: Remove unstable and unwanted tests.
 - ac0139aa759 (origin/19179-ent-18.5) Merge remote-tracking branch 'origin/ent-18.5' into 19179-ent-18.5
309d969a4db Merge remote-tracking branch 'origin/19179-std-18.5' into 19179-ent-18.5
a9903ef6888 Merge remote-tracking branch 'origin/18065-ent-18' into 19179-ent-18.5
35acae03529 Merge remote-tracking branch 'origin/18463-ent-18' into 19179-ent-18.5
d303442e408 Merge remote-tracking branch 'origin/19099-ent-18.5' into 19179-ent-18.5
10abb6024aa (origin/18813-ent-18) Merge remote-tracking branch 'origin/ent-18.5' into 18813-ent-18
07377437bda Merge remote-tracking branch 'origin/ent-18.5' into 18813-ent-18
b0f6da15ece [PGPRO-18813] Added GUC-variable enable_atx
e1207a5cd3f (origin/18879-ent-18) [PGPRO-18879] Fix typo in pg_waldump help
6f5293c65e3 PGPRO-14244: Allow to use temporary tables on standbyes
501c3e9a79c [PGPRO-13696] Share temp memory catalog between leader and parallel workers.
48bd8dd094b [PGPRO-13696, PGPRO-17924]: Allow to create temporary composite types.
ce4fa25845f [PGPRO-13696, PGPRO-17924]: Remove the pgstat_count_heap_delete() function extra call
ea9f996bb92 (origin/18558-ent-18.4) [PGPRO-18558] Merge remote-tracking branch 'origin/ent-18.4' into 18558-ent-18.4
934ed8e8502 [PGPRO-18558] Merge remote-tracking branch 'origin/15507-ent-18' into 18558-ent-18.4
92febc6203c [PGPRO-18558] Merge remote-tracking branch 'origin/18398-ent-18' into 18558-ent-18.4
3c5702b4ce5 [PGPRO-18558] Merge remote-tracking branch 'origin/18507-ent-18' into 18558-ent-18.4
f35955c907b [PGPRO-18558] Merge remote-tracking branch 'origin/18356-ent-18' into 18558-ent-18.4
8379bdaddec [PGPRO-18558] Merge remote-tracking branch 'origin/17384-ent-18' into 18558-ent-18.4
23bbfde15e2 [PGPRO-18558] Merge remote-tracking branch 'origin/17891-ent-18' into 18558-ent-18.4
e399303268e [PGPRO-18558] Merge remote-tracking branch 'origin/PGPRO-11224-ent-18' into 18558-ent-18.4
a5a5ad3f7bc [PGPRO-18558] Merge remote-tracking branch 'origin/15002-ent-18' into 18558-ent-18.4
c0b9bfe46e3 [PGPRO-18558] Merge remote-tracking branch 'origin/17868-ent-18' into 18558-ent-18.4
255ba08921f [PGPRO-18558] Merge remote-tracking branch 'origin/PGPRO-16493-ent-18' into 18558-ent-18.4
bf5f580e4d2 [DOC][PGPRO-18093] Fix the SSL Configuration procedures in the  proxima doc
4bf362493cb [DOC][PGPRO-18093] Document support for the certificate authentication method in proxima
b2ce75220ba [DOC][PGPRO-18699] Remove workaround for using pg_probackup with biha
ec61218cf42 [DOC] Revert "[DOC][PGPRO-18093] Document support for the certificate authentication method in proxima"
a042938d75e [DOC][PGPRO-18093] Document support for the certificate authentication method in proxima
c43937e7cd5 [DOC][PGPRO-18424] Add information about the prepared statement storage functionality of proxima
e9937b6d6ac [DOC] [PGPRO-16835] Add release notes for PGPRO-14365
e89df4455fe [DOC] [PGPRO-17581] Add release notes for PGPRO-17504
4210c50194b (origin/2026-05-19-ent-18) Merge branch '2026-05-19-std-18' into 2026-05-19-ent-18
80dd29f6f5b Merge remote-tracking branch 'origin/18726-ent-18' into 2026-05-19-ent-18
d48a65ab56a Merge remote-tracking branch 'origin/std-18.4' into ent-18.4
e4f4d7d7a95 [REL] Set version to 18.4.1
167ad5f3742 (origin/18432-ent-18.4) Merge remote-tracking branch 'origin/18432-std-18.4' into 18432-ent-18.4
15fdab2a875 Merge remote-tracking branch 'origin/ent-18.4' into 18432-ent-18.4
b6384614a68 [PGPRO-18432] remove duplications in doc/src/sgml/ref/bihactl.sgml after merge
6c81433c7d1 Merge remote-tracking branch 'origin/18432-std-18.4' into 18432-ent-18.4
6509a18d753 Merge remote-tracking branch 'origin/18417-ent-18' into 18432-ent-18.4
855cd305afd Merge remote-tracking branch 'origin/17427-ent-18' into 18432-ent-18.4
03e7b7f8ee0 Merge remote-tracking branch 'origin/18335-ent-18' into 18432-ent-18.4
bd2264262bd Merge remote-tracking branch 'origin/17436-pg_proaudit-ent-18.4' into 18432-ent-18.4
de401665f3d [DOC][PGPRO-17970] Add information about new balancing algorithms and system metrics
20acc15164a [DOC][PGPRO-18692] Update Postgres Pro versions in the migration section of BiHA
3b6ebd11e87 [DOC][PGPRO-18603] Add an optional step to delete biha_replication_user during major migration
38e941e9318 [DOC][PGPRO-17823] Add release notes for pg_proaudit set of improvements
2aa738f381b [DOC][PGPRO-17922]Add RN for removed pgpro_multiplan global prepared statements
5e28d67c18a [DOC][PGPRO-17447] Add RN for pg_proaudit.log_file_mode
72c99a68656 [DOC][PGPRO-17746]Update info for packages not available in certified edition
25739b3e716 [DOC] [PGPRO-18386] Fix the in_memory extension docs
115d1eea984 [DOC][PGPRO-18435] Minor fix of the redis-cli command example
d4e66e84d0f [DOC][PGPRO-17922]Remove pgpro_multiplan prepared statements functionality
39157af6523 [DOC][PGPRO-18548] Fix a command example to enable proxima in a BiHA cluster
5fbd5334514 [DOC][PGPRO-18316] Add information about minimum requirements for referee
aa85123f52c [DOC][PGPRO-18028] Amend the proxima troubleshooting section
f810e1e68f6 (origin/18320-ent-18) Merge remote-tracking branch 'origin/18320-std-18' into 18320-ent-18
6e9735d716c Merge remote-tracking branch 'origin/18320-std-18' into 18320-ent-18
2bba057fc98 Merge remote-tracking branch 'origin/ent-18.4' into 18320-ent-18
63d902519d2 Merge remote-tracking branch 'origin/18320-std-18' into 18320-ent-18
7e7a7c19ef5 Merge remote-tracking branch 'origin/ent-18-17929-squashed-params' into 18320-ent-18
09d34a21d5f Merge remote-tracking branch 'origin/15648-ent-18' into 18320-ent-18
512a79861f7 Merge remote-tracking branch 'origin/16679-ent-18' into 18320-ent-18
bed6300d60b Merge remote-tracking branch 'origin/PGPRO-15645-ent-18' into 18320-ent-18
068c2e59413 Merge remote-tracking branch 'origin/18139-ent-18.4' into 18320-ent-18
29d0deeefca Merge remote-tracking branch 'origin/18189-ent-18' into 18320-ent-18
2c1581ee5ec Merge remote-tracking branch 'origin/18057_ent-18.4' into 18320-ent-18
d02ff4041c8 [DOC] [PGPRO-16235] Add release notes for PGPRO-14392
6ca76dd543d [DOC] [PGPRO-16235] Add a sentence about checkpoints and pg_dump
65413990338 (origin/18226-ent-18) Merge remote-tracking branch 'origin/18226-std-18' into 18226-ent-18
a509bf6d521 Merge remote-tracking branch 'origin/ent-18.4' into 18226-ent-18
2a38a805380 [PGPRO-18226] Restoring efficiency of test contrib/mmts/t/001_regress.pl after upstream Tags: multimaster
e4a003fec51 [PGPRO-18226] Merge remote-tracking branch 'origin/18226-std-18' into 18226-ent-18
9372250fdf8 [PGPRO-18226] Merge remote-tracking branch 'origin/16206-ent-18' into 18226-ent-18
a562a5f37ef [PGPRO-18226] Merge remote-tracking branch 'origin/18052-ent-18' into 18226-ent-18
ec92790bd4d [PGPRO-18226] Merge remote-tracking branch 'origin/17798-ent-18' into 18226-ent-18
c473e1fa2fd [PGPRO-18226] Merge remote-tracking branch 'origin/14980-ent-18' into 18226-ent-18
130351ccdcb [PGPRO-18226] Merge remote-tracking branch 'origin/PGPRO-17958_ent-18.4' into 18226-ent-18
3c4cabe571d Merge remote-tracking branch 'origin/2026-04-28-ent-18.4' into ent-18.4
8d8f7267f1e [DOC][PGPRO-18232] Remove the proxima.kvik_address GUC and update release notes
e38e6ef9fdb [DOC][PGPRO-16741]Add RN for aqo_storage_usage view
93dffbed684 [DOC][PGPRO-16741]Update info on aqo_storage_usage view
9f30beae5ee (origin/18117-ent-18.4) Merge remote-tracking branch 'origin/18117-std-18.4' into 18117-ent-18.4
089235ffcb1 Merge remote-tracking branch 'origin/ent-18.4' into 18117-ent-18.4
5cefb0e489e Merge remote-tracking branch 'origin/18117-std-18.4' into 18117-ent-18.4
057166130c9 Merge remote-tracking branch 'origin/18193-craft-ent-18' into 18117-ent-18.4
e7279404f91 Merge remote-tracking branch 'origin/14501_ent-18' into 18117-ent-18.4
d66e0c3a8a6 Merge remote-tracking branch 'origin/17912-ent-18' into 18117-ent-18.4
b04f6d2eb91 Merge remote-tracking branch 'origin/17274-ent-18' into 18117-ent-18.4
51bb7a2b0b2 Merge remote-tracking branch 'origin/16973-ent-18' into 18117-ent-18.4
880a5a40da4 Merge remote-tracking branch 'origin/PGPRO-17796_ent-18.4' into 18117-ent-18.4
9ff0765342e Merge remote-tracking branch 'origin/17401-ent-18' into 18117-ent-18.4
fe3f963acf3 Merge remote-tracking branch 'origin/18073-ent-18-autoprepare-hints' into 18117-ent-18.4
365f6d67072 Merge remote-tracking branch 'origin/17960-ent-18' into 18117-ent-18.4
0e12e321864 [DOC][PGPRO-16700]Rewrite pgpro_multiplan info on freezing and approving
83b06179555 [DOC][PGPRO-17799] Add details to the BiHA documentation and make terminilogical fixes
257d307e354 [DOC][PGPRO-17966]Add RN for pg_hint_plan multiple blocks of comments
6f7bbe885ec [DOC][PGPRO-16104]Add RN for optimized join selectivity estimation
14a7b5c13b8 [DOC][PGPRO-17615]Remove redundant link from aqo docs
54aa9a12152 [DOC][PGPRO-16790] Amend the proxima.address description
5d43e5f4364 (origin/17858-ent-18) Merge remote-tracking branch 'origin/17858-std-18' into 17858-ent-18
8788f0a8e37 [DOC] fix indentation etc. in doc/src/sgml/aqo.sgml to reduce merge conflicts
23b01399087 Merge remote-tracking branch 'origin/ent-18.4' into 17858-ent-18
f0452577834 Merge remote-tracking branch 'origin/17538-ent-18' into 17858-ent-18
1055f32c227 Merge remote-tracking branch 'origin/16034-ent-18' into 17858-ent-18
93f62145856 Merge remote-tracking branch 'origin/15208-ent-18' into 17858-ent-18
2ab2d6acf42 Merge remote-tracking branch 'origin/17230-ent-18' into 17858-ent-18
7fbe7e359f4 Merge remote-tracking branch 'origin/PGPRO-17464-ent-18' into 17858-ent-18
a6fbec2cd52 Merge remote-tracking branch 'origin/17221-ent-18' into 17858-ent-18
287641d2aa0 Merge remote-tracking branch 'origin/17858-std-18' into 17858-ent-18
815f94fb384 [DOC][PGPRO-16874]Add RN for pgpro_multiplan plan backups
dedcdabdc30 [DOC][PGPRO-16874]Update pgpro_multiplan docs about plan backups
7132ec2f39f [DOC][PGPRO-17156]Update pgpro_multiplan docs and RN to remove/rename certain entities
cfae34d22b9 [DOC][PGPRO-16701]Add RN for pgpro_multiplan enable/disable features
9f3742f22de [DOC][PGPRO-16701]Add disable/enable features to pgpro_multiplan docs
7b4dd6f72a7 [DOC] [PGPRO-17906] Add info on pgbouncer_exporter to Release Notes
9c26799e9a3 Merge remote-tracking branch 'origin/std-18' into ent-18
50da655c488 (origin/17782-ent-18) Merge remote-tracking branch 'origin/ent-18' into 17782-ent-18
664a6dc617c Merge remote-tracking branch 'origin/17782-std-18' into 17782-ent-18
4019c1c9273 Merge remote-tracking branch 'origin/17420-ent-18' into 17782-ent-18
4ca3f8cec0a Merge remote-tracking branch 'origin/16596-ent-18' into 17782-ent-18
599cdb82af6 Merge remote-tracking branch 'origin/17335-ent-18' into 17782-ent-18
549aab94f54 Merge remote-tracking branch 'origin/16785-ent-18' into 17782-ent-18
6b1cc2eebec Merge remote-tracking branch 'origin/16744-ent-18' into 17782-ent-18
eb02753fefd Merge remote-tracking branch 'origin/15513-ent-18' into 17782-ent-18
c35cd979b91 Merge remote-tracking branch 'origin/ent-18.3' into 17782-ent-18
dd1392ce692 Merge remote-tracking branch 'origin/ent-18.3' into ent-18
c4862a6c9a5 Merge remote-tracking branch 'origin/std-18' into ent-18
6d83c1d4e68 [DOC][PGPRO-17957]Add dummy RN text for Enterprise 18.4.1
51d34145dfa Merge remote-tracking branch 'origin/std-18' into ent-18
1267bb5ddab (origin/17632-ent-18) Merge remote-tracking branch 'origin/ent-18.3' into 17632-ent-18
612fae3bffc Merge remote-tracking branch 'origin/17632-std-18' into 17632-ent-18
fe0a1a90d9a Merge remote-tracking branch 'origin/ent-18' into 17632-ent-18
de1d9b8efd0 [PGPRO-17632] Merge remote-tracking branch 'origin/17632-std-18' into 17632-ent-18
278ca179695 [PGPRO-17632] Merge remote-tracking branch 'origin/17454-ent-18' into 17632-ent-18
848fe23b820 [PGPRO-17632] Merge remote-tracking branch 'origin/16868-ent-18-squashed' into 17632-ent-18
c8feb472c0d [PGPRO-17632] Merge remote-tracking branch 'origin/ent-18.3' into 17632-ent-18
80e87b0103e (origin/17774-ent-18) Merge remote-tracking branch 'origin/17774-ent-18.3' into 17774-ent-18
c502aa61f62 Merge remote-tracking branch 'origin/ent-18.3' into ent-18
b8014c454f9 (origin/17532-ent-18) Merge remote-tracking branch 'origin/ent-18.3' into 17532-ent-18
9c2e7d5650e Merge remote-tracking branch 'origin/ent-18' into 17532-ent-18
03b08916e22 Merge remote-tracking branch 'origin/17532-std-18' into 17532-ent-18
6aa8eb4fad4 Merge remote-tracking branch 'origin/14860-ent-18' into 17532-ent-18
66418cab622 Merge remote-tracking branch 'origin/PGPRO-14205_ent-18' into 17532-ent-18
7daec1d5e0d Merge remote-tracking branch 'origin/16646-ent-18' into 17532-ent-18
d379563f98b Merge remote-tracking branch 'origin/16645-ent-18' into 17532-ent-18
05cd8f3edfa Merge remote-tracking branch 'origin/ent-18.3' into 17532-ent-18
 - f6879264038 (origin/17060-ent-18) Merge remote-tracking branch 'origin/ent-18.3' into 17060-ent-18
df54d0861ec PGPRO-17060: Use atomic OldestMemberMXactId and OldestVisibleMXactId with new vanilla array indexing.
168e3b8dc22 PGPRO-17060: Move newly added macro HEAPBLK_TO_MAPBLOCK_LIMIT to the src/include/access/visibilitymap.h header.
f7f624957f1 Merge remote-tracking branch 'origin/17060-std-18' into 17060-ent-18
337ef02a66c Merge remote-tracking branch 'origin/11697-ent-18' into 17060-ent-18
0c1114f7256 Merge remote-tracking branch 'origin/17205-ent-18' into 17060-ent-18
8737f8277db Merge remote-tracking branch 'origin/17133-ent-18' into 17060-ent-18
7212b883491 Merge remote-tracking branch 'origin/16948-ent-18' into 17060-ent-18
112eeddc06d Merge remote-tracking branch 'origin/14392-ent-18' into 17060-ent-18
879bb58d5d7 Merge remote-tracking branch 'origin/11040-ent-18' into 17060-ent-18
30d2efd6e1a [DOC][PGPRO-10237]Update pljava docs
27ae08dac0c [DOC][PGPRO-12656]Revert "[DOC][PGPRO-12656]Describe pgpro_temp_stats extension"
19282089940 [DOC][PGPRO-16702][PGPRO-16603]Update aqo docs
0a34333c656 [DOC][PGPRO-16779] Add a note about impact of no_wal_on_follower on replication in a cascading BiHA cluster
1d6a8c3e2a6 [DOC][PGPRO-17577] Fix configuration parameter names in biha-solution
d0ee5c3f269 [DOC] Replace node with host in bihactl command examples
cf52c428f7f [DOC][PGPRO-17300] Update information about cascading replication in BiHA and add more diagrams
d4a0abbb067 [DOC][PGPRO-16759] Add info about background workers calculation to pgpro-scheduler.sgml
d0df7ff98c2 [DOC][PGPRO-14725] Add a note about proxima to the pgbouncer doc
33ffa936f7e [DOC][PGPRO-17543] Add info about temporary objects support in the in-memory system catalog
2ef91c54334 [DOC][PGPRO-17271] Remove mentions of watchdog from biha-solution and release notes
a97fa2c1b05 [DOC] [PGPRO-16914] Edit docs to allow creating temporary objects in permanent tablespaces
56659bd47d3 [DOC][PGPRO-17121]Add small fixes to pgpro_multiplan docs
956fe40f9b4 [DOC] [PGPRO-16821] Describe the bgfreezer_log configuration parameter
d1438825201 [DOC][PGPRO-10237]Add more updates to pljava docs
1eca3362fec [DOC][PGPRO-16721] Add information about configuring SSL for user authenticaiton
c54ee8c815a [DOC][PGPRO-15944] Add CREATE STATISTICS to the list of objects for automatic dynamic dedicated session
cf05a05e2a6 [DOC][PGPRO-16959] Add new client connection counters and remove incorrect statement
e63ae87e865 [DOC] Add the updated GDBiHA diagram
ce81b40607a (origin/17267-ent-18) Merge remote-tracking branch 'origin/ent-18.3' into 17267-ent-18
5bfc51a5310 Merge remote-tracking branch 'origin/12552-ent-18.3' into 17267-ent-18
57010e4116f Merge remote-tracking branch 'origin/17318-ent-18' into 17267-ent-18
7a163c57053 Merge remote-tracking branch 'origin/17383-ent-18' into 17267-ent-18
47037c5ebec Merge remote-tracking branch 'origin/15685-ent-18' into 17267-ent-18
b76b4858388 Merge remote-tracking branch 'origin/13010-ent-18' into 17267-ent-18
dc1c3b3f86d Merge remote-tracking branch 'origin/15767-ent-18' into 17267-ent-18
e943529e6d5 Merge remote-tracking branch 'origin/PGPRO-16416-ent-18' into 17267-ent-18
2338731fb6e Merge remote-tracking branch 'origin/16857-ent-18' into 17267-ent-18
8521a99007a Merge remote-tracking branch 'origin/17337-ent-18.3' into 17267-ent-18
ce57a1cc6e5 Merge remote-tracking branch 'origin/17234-ent-18' into 17267-ent-18
7a6f377c71b Merge remote-tracking branch 'origin/16958-ent-18' into 17267-ent-18
fadef737173 Merge remote-tracking branch 'origin/16988-ent-18' into 17267-ent-18
ee869802e6e (origin/17267-ent-18-1) PGPRO-17267: Use protection of the global variables from SPI_datumTransfer more spreadly in the exec_eval_datum()
54e9c15e31e Merge remote-tracking branch 'origin/17267-std-18' into 17267-ent-18
2d46ff3ca1c [DOC][PGPRO-14613] Fix a typo
6ef55758906 [DOC][PGPRO-17121]Update pgpro_multiplan info related to plan types and identification
41955c389c7 Merge remote-tracking branch 'origin/std-18.3' into ent-18.3
d9d55a4484c [DOC][PGPRO-16158] Add missing features of Postgres Pro Enterprise
6427c930e30 [DOC][PGPRO-17353] Update command examples when setting up the BiHA cluster
19378ffa86c [DOC][PGPRO-16051] Edit the extension name
b3b23d98ccb [DOC][PGPRO-16051] Revert "[DOC][PGPRO-15265] Revert "[DOC][PGPRO-13893] Add minor fixes after translation review""
a9d538365d2 [DOC][PGPRO-16051] Revert "[DOC][PGPRO-15265] Revert "[DOC][PGPRO-13893] Add the pgpro_rp_stat_sleep_view and pgpro_rp_session_plans descriptions + correct the pgpro_rp_roles_plans_view description in pgpro-rp.sgml""
2de5e1da9d3 [DOC][PGPRO-17148] Make multiple updates and amendments across the BiHA documentation
e1ad2ac4b06 [DOC] Import pg_probackup documentation
67ba9adc95a [DOC][PGPRO-14613] Update pgpro_datactl documentation
60e3329d3fc (origin/17056-ent-18) Merge remote-tracking branch 'origin/ent-18.3' into 17056-ent-18
6f82f18b2ed Merge remote-tracking branch 'origin/PGPRO-15870-ent-18' into 17056-ent-18
7ae00a3c000 Merge remote-tracking branch 'origin/16923-ent-18.2' into 17056-ent-18
7b9e3da4f78 Merge remote-tracking branch 'origin/11679-ent-18' into 17056-ent-18
4cf9d3d3c1c Merge remote-tracking branch 'origin/16196-ent-18.2' into 17056-ent-18
8a02f30f413 Merge remote-tracking branch 'origin/ent-18-15133-sql-hash-v2' into 17056-ent-18
2a138d9541f Merge remote-tracking branch 'origin/16770-ent-18' into 17056-ent-18
72a6dbfe3f6 Merge remote-tracking branch 'origin/16608-ent-18' into 17056-ent-18
78bf7178058 Merge remote-tracking branch 'origin/15899-ent-18' into 17056-ent-18
6609f4cd939 Merge remote-tracking branch 'origin/15269-ent-18' into 17056-ent-18
436cad7d826 Merge remote-tracking branch 'origin/16913-ent-18' into 17056-ent-18
d2e67699882 Merge remote-tracking branch 'origin/PGPRO-16065-ent-18' into 17056-ent-18
9f4cba7ea92 Merge remote-tracking branch 'origin/16925-ent-18' into 17056-ent-18
8bb34204c53 Merge remote-tracking branch 'origin/14758-ent-18.2' into 17056-ent-18
936b3abe0b5 Merge remote-tracking branch 'origin/16962-ent-18' into 17056-ent-18
500c0e24c55 Merge remote-tracking branch 'origin/PGPRO-16751-ent-18' into 17056-ent-18
10419d8b4c8 Merge remote-tracking branch 'origin/16635-ent-18-v2' into 17056-ent-18
bb08eb60750 Merge remote-tracking branch 'origin/16540-ent-18' into 17056-ent-18
033c8a83eb5 Merge remote-tracking branch 'origin/16942-ent-18' into 17056-ent-18
af341449331 [DOC][PGPRO-10237]Add pljava documentation
5a16a9cb47e Merge remote-tracking branch 'origin/std-18.2' into ent-18.2
7fe3a414fa0 [DOC][PGPRO-17176] Fix error in tde.sgml
9c42b5a5594 [DOC][PGPRO-15184] Add info about callback functionality
 - 7ec6ae068ba (origin/2026-02-13-ent-18.2) Merge remote-tracking branch 'origin/16289-ent-18' into 2026-02-13-ent-18.2
4404e9b0dc6 (origin/16826-ent-18.2-merge-2026-01-29) Merge remote-tracking branch 'origin/16826-std-18.2-merge-2026-01-29' into 16826-ent-18.2-merge-2026-01-29
eea38c7b9ff Merge remote-tracking branch 'origin/ent-18.2' into 16826-ent-18.2-merge-2026-01-29
1f095feac2d PGPRO-16826: fix contrib/mmts/expected/regression_ee[_dom].diffs
478de7d74f7 Merge remote-tracking branch 'origin/16826-std-18.2-merge-2026-01-29' into 16826-ent-18.2-merge-2026-01-29
3dd9bd3b901 Merge remote-tracking branch 'origin/PGPRO-16208-ent-18' into 16826-ent-18.2-merge-2026-01-29
1b00978e42a Merge remote-tracking branch 'origin/15635-ent-18' into 16826-ent-18.2-merge-2026-01-29
bf4795001bb Merge remote-tracking branch 'origin/PGPRO-16201-ent-18' into 16826-ent-18.2-merge-2026-01-29
f47665b8c53 Merge remote-tracking branch 'origin/15433-ent-18' into 16826-ent-18.2-merge-2026-01-29
4f853c6805c Merge remote-tracking branch 'origin/16548-ent-18' into 16826-ent-18.2-merge-2026-01-29
a03bfb5810c Merge remote-tracking branch 'origin/13623-ent-18' into 16826-ent-18.2-merge-2026-01-29
f5c2f76ae11 Merge remote-tracking branch 'origin/pg_proaudit-ent-18.2' into 16826-ent-18.2-merge-2026-01-29
1412a5166ef Merge remote-tracking branch 'origin/16633-ent-18' into 16826-ent-18.2-merge-2026-01-29
c1c9de74a37 Merge remote-tracking branch 'origin/16500-ent-18' into 16826-ent-18.2-merge-2026-01-29
edc09305319 Merge remote-tracking branch 'origin/16209-ent-18' into 16826-ent-18.2-merge-2026-01-29
71ffc893ee1 Merge remote-tracking branch 'origin/14551-ent-18' into 16826-ent-18.2-merge-2026-01-29
d45fac335ee (origin/16752-ent-18.2) [DOC] [PGPRO-16211] Describe the aggressive value of the append_optimized storage parameter
3eb221e8612 (origin/16761-ent-18) Merge remote-tracking branch 'origin/ent-18.2' into 16761-ent-18
7e93f4cc491 Merge remote-tracking branch 'origin/16761-std-18' into 16761-ent-18
dc0fc8e0c79 PGPRO-16761: Refactor the ignoring of "parent" rowmarks and ones belonging to child tables that have been pruned in case of global indexes using due to vanilla changes.
7a4360b8aa0 Merge remote-tracking branch 'origin/16761-std-18' into 16761-ent-18
db9c0fc2c7b Merge remote-tracking branch 'origin/pgpro_queue_ent-18' into 16761-ent-18
fe9a5e39155 Merge remote-tracking branch 'origin/14524-ent-18' into 16761-ent-18
9286e72b4b7 Merge remote-tracking branch 'origin/16545-ent-18.1' into 16761-ent-18
654a8aacf5a Merge remote-tracking branch 'origin/16502-ent-18-2' into 16761-ent-18
c64bce7886a Merge remote-tracking branch 'origin/PGPRO-14187-ent-18' into 16761-ent-18
a03c0c6a81f Merge remote-tracking branch 'origin/14139-ent-18' into 16761-ent-18
a586ac444d7 Merge remote-tracking branch 'origin/12252-ent-18' into 16761-ent-18
3ffd6c9c78f Merge remote-tracking branch 'origin/16341-ent-18-2' into 16761-ent-18
c42b49f7248 [DOC][PGPRO-16166] Add information about the adaptive-cpu balancing algorithm and the system.cpu_load counter in proxima
e28863a1e9d [DOC][PGPRO-16278]Add small fixes for pgpro_multiplan docs
5ede43c6870 [DOC][PGPRO-16631] Make terminological fixes in the high-availablility doc
242c27ab47e (origin/16529-ent-18) Merge remote-tracking branch 'origin/16529-std-18' into 16529-ent-18
fe03594ee7c PGPRO-16529: fix new 64xid message
048b87f21c7 Merge remote-tracking branch 'origin/16529-std-18' into 16529-ent-18
f49be1c31f9 Merge remote-tracking branch 'origin/PGPRO-14343-ent-master' into 16529-ent-18
36b55a3ecfb Merge remote-tracking branch 'origin/PGPRO-14434_ent-18' into 16529-ent-18
b92a21bda4f Merge remote-tracking branch 'origin/12747-ent-master' into 16529-ent-18
c7fb954c3de Merge remote-tracking branch 'origin/PGPRO-15044-ent-master' into 16529-ent-18
315f0448896 Merge remote-tracking branch 'origin/15800-ent-master' into 16529-ent-18
d69ac7c9524 Merge remote-tracking branch 'origin/15508-ent-18.1' into 16529-ent-18
117e4f44dc3 Merge remote-tracking branch 'origin/15974-merge-ent-18' into 16529-ent-18
ca30732fefc Merge remote-tracking branch 'origin/16041-ent-master' into 16529-ent-18
f5c4fb1ba8b Merge remote-tracking branch 'origin/14821-ent-master' into 16529-ent-18
aaeeea1b84e Merge remote-tracking branch 'origin/14886-ent-18' into 16529-ent-18
1b723df7ff0 Merge remote-tracking branch 'origin/14650-ent-18' into 16529-ent-18
d40da763ccf (origin/pgpro_queue_ent-18-ref) Merge remote-tracking branch 'origin/std-18.2' into ent-18.2
60d50e83757 Merge remote-tracking branch 'origin/std-18.2' into ent-18.2
bd7b11e8786 [DOC] [PGPRO-10292] Add documentation for plpgsql_check
4386be9360a [DOC][PGPRO-12656]Update pgpro_tde info in intro
f991e0fcab7 Merge remote-tracking branch 'origin/ent-18.1' into ent-18.2
eaf1b9ed86c [DOC][PGPRO-12656]Describe pgpro_temp_stats extension
077b9d9ea88 [DOC][PGPRO-16352]Describe pgpro_multiplan_baseline_cost_update function
da453c5e6ea [DOC][PGPRO-16612]Describe pgpro_multiplan.show_hint_string parameter
15733e8edda [DOC][PGPRO-16278]Update pgpro_multiplan functions for removing plans and updating hint sets
b4f320bb191 [DOC] [PGPRO-14957] Revert "[DOC] [PGPRO-14957] Revert "[DOC] [PGPRO-14957] Remove the limitation about external links from pgpro-gbtree.sgml""
2581e867b5d [DOC] [PGPRO-14841] Revert "[DOC] [PGPRO-14841] Revert "[DOC] [PGPRO-14841] Add the WHERE CURRENT OF limitation for pgpro_gbtree""
130064f7590 (origin/ent-18-13797) Merge remote-tracking branch 'origin/ent-18.2' into ent-18-13797
407c0a88f81 [PGPRO-13797] Core patch for pgpro_planner_extra.
3fe820a8e24 Merge remote-tracking branch 'origin/std-18' into ent-18
080917bb170 Merge remote-tracking branch 'origin/ent-18.1' into ent-18
 - 08e952f47cd (origin/2025-12-23-ent-18) Merge remote-tracking branch 'origin/2025-12-23-ent-18.1' into 2025-12-23-ent-18
cda413c57f6 Merge remote-tracking branch 'origin/2025-12-23-ent-18.1' into 2025-12-23-ent-18
757f8be2088 (origin/2025-12-22-ent-18) Merge remote-tracking branch 'origin/2025-12-22-ent-18.1' into 2025-12-22-ent-18
ca84e326892 (origin/16576-ent-18.2) Merge remote-tracking branch 'origin/16576-ent-18' into 16576-ent-18.2
b48f231ee0c [DOC][PGPRO-15937] Revert "[DOC][PGPRO-15937] Revert "[DOC][PGPRO-15937] Add description of the cfs_is_relation_compressed function""
a3d043aecf9 (origin/2025-12-19-ent-18-5) Merge remote-tracking branch 'origin/2025-12-19-ent-18.1-5' into 2025-12-19-ent-18-5
fc3354f36b5 (origin/2025-12-19-ent-18-4) Merge remote-tracking branch 'origin/2025-12-19-ent-18.1-4' into 2025-12-19-ent-18-4
 - 22c0312cfe4 (origin/2025-12-19-ent-18-3) Merge remote-tracking branch 'origin/2025-12-19-ent-18.1-3' into 2025-12-19-ent-18-3
8aad06eb3c5 (origin/2025-12-19-ent-18-2) Merge remote-tracking branch 'origin/2025-12-19-ent-18.1-2' into 2025-12-19-ent-18-2
f4129744189 (origin/2025-12-19-ent-18) Merge remote-tracking branch 'origin/2025-12-19-ent-18.1' into 2025-12-19-ent-18
 + d83d492a7d2 (origin/2025-12-18-ent-18) Merge remote-tracking branch 'origin/2025-12-18-ent-18.1' into 2025-12-18-ent-18
 + f10d838579b (origin/2025-12-17-ent-18) Merge remote-tracking branch 'origin/2025-12-17-ent-18.1' into 2025-12-17-ent-18
 + 76e86c9183b (origin/2025-12-16-ent-18) Merge remote-tracking branch 'origin/2025-12-16-ent-18.1' into 2025-12-16-ent-18
bec88597e3f (origin/2025-12-15-ent-18) Merge remote-tracking branch 'origin/2025-12-15-ent-18.1' into 2025-12-15-ent-18
a8656551c3a Merge remote-tracking branch 'origin/ent-18.1' into ent-18
 + 830a1f64994 (origin/16390-ent-18) Merge branch '16390-std-18' into 16390-ent-18
65a5fdbf8ab Merge remote-tracking branch 'origin/16389-ent-18' into 16390-ent-18
dad994dfe46 Merge remote-tracking branch 'origin/std-18' into ent-18
27af9a409fc Merge remote-tracking branch 'origin/ent-18.1' into ent-18
26c17be8184 Merge remote-tracking branch 'origin/std-18' into ent-18
13d6fc2fe57 Merge remote-tracking branch 'origin/ent-18.1' into ent-18
1e685ed4028 (origin/16261-ent-18) Merge remote-tracking branch 'origin/16261-std-18' into 16261-ent-18
b027b61683f Merge remote-tracking branch 'origin/ent-18' into 16261-ent-18
539f356f836 PGPRO-16261, PGPRO-16342: temporarily skip test-mxid in 001_initdb.pl
ac0f4d9b282 PGPRO-16261: fix new 64xid message
e00f2f51ef2 Merge remote-tracking branch 'origin/16261-std-18' into 16261-ent-18
869dbaf6c49 Merge remote-tracking branch 'origin/16260-ent-18' into 16261-ent-18
b48470b5848 (origin/15125-ent-18) Merge remote-tracking branch 'origin/15125-ent-18.1' into 15125-ent-18
2f9b68c4f10 PGPRO-15125, PGPRO-15941: Patially revert changes from 8747b969f
 + ee14154f057 Merge remote-tracking branch 'origin/std-18' into 15125-ent-18

```


```bash
# Master test PGPRO-21172
{
  export sandbox=~/issues/21172
  # test
  export checkout='f4129744189'
  # err
  # export checkout=d40366398ec24edc04f533ab5f1ad77f3982688b;
  # export checkout=d40366398ec;
  # ok
  # export checkout=e13bd441923d8aa7b29270ced3917377dfa55c2d;
  # export checkout=origin/master;
  # origin/ent-18.7.0;
  export master=5432
  export slave=54321

  # -----------------------------------------------------------------------------
  # Function
  # -----------------------------------------------------------------------------
  kill-pg() {
    local port="${1:-5432}"
    local pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    echo "kill-pg ..."
    [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
  }
  env-pg() {
    export repo="${1:-~}";
    export build=${repo}/build;
    export install=${build}/install;
    export data=${install}/data;

    export log=${data}/postgresql.log;
    export conf=${data}/postgresql.conf;

    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    export home=$(pwd);
    mkdir -p ${repo};
  }
  git-pg() {
    # $1 - Switch branches or commits.
    # $2 - Options of the additional action
    # -------------------------------------------------------
    cd ${repo} && (
      hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
      hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
      echo "repo : $(pwd)"
      (ls -A . 1>/dev/null 2>&1) && (
        test -z "$(ls -A . )" && (
          git clone ${hub1} . || git clone ${hub2} .
        )
      )
      local opts=${2:-'-crf'}
      [[ "${opts}" =~ [cC] ]] && git clean -dfxq
      [[ "${opts}" =~ [rR] ]] && git reset --hard
      [[ "${opts}" =~ [fF] ]] && git fetch --all
      local checkout=${1:-"origin/master"}
      git rev-parse --verify "${checkout}" >/dev/null 2>&1 && (
        git checkout -f "${checkout}"
        git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        mkdir -p ${build}
      ) || echo "${checkout} is not verify"
    )
    cd ${home}
  }
  patch-pg() {
    local patch="${1:-/tmp/empty.patch}"
    test -d "${repo}" && (
      : >/tmp/empty.patch
      test -f "${patch}" && (
        git -C ${repo} apply --check --allow-empty "${patch}" && (
          git -C ${repo} apply --allow-empty "${patch}" && echo "git apply ${patch}"
        ) || exit 0
      )
    )
  }
  install-pg() {
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-D_GNU_SOURCE -DTRACE_BGFREEZER=1" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
         --prefix="${install}" \
         --with-pgport="${port}" \
         --enable-debug \
         --enable-cassert \
         --enable-tap-tests \
         --quiet
         # --enable-pgpro-tune --enable-svt5 \
         # --enable-injection-points \
      echo "install ..."
      make -sj$(nproc) install-world-bin
      # make -sj$(nproc) install
    )
    cd ${home}
  }
  init-pg() {
    cd ${install} && ./bin/initdb -D ${data} -k 2> initdb.log
    cd ${home}
  }
  start-pg() {
    cd ${install} && ./bin/pg_ctl start -D ${data} -l ${log}
    cd ${home}
  }
  stop-pg() {
    cd ${install} && ./bin/pg_ctl stop -D ${data}
    cd ${home}
  }
  set-conf() {
    input="${1:-"error:off"}"
    IFS=':' read -r guc value <<< ${input}
    echo "Try set guc : ${guc} with value : ${value}"
    if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]]
    then
      echo "${guc} = ${value}" >> ${conf}
    else
      sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}
    fi
    echo "Check guc (by ${conf})"
    sed -n "/^#\?${guc}/{=;p}" ${conf}
  }
  psql-c() {
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -X -q -c "$2"
    cd ${home}
  }  
  psql-tAq() {   
    cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -t -A -q -c "$2"
    cd ${home}
  }

  for func in kill-pg env-pg git-pg patch-pg install-pg install-pg-O2 \
              start-pg stop-pg set-conf psql-c psql-tAq; do
    export -f "${func}"
  done

  # ccache --clear --zero-stats
  # wait
  # ccache -s
  
  # -----------------------------------------------------------------------------
  # Create
  # -----------------------------------------------------------------------------
  killall postgres
  {
    echo "Master, Create."
    # -------------------------------------------------------
    kill-pg ${master}
    env-pg ${sandbox}/master
    git-pg ${checkout} -cr
    # patch-pg ${notes}/patch/task/21172-v-assert-v1.patch
    install-pg ${master}
    token_time=$(date +%s.%6N)
    init-pg
    set-conf "log_line_prefix:'%m [%p] XID:[(%x)] VTXID:%v '"
    set-conf "wal_level:logical"
    start-pg
     
    psql-c ${master} "
      show wal_level ;
      create table test_replica_identity6 (id int);
      insert into test_replica_identity6 values (1), (null);
      alter table test_replica_identity6 add constraint id_nn not null id not valid;
      create unique index test_replica_identity6_idx on test_replica_identity6 (id);
      delete from test_replica_identity6 where id is null;"
    sleep 5
    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    if coredumpctl --no-pager --since="${since_time}" --until="now" ; then
      echo "exit 1"
      # exit 1
    else
      echo "exit 0"
      # exit 0     
    fi
  }
  # coredumpctl --no-pager --since="25 minutes ago"
}
```

```bash

# можно ли в бисект внести тренарную логику т.е. допустим есть коммиты которые не собираются так как 
# не исправлены ошибки мерджа и хотелось бы такие пропускать с какой нибудь exit 100 которая как нейтроаль но не успех
# -> Да, именно так и нужно делать. Специальный код выхода 125 в git bisect run — это и есть та самая «нейтральная» логика, 
# которая заставляет Git пропустить коммит, а не считать его хорошим или плохим 


# $ git --no-pager log --oneline --first-parent e13bd441923d8aa7b29270ced3917377dfa55c2d..d40366398ec24edc04f533ab5f1ad77f3982688b | wc -l
# 473

cd ~/test/20270/master/ && (
  git bisect start --first-parent
  git bisect bad 'd40366398ec24edc04f533ab5f1ad77f3982688b'
  git bisect good 'e13bd441923d8aa7b29270ced3917377dfa55c2d'
  git bisect run ${notes}/bash/21172-bisect.sh
)
```



cd ~/test/20270/master/ && git bisect stop



















