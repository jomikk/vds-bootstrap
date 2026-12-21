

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
```text
9521: 65: 2026-09-29 11:41:34.586 MSK [553131] XID:[(0)] VTXID:15/7 LOG:  SPI_plan_get_cached_plan : 1 : 1
9522: 69: 2026-09-29 11:41:34.586 MSK [553131] XID:[(0)] VTXID:15/7 CONTEXT:  PL/pgSQL expression "v_count > 0"
9530: 65: 2026-09-29   11:41:34.589 MSK   [553129] XID:[(0)] VTXID:14/7 LOG:  SPI_plan_get_cached_plan : 1 : 1
9531: 69: 2026-09-29   11:41:34.589 MSK   [553129] XID:[(0)] VTXID:14/7 CONTEXT:  PL/pgSQL expression "v_count > 0"
9539: 65: 2026-09-29   11:41:34.589 MSK   [553129] XID:[(0)] VTXID:14/7 LOG:  SPI_plan_get_cached_plan : 2 : 1
9540: 69: 2026-09-29   11:41:34.589 MSK   [553129] XID:[(0)] VTXID:14/7 CONTEXT:  PL/pgSQL expression "v_count > 0"
9629: 65: 2026-09-29 11:41:34.593 MSK [553131] XID:[(0)] VTXID:15/7 LOG:  SPI_plan_get_cached_plan : 2 : 0
9630: 69: 2026-09-29 11:41:34.593 MSK [553131] XID:[(0)] VTXID:15/7 CONTEXT:  PL/pgSQL expression "v_count > 0"
9675: 45: postgres: jomikk postgres ::1(32850) SELECT(SPI_plan_get_cached_plan+0x34e) [0xa58bd6]


2026-09-30 08:20:27.681 MSK [30806] XID:[(0)] VTXID:8/19 ERROR:  table "jomikk" does not exist
2026-09-30 08:20:27.681 MSK [30806] XID:[(0)] VTXID:8/19 STATEMENT:  DROP TABLE jomikk CASCADE;
2026-09-30 08:20:27.681 MSK [30799] XID:[(0)] VTXID: DEBUG:  proc_exit(0): 3 callbacks to make
2026-09-30 08:20:27.681 MSK [30799] XID:[(0)] VTXID: LOG:  disconnection: session time: 0:00:00.221 user=jomikk database=postgres host=[local]
2026-09-30 08:20:27.681 MSK [30799] XID:[(0)] VTXID: DEBUG:  exit(0)
2026-09-30 08:20:27.681 MSK [30799] XID:[(0)] VTXID: DEBUG:  shmem_exit(-1): 0 before_shmem_exit callbacks to make
2026-09-30 08:20:27.681 MSK [30799] XID:[(0)] VTXID: DEBUG:  shmem_exit(-1): 0 on_shmem_exit callbacks to make
2026-09-30 08:20:27.681 MSK [30799] XID:[(0)] VTXID: DEBUG:  proc_exit(-1): 0 callbacks to make
2026-09-30 08:20:27.678 MSK [30795] XID:[(0)] VTXID:1/8 LOG:  SPI_plan_get_cached_plan : 1 : 1
2026-09-30 08:20:27.678 MSK [30795] XID:[(0)] VTXID:1/8 CONTEXT:  PL/pgSQL expression "v_count > 0"
	PL/pgSQL function autopart_schema._ap_register_automatic_partition_table(text,text,integer) line 6 at IF
	SQL statement "SELECT autopart_schema._ap_register_automatic_partition_table(a_relname, a_relschema, 1)"
	PL/pgSQL function autopart_schema._ap_enable_automatic_partition_creation(text,text,text,text,boolean) line 10 at PERFORM
	SQL statement "SELECT autopart_schema._ap_enable_automatic_partition_creation(a_relname, a_relschema, a_interval, '', true)"
	PL/pgSQL function autopart_schema.ap_enable_automatic_partition_creation(text,text,text) line 15 at PERFORM
2026-09-30 08:20:27.678 MSK [30795] XID:[(0)] VTXID:1/8 STATEMENT:  SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');
2026-09-30 08:20:27.681 MSK [30807] XID:[(0)] VTXID:10/9 DEBUG:  StartTransaction(1) name: unnamed; blockState: DEFAULT; state: INPROGRESS, xid/subid/cid: 0/1/0
2026-09-30 08:20:27.681 MSK [30807] XID:[(0)] VTXID:10/9 STATEMENT:  CREATE TABLE user_schema.t_month (dt date PRIMARY KEY, t text) PARTITION BY RANGE (dt);
2026-09-30 08:20:27.681 MSK [30806] XID:[(0)] VTXID:8/20 DEBUG:  StartTransaction(1) name: unnamed; blockState: DEFAULT; state: INPROGRESS, xid/subid/cid: 0/1/0
2026-09-30 08:20:27.681 MSK [30806] XID:[(0)] VTXID:8/20 STATEMENT:  SELECT set_config('search_path', current_setting('search_path') || ', jomikk', false);
2026-09-30 08:20:27.681 MSK [30806] XID:[(0)] VTXID:8/20 LOG:  statement: SELECT set_config('search_path', current_setting('search_path') || ', jomikk', false);
2026-09-30 08:20:27.681 MSK [30807] XID:[(0)] VTXID:10/9 LOG:  statement: CREATE TABLE user_schema.t_month (dt date PRIMARY KEY, t text) PARTITION BY RANGE (dt);
2026-09-30 08:20:27.682 MSK [30795] XID:[(0)] VTXID:1/8 LOG:  SPI_plan_get_cached_plan : 2 : 0
2026-09-30 08:20:27.682 MSK [30795] XID:[(0)] VTXID:1/8 CONTEXT:  PL/pgSQL expression "v_count > 0"
	PL/pgSQL function autopart_schema._ap_register_automatic_partition_table(text,text,integer) line 6 at IF
	SQL statement "SELECT autopart_schema._ap_register_automatic_partition_table(a_relname, a_relschema, 1)"
	PL/pgSQL function autopart_schema._ap_enable_automatic_partition_creation(text,text,text,text,boolean) line 10 at PERFORM
	SQL statement "SELECT autopart_schema._ap_enable_automatic_partition_creation(a_relname, a_relschema, a_interval, '', true)"
	PL/pgSQL function autopart_schema.ap_enable_automatic_partition_creation(text,text,text) line 15 at PERFORM
2026-09-30 08:20:27.682 MSK [30795] XID:[(0)] VTXID:1/8 STATEMENT:  SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');
TRAP: failed Assert("SearchPathMatchesCurrentEnvironment(plansource->search_path)"), File: "/home/jomikk/issues/20933/ent/build/../src/backend/executor/spi.c", Line: 2109, PID: 30795
2026-09-30 08:20:27.682 MSK [30806] XID:[(0)] VTXID:8/20 DEBUG:  CommitTransaction(1) name: unnamed; blockState: STARTED; state: INPROGRESS, xid/subid/cid: 0/1/0
2026-09-30 08:20:27.682 MSK [30806] XID:[(0)] VTXID:8/20 STATEMENT:  SELECT set_config('search_path', current_setting('search_path') || ', jomikk', false);
2026-09-30 08:20:27.682 MSK [30807] XID:[(0)] VTXID:10/9 ERROR:  relation "t_month" already exists
```


```bash
{
  {
    source ${notes}/bash/func-pg.sh
  }
# for repeat in $(seq 5);do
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
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    # ------------------------------------------------------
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
      start-pg
      # break 
      cd ${build} && (
        echo "_"
        # make -sj$(nproc) -C src/test/regress installcheck
        # psql-f ${repo}/src/test/regress/sql/temp.sql
      )
      
      # v1
      # LD_LIBRARY_PATH=${install}/lib  ${repo}/../pgreplay/bin/pgreplay -f -o ${repo}/../upload/output_${i}.replay ${repo}/../logfile
      # grep -a -E '^(/\*\+|SELECT|INSERT|UPDATE|DELETE|CREATE|ALTER|DROP|WITH|--|/\*)' ${repo}/../upload/output_${i}.replay > ${repo}/../upload/ddl_${i}.sql
      # [[ ${i} -gt 5 ]] && break;
 
      # v2
      # psql-c "select version();"
      # # Запуск сервера должен быть под тем пользователем/ролью под которой писался лог для реплая
      # # либо заменить пользователя в повторяемых логах на пользователя созданного по умолчанию при создании сервера
      # LD_LIBRARY_PATH=${install}/lib  ${repo}/../pgreplay/bin/pgreplay \
      #   -h localhost \
      #   -p 5432 \
      #   -D postgres \
      #   -U jomikk \
      #   ${repo}/../logfile;
      
      # v3
      psql-c "select version();"
      psql-f "${notes}/sql-by-tasks/20933-assert-init.sql" # 1>/dev/null 2>&1
      for j in $(seq 10);do
        psql-f "${notes}/sql-by-tasks/20933-assert-v3.sql" 1>/dev/null 2>&1 &
      done
      wait
      
      cp ${data}/postgresql.log ${repo}/../upload/postgresql_${token_time}.log
      
      echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
      sleep 5
      
      i=$((i + 1))
      since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
      # if coredumpctl --no-pager --since="${since_time}" --until="now" && grep -q "SearchPathMatchesCurrentEnvironment" ${log} ; then
      if coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1; then
        {
          echo ">"
#          echo "> ${repeat}"
          git -C ${repo} --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}"
          coredumpctl --no-pager --since="${since_time}" --until="now"
          echo "step : ${i}, time (begin,since,end) : ${begin_time} - ${since_time} - $(date +'%Y-%m-%d %H:%M:%S')"
          echo "------------------------------------------------------------"
          echo
        } | tee -a ~/20933.log
        break
      fi
      echo ">"
      echo "step : ${i}, time : ${since_time} - $(date +'%Y-%m-%d %H:%M:%S')"
      echo "------------------------------------------------------------"
      echo
    done
  }
  cd ${home}
# done
}
# coredumpctl --no-pager --since="20 minutes ago" --until="now"
```



```bash
{
  # Вариант для комментария, поиск без расширения.
  # ====================================================================================================================\
  # git cat-file -p 24cfe9dde3cb60d9b3ffc5b88bfd62e1e476fe55
  # tree 14fa0c48e2d11ac30f035544e1f2e84d6fffd145
  # parent a413d57bedfc6454f2f6d69a25f25f101bcc78de
  # author Vlada Pogozhelskaya <v.pogozhelskaya@postgrespro.ru> 1777968889 +0300
  # committer Vlada Pogozhelskaya <v.pogozhelskaya@postgrespro.ru> 1777968889 +0300
  # [PGPRO-11032] Added optimization for id=id
  # Tags: optimizer
# 755А «САПСАН» Санкт-Петербург-Главный — Москва Октябрьская, отпр. 06:40
# 776А «САПСАН» Москва Октябрьская — Санкт-Петербург-Главный, отпр. 17:30

  {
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
        ) || exit 1
      )
    )
  }
  install-pg() {
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes -Wno-implicit-function-declaration" \
      CPPFLAGS="-D_GNU_SOURCE -DTRACE_BGFREEZER=1" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
         --enable-debug \
         --enable-cassert \
         --enable-tap-tests \
         --prefix="${install}" --with-pgport="${port}" \
         --quiet
      echo "install ..."
      make -sj$(nproc) install-world-bin
    )
    cd ${home}
  }
  install-pg-v2(){
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes -Wno-implicit-function-declaration" \
      CPPFLAGS="-DTRACE_BGFREEZER=1" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
        --enable-debug \
        --enable-cassert \
        --enable-depend \
        --enable-tap-tests \
        --enable-nls \
        --with-perl \
        --with-icu \
        --with-libxml \
        --with-libxslt \
        --with-gssapi \
        --with-openssl \
        --with-zstd \
        --with-lz4 \
        --with-ldap \
        --with-python \
        --enable-crash-info \
        --enable-pgpro-tune  \
        --enable-injection-points \
        --enable-coverage \
        --enable-dtrace \
        --prefix="${install}" --with-pgport="${port}" \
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
    cd ${install} && ./bin/pg_ctl stop -D ${data} -m immediate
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
  }
  psql-c() {
    cd ${install} && ./bin/psql --pset=pager=off -d postgres -X -q -c "$2"
    cd ${home}
  }
  psql-f(){
    cd ${install} && ./bin/psql --pset=pager=off -d postgres -q -f "$1"
    cd ${home}
  }

  for func in kill-pg env-pg git-pg patch-pg install-pg install-pg-v2 \
              start-pg stop-pg set-conf psql-c psql-f; 
  do
    export -f "${func}"
  done
  }
  
  for repeat in $(seq 1);do
  # -----------------------------------------------------------------------------
  # Build
  # -----------------------------------------------------------------------------
  {
    kill-pg
    env-pg ~/issues/20933/ent
    
    # git-pg origin/ent-master -cr
    # git-pg origin/std-master -cr
    git-pg origin/master -cr
    
    # commit
    # git-pg '24cfe9dde3c' -cr 
    # parent
    # git-pg 'a413d57bedf' -cr
    
    # patch-pg ${notes}/patch/task/20933-v-assert-v5.patch || { echo "Patch is NOT apply"; break; } 
    # patch-pg ${notes}/patch/task/20933-v-fix-v1.patch || { echo "Patch is NOT apply"; break; } 
    
    # cd ${repo} && patch -p1 -u < ${notes}/patch/task/20933-v-assert-v6.patch || { echo "Patch is NOT apply"; break; } 
    
    # patch-pg ${notes}/patch/task/20933-v-assert-optim-v1.patch || { echo "Patch is NOT apply"; break; } 
    
    patch-pg  ${notes}/patch/task/20933-v-24cfe9dd-assert-fix-v1.patch || { echo "Patch is NOT apply"; break; } 
    
    install-pg
  }
  # -----------------------------------------------------------------------------
  # Test
  # -----------------------------------------------------------------------------
  {
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    # ---------------------------------------------------------------------------
    i=0
    while true; do
      token_time=$(date +%s.%6N)
      stop-pg
      rm -rf ${data} || true
      init-pg
       set-conf "log_line_prefix:'%m [%p] XID:[(%x)] VTXID:%v '"
       set-conf "log_min_messages:debug5"
       set-conf "log_min_error_statement:debug5"
       set-conf "log_statement:'all'"
       set-conf "log_connections:on"
       set-conf "log_disconnections:on"
       set-conf "log_lock_waits:on"
       set-conf "log_lock_failures:on"
      start-pg
      # break 

      # Version of test 
      psql-c "select version();"
      psql-f "${notes}/sql-by-tasks/20933-patch-assert-init-v1.sql"
      for j in $(seq 10);do
        psql-f "${notes}/sql-by-tasks/20933-patch-assert-v1.sql" 1>/dev/null 2>&1 &
      done
      wait
      
      cp ${data}/postgresql.log ${repo}/../upload/postgresql_${token_time}.log
      
      echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
      sleep 5
      
      i=$((i + 1))
      since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
      if coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1; 
      then
        {
          echo ">"
          echo "> ${repeat}"
          git -C ${repo} --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}"
          coredumpctl --no-pager --since="${since_time}" --until="now"
          echo "step : ${i}, time (begin,since,end) : ${begin_time} - ${since_time} - $(date +'%Y-%m-%d %H:%M:%S')"
          echo "------------------------------------------------------------"
          echo
        } | tee -a ~/20933.log
        break
      fi
      echo ">"
      echo "step : ${i}, time : ${since_time} - $(date +'%Y-%m-%d %H:%M:%S')"
      echo "------------------------------------------------------------"
      echo
    done
  }
  cd ${home}
  done
}
```


```text
frame <n>
print *plansource
print plansource->is_valid
print plansource->search_path
```

```text
$ git --no-pager log --first-parent --pretty=format:'%h %ad %<(60,trunc)%s' --date=short origin/master..origin/std-master > ~/commits-first-parent.txt
  [-]  c887d97ef3c 2026-06-27 [PGPRO-18366] Fixed docker-stand Tags: biha
  [-]  c6772717e79 2026-06-27 [PGPRO-18366] Added syntax for multihost Tags: biha
  [-]  быстро 14ccf6438cc 2026-06-24 [PGPRO-18366] remade string options Tags: biha
  [-]  3f0061dd281 2026-06-23 [PGPRO-18366] added as_ptr attribute Tags: biha
  [-]  69f49178efa 2026-06-22 [PGPRO-18366] Added defaults for units Tags: biha           
  [-]  251c78f9b9b 2026-06-16 [PGPRO-18366] Drop term & level from biha.config() Tags: b..
  [-]  18b026b21c4 2026-06-16 Merge remote-tracking branch 'origin/craft-std-master' int..
  [+]  06d639b62b1 2026-06-11 [PGPRO-18366] Add new BCP message and fixed biha views Tag..
  [+]  f322093c0f1 2026-06-08 Merge remote-tracking branch 'origin/craft-std-master' int..
  
$ git --no-pager log --pretty=format:'%h %cd %<(60,trunc)%s' --date=short origin/std-master > ~/commits-log.txt
-->  [-]  18b026b21c4 2026-06-16 Merge remote-tracking branch 'origin/craft-std-master' int..
e5f94c4808f 2026-06-16 Fix various query jumble comments                           
d3b345eef3f 2026-06-16 pg_dump: Remove dead code in TAP tests                      
0dd93de69e8 2026-06-16 Fix inconsistencies with pg_restore --statistics[-only]     
136ff9a8be6 2026-06-16 Merge remote-tracking branch 'origin/std-master' into 1513..
a75bd485b5e 2026-06-15 Clean up quoting of variable strings within replication co..
6678b58d781 2026-06-15 doc: Fix "Prev" link.                                       
8ebbf79a83e 2026-06-15 Doc: reword discussion of asterisk after table names in FR..
ca6969629d8 2026-06-15 Modernize pg_bsd_indent's error/warning reporting code.     
97230919e1f 2026-06-15 Merge remote-tracking branch 'origin/std-master' into 1513..
23f813428f4 2026-06-15 PGPRO-18761,PGPRO-15770: disable 030_pager.pl TAP test      
  [-]  61fbfbce355 2026-06-15 [PGPRO-18750] Fix selectivity for grouped self-join clauses
806cb63cb5c 2026-06-15 Merge commit '4685977cc51c91dda0f76b1ef71ba02823a57a1e' in..
e0511883cae 2026-06-15 Fix PQdescribePrepared with more than 7498 params           
b78cd2bda5b 2026-06-15 Trim regression test expected output for xml                
2963ddeef2b 2026-06-14 Doc: remove stale entry for removed aclitem[] ~ aclitem op..
0131e8fc508 2026-06-14 Fix oversight in commit aa1f93a33.                          
da1eff08a5b 2026-06-14 amcheck: Use correct varlena size accessor in bt_normalize..
3e3d7875e95 2026-06-12 Adjust cross-version upgrade tests for seg_out() fix        
5459223edb1 2026-06-12 Fix translatable string construction in psql                
  [-]  84c0849e4e9 2026-06-12 Merge remote-tracking branch 'origin/std-master' into craf..
3bebd6236d4 2026-06-12 [PGPRO-18484] BiHA: Fix gucs check in service mode          
6fdb8284640 2026-06-12 [PGPRO-16834] BiHA: waltrim minor refactoring in pg_rewind  
1103a185cd1 2026-06-12 [PGPRO-16834] BiHA: waltrim refactoring                     
5541198fe08 2026-06-12 [PGPRO-19055] BiHA: pgindent fix                            
5202858f5ec 2026-06-12 [PGPRO-19055] BiHA: improves offered follower log messages  
  [+]  0b74df66f08 2026-06-12 Update expected regression test output for xml_2.out
a8ee70bd5e0 2026-06-12 Fix second race with timeline selection during promotion    
4113873a5ab 2026-06-12 Confine RI fast-path batching to the top transaction level  
67bd944c0e6 2026-06-12 doc: fix reference for finding replication slots to drop    
  [+]  0e47bb5fbee 2026-06-12 Fix out-of-bounds write in RI fast-path batch on re-entry
8bf257aebac 2026-06-12 Fix handling of namespace nodes in xpath() (xml)            
389bd4c5b93 2026-06-12 amcheck: Fix missing allequalimage corruption report        
44196fd4f37 2026-06-12 Fix md5_password_warnings for role and database settings    
99db753c656 2026-06-11 Fix type confusion in AddRelsyncInvalidationMessage         
3692a622d3f 2026-06-11 Fix translatable string construction                        
-->  [+]  06d639b62b1 2026-06-11 [PGPRO-18366] Add new BCP message and fixed biha views Tag..

$ git --no-pager log -n 200 --date=iso --pretty=format:"${gitmsg}" 18b026b21c4 --graph





24cfe9dde3cb60d9b3ffc5b88bfd62e1e476fe55  (origin/std-master-11032)
   --> commit date: 2026-05-05 11:14:49 +0300, author date: 2026-05-05 11:14:49 +0300
   --> Vlada Pogozhelskaya: [PGPRO-11032] Added optimization for id=id
```

```bash
{
  source ${notes}/bash/func-pg.sh
   
  env-pg ~/issues/20933/ent
  
  cd ${repo}
  
  # 1. Создаём временную рабочую директорию, привязанную к нужному коммиту
  git worktree add /tmp/check-patch2 '725eadd31cc' && {
    
    # 2. Переходим туда
    cd /tmp/check-patch2    
    
    echo "--> $(pwd)"
    # 3. Проверяем патч (уже против нужного коммита)
    # git apply --reject --check ${notes}/patch/task/20933-v-assert-v6.patch
    
    patch -p1 --merge < ${notes}/patch/task/20933-v-assert-v5.patch
    # 4. Возвращаемся и удаляем временную директорию
    cd -
    git worktree remove /tmp/check-patch2 
    
  }
  cd ${home}

}

```




## https://jira.postgrespro.ru/browse/PGPRO-21172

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
$ git --no-pager log --oneline --first-parent e13bd441923d8aa7b29270ced3917377dfa55c2d..d40366398ec24edc04f533ab5f1ad77f3982688b 

 - d40366398ec (HEAD) Merge remote-tracking branch 'origin/ent-18.6' into ent-18.7.0
...
 - 22c0312cfe4 (origin/2025-12-19-ent-18-3) Merge remote-tracking branch 'origin/2025-12-19-ent-18.1-3' into 2025-12-19-ent-18-3
 - 8aad06eb3c5 (origin/2025-12-19-ent-18-2) Merge remote-tracking branch 'origin/2025-12-19-ent-18.1-2' into 2025-12-19-ent-18-2
 + f4129744189 (origin/2025-12-19-ent-18) Merge remote-tracking branch 'origin/2025-12-19-ent-18.1' into 2025-12-19-ent-18
 + d83d492a7d2 (origin/2025-12-18-ent-18) Merge remote-tracking branch 'origin/2025-12-18-ent-18.1' into 2025-12-18-ent-18
 + f10d838579b (origin/2025-12-17-ent-18) Merge remote-tracking branch 'origin/2025-12-17-ent-18.1' into 2025-12-17-ent-18
 + 76e86c9183b (origin/2025-12-16-ent-18) Merge remote-tracking branch 'origin/2025-12-16-ent-18.1' into 2025-12-16-ent-18
...
 + ee14154f057 Merge remote-tracking branch 'origin/std-18' into 15125-ent-18
```

```text
$ git --no-pager log --oneline f4129744189..8aad06eb3c5

 - 8aad06eb3c5 (origin/2025-12-19-ent-18-2) Merge remote-tracking branch 'origin/2025-12-19-ent-18.1-2' into 2025-12-19-ent-18-2
...
 _ 8b3a23af34c [PGPRO-14590, PGPRO-4074] Allow multiple processes acquire the same repl origin.
 - 10cfdbe58b1 [PGPRO-14590, PGPRO-4074] Port fix the foreign_key.sql regression test problem.
 - 0279149c121 [PGPRO-14590, PGPRO-4074] Use unique index on not null keys as replica identity index if it was not specified explicitly and there is no primary key.
 + 8093aaee781 [PGPRO-14590, PGPRO-4074] memcmp values in LR if type doesn't have equality op.
 + 2a41fa5580f [PGPRO-14590, PGPRO-4074] add suppress_internal_consistency_checks
 + 3e912de420d [PGPRO-14590, PGPRO-4074] Multimaster and temp tables.
 + 35354219460 [PGPRO-14590, PGPRO-4074] export PhysicalConfirmReceivedLocation
...
 + 895da07934b [PGPRO-14590, PGPRO-4074] missing_ok for FinishPreparedTransaction.
 + fcff06ab7bc [PGPRO-14590, PGPRO-4074] Additional mm XACT_EVENTs and distributed deadlock hook.
```



```bash
# Master test PGPRO-21172
{
  export sandbox=~/issues/21172
  # test
  export checkout='0279149c121'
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
#  git --no-pager log --oneline f4129744189..8aad06eb3c5 | wc -l

cd ~/test/20270/master/ && (
  git bisect start --first-parent
  git bisect bad 'd40366398ec24edc04f533ab5f1ad77f3982688b'
  git bisect good 'e13bd441923d8aa7b29270ced3917377dfa55c2d'
  git bisect run ${notes}/bash/21172-bisect.sh
)
```



cd ~/test/20270/master/ && git bisect stop




git --no-pager log --oneline e13bd441923d8aa7b29270ced3917377dfa55c2d..d40366398ec24edc04f533ab5f1ad77f3982688b | grep '0279149c121'



```text
numactl - позволяет вручную задать, на каких процессорах будет выполняться программа 
и из каких узлов она будет брать память. 
Это помогает оптимизировать производительность приложений, 
чувствительных к задержкам памяти.
```


#  git --no-pager log --oneline  --first-parent origin/master..origin/std-master | wc -l


git --no-pager log --first-parent --pretty=format:'%h %ad %<(60,trunc)%s' --date=short origin/master..origin/std-master > ~/commits-first-parent.txt
git --no-pager log --pretty=format:'%h %cd %<(60,trunc)%s' --date=short 06d639b62b1..18b026b21c4 > ~/commits.txt



## https://jira.postgrespro.ru/browse/PGPRO-18928

```bash

git merge-base origin/ent-master origin/18928-ent-master
```

```bash
{
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    echo "Ent ... "
    kill-pg
    env-pg ~/issues/18928/ent
    # git-pg origin/18928-ent-master
    git-pg origin/ent-master
    # git-pg origin/18928-ent-19.1
    # git-pg origin/18928-ent-18.7
    install-pg
    init-pg  
    start-pg
  }
  {
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    token_time=$(date +%s.%6N)
    cd ${build} && (
      echo "- 1.1 -"
      # make -sj$(nproc) -C src/test/regress installcheck
      # make -sj$(nproc) -C src/test installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
      
      # echo "- 2 -"
      # make -s -C src/test installcheck
      # make -sj$(nproc) -C src/test/xid-64 check
      # echo "- 1.2 -"
      # make -s          -C src/test/xid-64 installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
      echo "- 1.3 -"
      #   EXTRA_REGRESS_OPTS='--load-extension=pageinspect'
      
      # Необходимо для installcheck в src/test/xid-64
      #   make -sj$(nproc) -C contrib/pageinspect install
      #   make -sj$(nproc) -C src/test/modules/injection_points install
      #   make -sj$(nproc) -C src/test/modules/test_slru install
      make -sj$(nproc) -C src/test/xid-64 installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    )
    
    # cd ${install} && (
    #   # Запуск ПГ под Valgrind
    #   export SRC=${repo}
    #   export BIN=${install}/bin
    #  
    #   ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
    #   ./bin/psql --pset=pager=off \
    #               -d "postgres" \
    #               -c "select pg_backend_pid(), version();"
    # )
     
    cd ${build} && (
      echo "- 2 -"
      # make -sj$(nproc) -C src/test/regress installcheck
      # make -sj$(nproc) -C src/test installcheck
      # make -sj$(nproc) -C src/test/xid-64 installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    )
    
    echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
    sleep 5

    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1;
  }
  cd ${home}
}
```


```bash
{
  {
    source ${notes}/bash/func-pg.sh
  }
  {
    echo "Ent ... "
    env-pg ~/issues/18928/ent
  }
  {
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    token_time=$(date +%s.%6N)
    cd ${build} && (
      echo "- 1 -"
      # make -sj$(nproc) -C src/test/regress installcheck
      make -sj$(nproc) -C src/test/recovery installcheck
      # make -sj$(nproc) -C src/test installcheck
      
      # echo "- 2 -"
      # make -s -C src/test installcheck
      
      # make -sj$(nproc) -C src/test/cfs installcheck
      # make -sj$(nproc) -C src/test/xid-64 installcheck
    )
    
    echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
    sleep 5

    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1;
  }
  cd ${home}
}
```

Включение или выключение AIO (асинхронного ввода-вывода) в PostgreSQL выполняется через параметр `io_method`. Эта функция появилась в **PostgreSQL 18**.

### 🎛️ Три режима AIO
Параметр `io_method` может принимать три значения:

| Значение | Описание |
| :--- | :--- |
| **`worker`** | **Режим по умолчанию.** Использует фоновые процессы-воркеры для выполнения чтения. Работает на всех платформах. |
| **`io_uring`** | Использует интерфейс Linux `io_uring` для максимальной производительности. **Только Linux**, требуется компиляция с флагом `--with-liburing`. |
| **`sync`** | **Отключает AIO.** Возвращает синхронное поведение, как в PostgreSQL 17 и более ранних версиях. |

### 🛠️ Как настроить

#### 1. Включить AIO (режим worker)
Это стандартное поведение в PostgreSQL 18, поэтому обычно ничего делать не нужно. Но если вы хотите убедиться или включить его обратно после тестов:

```sql
ALTER SYSTEM SET io_method = 'worker';
```

#### 2. Включить максимальную производительность (режим io_uring)
Этот режим доступен **только на Linux** и требует, чтобы PostgreSQL был собран с поддержкой `liburing`. Если ваша сборка это поддерживает, выполните:

```sql
ALTER SYSTEM SET io_method = 'io_uring';
```
После этого потребуется **перезапуск** сервера.

#### 3. Отключить AIO (режим sync)
Чтобы вернуть синхронный ввод-вывод (например, для отладки или сравнения):

```sql
ALTER SYSTEM SET io_method = 'sync';
```

### 💡 Важные детали
*   **Применение изменений**: После изменения `io_method` проверьте, требуется ли перезапуск, с помощью запроса: `SELECT name, setting, pending_restart FROM pg_settings WHERE name = 'io_method';`.
*   **Проверка поддержки `io_uring`**: Перед переключением убедитесь, что ваш сервер собран с `liburing`. Попытка установить `io_uring`, 
* сли поддержки нет, вызовет ошибку `invalid value for parameter "io_method"`.

*   **Область применения**: AIO в PostgreSQL 18 ускоряет только **чтение** (например, последовательное сканирование, bitmap heap scan, VACUUM). 
* Операции записи остаются синхронными.
* 

```bash
{
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    echo "Std ... "
    kill-pg
    env-pg ~/issues/18928/std
    # git-pg origin/std-14
    git-pg origin/1c-18
    install-pg-v2
    init-pg
    start-pg
  }
  {
    echo "Ent 1 ... "
    env-pg ~/issues/18928/ent-1
    # git-pg origin/18928-ent-18.7
    # git-pg origin/18928-ent-master
    git-pg origin/18928-ent-19.1
    patch-pg ${ppg}/patch/task/18928-v-elog-v1.patch
    
    # git-pg origin/18928-ent-18.7
    install-pg-v2
    init-pg
  }
  {
    echo "Ent 2 ... "
    env-pg ~/issues/18928/ent-2
    # git-pg origin/18928-ent-master
    git-pg origin/18928-ent-19.1
    patch-pg ${ppg}/patch/task/18928-v-elog-v1.patch
    
    # git-pg origin/ent-master
    install-pg-v2
    init-pg
  }
  {
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    token_time=$(date +%s.%6N)
    
    # Std --------------------------------------------------------------------------------------------------------------
    env-pg ~/issues/18928/std
    
    cd ${install} && (
      gunzip -c "/home/jomikk/Documents/Education/demodb/demo-20250901-3m.sql.gz" | ./bin/psql -d postgres 
    )
    psql-f "${ppg}/sql-by-tasks/16750-c-std-data-1.sql"
    export fp="$(psql-tAq 'select pg_relation_filepath('\''idx_readings_2025_11_brin'\'');')"
    stop-pg
    
    echo "fp : ${data}/${fp}"
    test -f ${data}//${fp} && (
      dd if=/dev/urandom of=${data}/${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted'
    ) || echo 'the file is NOT corrupted' 
    
    export std=${install}
    
    # Ent 1 ------------------------------------------------------------------------------------------------------------
    env-pg ~/issues/18928/ent-1
    
    cd ${install} && (
      echo "pwd : $(pwd)"
      ./bin/pg_upgrade -B ./bin -D ./data  -b ${std}/bin -d ${std}/data
    )
    set-conf-v2 "io_method:io_uring"
    start-pg
    
    # cd ${install} && (
    #   # Запуск ПГ под Valgrind
    #   export SRC=${repo}
    #   export BIN=${install}/bin
    #  
    #   ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
    # )
    
    cd ${install}
     
    for thread in $(seq 20);do
      (
        echo "pwd :: $(pwd)"
        ./bin/psql --pset=pager=off \
                   -d postgres \
                   -f "${ppg}/sql-by-tasks/16750-c-ent-data-1.sql"
        ./bin/psql --pset=pager=off \
                 -d demo \
                 -f "${ppg}/sql-by-tasks/16750-c-air.sql"
      ) &
    done 
    wait 
    stop-pg
    
    export tokens=(
      'pgaio_io_set_handle_relation'
      'StartReadBuffer'
      'ResOwnerReleaseBufferConvert'
      'LockBufferForConvert'
      'UnLockBufferAfterConvert'
      'ProcessConvertPage'
      'ProcessConvertPages'
      'VALGRINDERROR'
    )
    log-token-pg

    export ent1=${install}
    
    # Ent 2 ------------------------------------------------------------------------------------------------------------
    env-pg ~/issues/18928/ent-2
    
    cd ${install} && (
      echo "pwd : $(pwd)"
      ./bin/pg_upgrade -B ./bin -D ./data  -b ${ent1}/bin -d ${ent1}/data
    )
    set-conf-v2 "io_method:io_uring"
    start-pg
    
    cd ${install} && (
      # Запуск ПГ под Valgrind
      export SRC=${repo}
      export BIN=${install}/bin
     
      ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
    )
    
    cd ${install} && (
      echo "pwd ::: $(pwd)"
      ./bin/psql --pset=pager=off \
                 -d postgres \
                 -f "${ppg}/sql-by-tasks/16750-c-ent-data-1.sql"
      ./bin/psql --pset=pager=off \
                 -d demo \
                 -f "${ppg}/sql-by-tasks/16750-c-air.sql"
    )
    stop-pg
    
    export tokens=(
      'pgaio_io_set_handle_relation'
      'StartReadBuffer'
      'ResOwnerReleaseBufferConvert'
      'LockBufferForConvert'
      'UnLockBufferAfterConvert'
      'ProcessConvertPage'
      'ProcessConvertPages'
      'VALGRINDERROR'
    )
    log-token-pg
    
    # ------------------------------------------------------------------------------------------------------------------
    echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
    sleep 5
    
    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
    coredumpctl --no-pager --since="${since_time}" --until="now" # 1>/dev/null 2>&1;
  }
  cd ${home}
}
```

coredumpctl --no-pager --since="25 minutes ago"

## https://confluence.postgrespro.ru/spaces/hardwaretest/pages/394637091

Начали изучать и тестировать новое для отдела расширение pgpro_ofi_replication. Продолжаем исследовать pgpro_stats_2.
Продолжаем изучать проблему assert во время pgplsql, обнаруденную на SELECT autopart..., сократили воспроизведение до простого запроса,
нашли коммит на std от которого возникает ошибка, проблема от коммита не очевидна, при переносе на ванильный код - поведение повторяется.
Вопросы поддержки платформ e2k, у разработки сомнения в правильности подхода выделения и сроков существовании контейнера на сутки с 
возможностью дальнейшего продления на 7 дней и далее через инфру. Позиция пока такая - попробуем, но это правильно для CI, но не для разработки.

79526941d0a5cd43a73f6c06e1fe65f4dd4d4a02  (HEAD, origin/18928-ent-19.1)
--> commit date: 2026-09-30 13:31:37 +0300, author date: 2026-09-21 11:23:09 +0300
--> Maxim Orlov: [PGPRO-18928] Cosmetic improves for convert page stuff.




Program terminated with signal SIGABRT, Aborted.
#0  __GI_abort () at abort.c:95
95        ABORT_INSTRUCTION;
[Current thread is 1 (Thread 0x7fca635abb00 (LWP 312238))]
(gdb) bt
#0  __GI_abort () at abort.c:95
#1  0x000000000133db3b in ExceptionalCondition (conditionName=0x16f6440 "pg_atomic_read_u64(&buf_hdr->state) & BM_VALID",
fileName=0x16f5d00 "/home/jomikk/issues/18928/ent-1/build/../src/backend/storage/buffer/bufmgr.c", lineNumber=1782)
at /home/jomikk/issues/18928/ent-1/build/../src/backend/utils/error/assert.c:65
#2  0x0000000000ec1fdd in CheckReadBuffersOperation (operation=0x15be0d20, is_complete=true) at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/buffer/bufmgr.c:1782
#3  0x0000000000ec2b6a in WaitReadBuffers (operation=0x15be0d20) at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/buffer/bufmgr.c:2033
#4  0x0000000000eb970a in read_stream_next_buffer (stream=0x15bddee8, per_buffer_data=0x0) at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/aio/read_stream.c:1191
#5  0x00000000004bec2d in heap_fetch_next_buffer (scan=0x15bc4e30, dir=ForwardScanDirection) at /home/jomikk/issues/18928/ent-1/build/../src/backend/access/heap/heapam.c:818
#6  0x00000000004bf8e7 in heapgettup_pagemode (scan=0x15bc4e30, dir=ForwardScanDirection, nkeys=0, key=0x0, HeapKeyTest_cb=0x4bd4fd <HeapKeyTest>)
at /home/jomikk/issues/18928/ent-1/build/../src/backend/access/heap/heapam.c:1189
#7  0x00000000004c0e3f in heap_getnextslot_ext (sscan=0x15bc4e30, direction=ForwardScanDirection, slot=0x15b948a0, cb=0x4bd4fd <HeapKeyTest>)
at /home/jomikk/issues/18928/ent-1/build/../src/backend/access/heap/heapam.c:1596
#8  0x00000000004c0daf in heap_getnextslot (sscan=0x15bc4e30, direction=ForwardScanDirection, slot=0x15b948a0)
at /home/jomikk/issues/18928/ent-1/build/../src/backend/access/heap/heapam.c:1584
#9  0x0000000000a80cce in table_scan_getnextslot (sscan=0x15bc4e30, direction=ForwardScanDirection, slot=0x15b948a0)
at /home/jomikk/issues/18928/ent-1/build/../src/include/access/tableam.h:1151


#1  0x000000000133db3b in ExceptionalCondition (conditionName=0x16f6440 "pg_atomic_read_u64(&buf_hdr->state) & BM_VALID",
fileName=0x16f5d00 "/home/jomikk/issues/18928/ent-1/build/../src/backend/storage/buffer/bufmgr.c", lineNumber=1782)
at /home/jomikk/issues/18928/ent-1/build/../src/backend/utils/error/assert.c:65
65              abort();
(gdb) print conditionName
$1 = 0x16f6440 "pg_atomic_read_u64(&buf_hdr->state) & BM_VALID"

#2  0x0000000000ec1fdd in CheckReadBuffersOperation (operation=0x15be0d20, is_complete=true) at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/buffer/bufmgr.c:1782
1782                            Assert(pg_atomic_read_u64(&buf_hdr->state) & BM_VALID);
(gdb) print buf_hdr->state
$5 = {value = 2395996162}
(gdb)

-----------------------
Program terminated with signal SIGABRT, Aborted.
#0  __GI_abort () at abort.c:95
95        ABORT_INSTRUCTION;
(gdb) bt
#0  __GI_abort () at abort.c:95
#1  0x000000000133db3b in ExceptionalCondition (conditionName=0x16f6e99 "!(buf_state & BM_DIRTY)",
fileName=0x16f5d00 "/home/jomikk/issues/18928/ent-1/build/../src/backend/storage/buffer/bufmgr.c", lineNumber=8864)
at /home/jomikk/issues/18928/ent-1/build/../src/backend/utils/error/assert.c:65
#2  0x0000000000ed5e57 in buffer_stage_common (ioh=0x7fca3b5daf00, is_write=false, is_temp=false) at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/buffer/bufmgr.c:8864
#3  0x0000000000ed9d04 in shared_buffer_readv_stage (ioh=0x7fca3b5daf00, cb_data=8 '\b') at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/buffer/bufmgr.c:9934
#4  0x0000000000eae2f1 in pgaio_io_call_stage (ioh=0x7fca3b5daf00) at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/aio/aio_callback.c:239
#5  0x0000000000eaa808 in pgaio_io_stage (ioh=0x7fca3b5daf00, op=PGAIO_OP_READV) at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/aio/aio.c:447
#6  0x0000000000eb0b5c in pgaio_io_start_readv (ioh=0x7fca3b5daf00, fd=337, iovcnt=1, offset=3563520) at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/aio/aio_io.c:87
#7  0x0000000000f07461 in FileStartReadV (ioh=0x7fca3b5daf00, file=4, iovcnt=1, offset=3563520, wait_event_info=167772184)
at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/file/fd.c:3463
#8  0x0000000000f83fc1 in mdstartreadv (ioh=0x7fca3b5daf00, reln=0x15b3fa70, forknum=MAIN_FORKNUM, blocknum=435, buffers=0x7ffee4203be0, nblocks=1)
at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/smgr/md.c:1612
#9  0x0000000000f8c02e in smgrstartreadv (ioh=0x7fca3b5daf00, reln=0x15b3fa70, forknum=MAIN_FORKNUM, blocknum=435, buffers=0x7ffee4203be0, nblocks=1)
at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/smgr/smgr.c:1022
#10 0x0000000000ec342b in AsyncReadBuffers (operation=0x15ba78e0, nblocks_progress=0x7ffee42040f8)
at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/buffer/bufmgr.c:2283
#11 0x0000000000ec174a in StartReadBuffersImpl (operation=0x15ba78e0, buffers=0x15ba4c78, blockNum=435, nblocks=0x7ffee42040f8, flags=8, allow_forwarding=false)
at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/buffer/bufmgr.c:1613

(gdb) frame 2
#2  0x0000000000ed5e57 in buffer_stage_common (ioh=0x7fca3b5daf00, is_write=false, is_temp=false) at /home/jomikk/issues/18928/ent-1/build/../src/backend/storage/buffer/bufmgr.c:8864
8864                            Assert(!(buf_state & BM_DIRTY));
(gdb) print buf_hdr->state
$1 = {value = 2395734017}
(gdb)



```bash
{
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  # Собираем биха кластер
  {
    # ---------------------------------------------------------------------------
    echo "Node #1 (Start leader)"
    kill-pg 5432
    env-pg ~/issues/18928/node_1
    ## git-pg origin/20623-ent-18.6
    # git-pg origin/20740-ent-17 Ok
    # git-pg origin/20740-ent-18 Ok
    # git-pg origin/ent-19 Ok
    git-pg origin/std-18
    install-pg-v2 5432
    # Use valgrind :
    # install-valgrind 5432

    echo "Biha, Node #1"
    git-biha origin/std-18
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
    export std1=${install}
    # Use valgrind :
    # export valgrind=${notes}/bash/pg_valgrind[dot-ci-from-repo].sh
    # start-valgrind
  }
  {
    # ---------------------------------------------------------------------------
    echo "Node #2"
    kill-pg 54321
    env-pg ~/issues/18928/node_2
    ## git-pg origin/20623-ent-18.6
    # git-pg origin/20740-ent-17
    # git-pg origin/20740-ent-18
    # git-pg origin/ent-19
    git-pg origin/std-18 
    install-pg-v2 54321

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
    export std2=${install}
  }
  {
    # ---------------------------------------------------------------------------
    echo "Node #3"
    kill-pg 54331
    env-pg ~/issues/18928/node_3
    ## git-pg origin/20623-ent-18.6
    # git-pg origin/20740-ent-17
    # git-pg origin/20740-ent-18
    # git-pg origin/ent-19
    git-pg origin/std-18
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
    export std3=${install}
  }
  # Наполняем кластер данными
  {  
    env-pg ~/issues/18928/node_1
    
    cd ${install} && (
      gunzip -c "/home/jomikk/Documents/Education/demodb/demo-20250901-3m.sql.gz" | ./bin/psql -d postgres 
    )
    psql-f "${ppg}/sql-by-tasks/16750-c-std-data-1.sql"
    export fp="$(psql-tAq 'select pg_relation_filepath('\''idx_readings_2025_11_brin'\'');')"
    stop-pg
    
    echo "fp : ${data}/${fp}"
    test -f ${data}//${fp} && (
      dd if=/dev/urandom of=${data}/${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted'
    ) || echo 'the file is NOT corrupted'
    sleep 20
  }
  {
    # Сначала останавливаем последователей
    env-pg ~/issues/18928/node_3
    stop-pg
    env-pg ~/issues/18928/node_2
    stop-pg  
    # Остановливаем лидера последним
    env-pg ~/issues/18928/node_1
    stop-pg
  }
  # Собираем новые ноды Ent
  {
    # ---------------------------------------------------------------------------
    echo "Node #1 (Start leader)"
    env-pg ~/issues/18928/ent_node_1
    git-pg origin/18928-ent-19.1
    install-pg-v2 5432
    init-pg
    # ---------------------------------------------------------------------------
    echo "Node #2"
    env-pg ~/issues/18928/ent_node_2
    git-pg origin/18928-ent-19.1
    install-pg-v2 54321
    init-pg
    # ---------------------------------------------------------------------------
    echo "Node #3"
    env-pg ~/issues/18928/ent_node_3
    git-pg origin/18928-ent-19.1
    install-pg 54331
    init-pg
  }
  # Сценарий ниже не работает
  {
    # ---------------------------------------------------------------------------
    echo "Node #1 (Start leader)"
    env-pg ~/issues/18928/ent_node_1
    
    cd ${install} && (
      echo "pwd : $(pwd)"
      ./bin/pg_upgrade -B ./bin -D ./data  -b ${std1}/bin -d ${std1}/data
    )
    set-conf-v2 "io_method:io_uring"
    start-pg
    # ---------------------------------------------------------------------------
    echo "Node #2"
    env-pg ~/issues/18928/ent_node_2
    
    cd ${install} && (
      echo "pwd : $(pwd)"
      ./bin/pg_upgrade -B ./bin -D ./data  -b ${std2}/bin -d ${std2}/data
    )
    set-conf-v2 "io_method:io_uring"
    start-pg
    # ---------------------------------------------------------------------------
    echo "Node #3"
    env-pg ~/issues/18928/ent_node_3
    
    cd ${install} && (
      echo "pwd : $(pwd)"
      ./bin/pg_upgrade -B ./bin -D ./data  -b ${std3}/bin -d ${std3}/data
    )
    set-conf-v2 "io_method:io_uring"
    start-pg
  }
  {
    env-pg ~/issues/18928/ent_node_1
    cd ${install}
     
    for thread in $(seq 20);do
      (
        echo "pwd :: $(pwd)"
        ./bin/psql --pset=pager=off \
                   -d postgres \
                   -f "${ppg}/sql-by-tasks/16750-c-ent-data-1.sql"
        ./bin/psql --pset=pager=off \
                 -d demo \
                 -f "${ppg}/sql-by-tasks/16750-c-air.sql"
      ) &
    done 
    wait 
    stop-pg
  }  
}
```

Обновление BiHA-кластера с помощью pg_upgrade

Официальная процедура **«Migrating the BiHA Cluster to Version 18.X Using pg_upgrade»** предназначена для перехода **с Postgres Pro Enterprise 16.X или 17.X на 18.X**, когда допустима остановка БД. Если нужно минимальное время простоя (только с 17.X → 18.X), есть отдельная процедура с минимальным простоем на основе специальных команд `bihactl`.

> ⚠️ **Важно:** pg_upgrade не умеет обновлять BiHA-кластер «как есть» — сначала BiHA полностью удаляется, кластер превращается в обычный ведущий-ведомый, обновляется через pg_upgrade, а затем BiHA создаётся заново. Откат на старую версию не поддерживается.

## Шаг 0. Выберите способ и подготовьтесь

- Проверьте, что вам подходит pg_upgrade-сценарий (допустим простой). Для 17.X → 18.X с минимальным простоем используйте `bihactl upgrade` (отдельная процедура).
- Установите новые бинарники Postgres Pro Enterprise 18.X. **Не используйте** пакет `postgrespro-ent-18` (во избежание конфликтов) — ставьте отдельные пакеты, автозапуск сервера включите вручную.
- Выполните процедуру предварительно в тестовом окружении.

## Шаг 1. Полностью удалите biha

Это обязательный шаг — процедура «Removing biha» (выполняется на работающем кластере):

1. **На каждом последователе** сохраните параметры репликации:
   ```sql
   SHOW primary_conninfo;
   SHOW primary_slot_name;
   ```
2. **На лидере** (состояние `LEADER_RW`, база `biha_db`) удалите расширение:
   ```sql
   biha_db=# DROP EXTENSION biha;
   ```
3. **Остановите все узлы** кластера:
   ```bash
   pg_ctl stop -D <PGDATA>
   ```
4. **На всех узлах**:
    - удалите директиву `include 'postgresql.biha.conf'` из `postgresql.conf`;
    - удалите `biha` из `shared_preload_libraries` в `postgresql.conf` (и в `postgresql.auto.conf`, если есть);
    - удалите все файлы из каталога `pg_biha`.
5. **На каждом последователе** добавьте в `postgresql.conf` сохранённые `primary_conninfo` и `primary_slot_name`.
6. **Запустите все узлы**:
   ```bash
   pg_ctl start -D <PGDATA>
   ```

Теперь у вас обычный кластер ведущий-ведомый (primary + standbys).

## Шаг 2. (Опционально) Удалите роль biha_replication_user

Удаление роли требуется, если вы хотите задать **новый пароль** при миграции — `bihactl` не умеет менять пароль существующей роли:

```sql
DROP ROLE biha_replication_user;
```

Если оставляете роль — пароль можно поменять вручную через `ALTER ROLE`.

## Шаг 3. Остановите все узлы

```bash
pg_ctl stop -D <PGDATA> -m fast
```

## Шаг 4. Обновите узлы через pg_upgrade

Обновляется **каждый узел** по стандартной инструкции pg_upgrade (запускать нужно pg_upgrade **новой** версии):

1. Установите новые бинарники 18.X на всех узлах.
2. Инициализируйте новый кластер совместимыми параметрами `initdb` — **особое внимание проверке контрольных сумм (checksums)** старого кластера:
   ```bash
   initdb -D <новый_PGDATA> --data-checksums ...
   ```
   Новый кластер **не запускайте**.
3. Установите shared object файлы расширений, использовавшихся в старом кластере (pgcrypto и т.п.), в новый кластер.
4. Скопируйте пользовательские файлы полнотекстового поиска (словари и т.д.).
5. Настройте аутентификацию (peer или `~/.pgpass`) — pg_upgrade будет подключаться к обоим серверам.
6. Убедитесь, что оба сервера остановлены.
7. Запустите pg_upgrade:
   ```bash
   pg_upgrade \
     --old-datadir <старый_PGDATA> \
     --new-datadir <новый_PGDATA> \
     --old-bindir <путь/к/старым/bin> \
     --new-bindir <путь/к/новым/bin> \
     --link --jobs <число_ядер>
   ```
    - `--link` (или `--clone`) сильно ускоряет обновление и экономит место; требует, чтобы старый и новый каталоги были в одной файловой системе.
    - **Нельзя использовать `--swap`** при переходе на Postgres Pro Enterprise из PostgreSQL/Standard и из Enterprise ниже версии 14 (несовместимость заголовков heap/FSM страниц и формата visibility map).
    - Сначала можно прогнать `pg_upgrade --check`.
8. Если pg_upgrade создал SQL-файлы в текущем каталоге — выполните их.
9. **Для standby-узлов**: если использовали link-режим, standby можно быстро обновить через rsync с primary (не запуская на них pg_upgrade):
   ```bash
   rsync --archive --delete --hard-links --size-only --no-inc-recursive \
         /opt/PostgreSQL/17 /opt/PostgreSQL/18 standby.example.com:/opt/PostgreSQL
   ```
   Перед этим убедитесь, что старые standby догнали primary (сравните «Latest checkpoint location» через `pg_controldata` на primary и standby), а `wal_level` не `minimal`.

## Шаг 5. Преобразуйте ведущий узел в лидера

На сервере, где размещён бывший primary (теперь уже версии 18.X):

```bash
bihactl cluster init --convert \
    --biha-node-id=1 \
    --biha-listen-addresses=<адреса> \
    --port=<порт_PostgresPro> \
    --biha-port=<порт_biha> \
    --nquorum=<количество_узлов> \
    --pgdata=<PGDATA_лидера>
```

Если имя суперпользователя не `postgres`, укажите `--username`. На этом этапе можно снова настроить SSL, кворумную синхронную репликацию и аутентификацию для `biha_replication_user`. Будет сгенерирована «магическая» строка — сохраните её для добавления последователей.

Запустите лидера:
```bash
pg_ctl start -D <PGDATA_лидера> -l <файл_журнала>
```

Проверьте статус:
```sql
biha_db=# SELECT * FROM biha.status_v;
```

## Шаг 6. Добавьте последователей

- **Если standby обновлялись через rsync** — конвертируйте их в последователей:
  ```bash
  bihactl node add <...> --convert-standby
  ```
- **Если rsync не использовался** — добавьте последователей с нуля (через `bihactl node add` с «магической» строкой, `-s`).

## Шаг 7. (Опционально) Восстановите узел-рефери

Рефери нельзя обновить «на месте»:

1. На бывшем узле-рефери удалите каталог `PGDATA`.
2. Создайте рефери заново.

---

## Дополнительно: минорное обновление (18.X → 18.6)

Если вы уже на 18.X и обновляетесь в пределах мажорной версии, процедура другая — поочерёдная, без полного удаления BiHA:

1. Остановите одного последователя (`pg_ctl stop`), обновите его, запустите.
2. Повысьте его через `biha.set_leader`.
3. Остановите, обновите и запустите остальных последователей и старого лидера.
4. Верните лидерство старому узлу через `biha.set_leader`.
5. На лидере: `ALTER EXTENSION biha UPDATE;`
6. Рефери в режиме `referee` обновить нельзя — удалите (`biha.remove_node`), удалите его PGDATA и создайте заново.

---

Если уточните, **с какой версии на какую** вы переходите и **какой простой допустим** — могу расписать конкретный сценарий (pg_upgrade vs. минимальный простой через `bihactl upgrade`).


## https://jira.postgrespro.ru/browse/PGPRO-20973

sudo useradd -m test
sudo passwd test 
qazxc12345678

```bash
{
  {
    source ${ppg}/bash/header-func-pg.sh
  }
for repeat in $(seq 100);do
  {
    killall postgres
  }
  {
    echo "Ent ... "
    kill-pg
    env-pg ~/issues/20973/ent
    # git-pg 187eb749895ebdb5fba50502746bc53a53a7e11b
    git-pg origin/20973-1c-master
    
    cd ${repo}/contrib && rm -rf online_analyze
    mkdir -p ${repo}/contrib/online_analyze
    cd ${repo}/contrib/online_analyze && (
      echo "repo online_analyze : $(pwd)"
      hub1='git@git.postgrespro.ru:external-pkgs/online_analyze.git'
      hub2='https://git.postgrespro.ru/external-pkgs/online_analyze.git'
      (ls -A . 1>/dev/null 2>&1) && (
        test -z "$(ls -A . )" && (
          git clone ${hub1} . || git clone ${hub2} .
        )
      )
      git checkout -f a827d90017b55a32521be401da1dbb27d66fc59c
    )
    export patch=${ppg}/patch/task/20973-fix-v1.diff
    export contrib=${repo}/contrib/online_analyze
    test -f "${patch}" && (
      git -C ${contrib} apply --check --allow-empty "${patch}" && (
        git -C ${contrib} apply --allow-empty "${patch}" && echo "git -C \${contrib} apply ${patch}"
      ) || exit 0
    )
    install-pg-v3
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
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    # ------------------------------------------------------
    i=0
    while true; do
      token_time=$(date +%s.%6N)
      stop-pg
      rm -rf ${data} || true
      init-pg
        set-conf "log_line_prefix:'%m [%p] XID:[(%x)] VTXID:%v '"
        set-conf "log_min_messages:debug5"
        set-conf "log_min_error_statement:debug5"
        set-conf "log_statement:'all'"
        set-conf "log_connections:on"
        set-conf "log_disconnections:on"
        set-conf "log_lock_waits:on"
        set-conf "log_lock_failures:on"
        set-conf "shared_preload_libraries:'online_analyze'"
        set-conf "lock_timeout:'5s'"
      start-pg
      
      # v1
      # psql-c "select version();"
      # Запуск сервера должен быть под тем пользователем/ролью под которой писался лог для реплая
      # либо заменить пользователя в повторяемых логах на пользователя созданного по умолчанию при создании сервера
      LD_LIBRARY_PATH=${install}/lib ${repo}/../pgreplay/bin/pgreplay \
        -h localhost \
        -p 5432 \
        -U jomikk \
        ${ppg}/upload/20973/logfile2;
      
      # v3
      # psql-c "select version();"
      # psql-f "${notes}/sql-by-tasks/20933-assert-init.sql" # 1>/dev/null 2>&1
      # for j in $(seq 10);do
      #   psql-f "${notes}/sql-by-tasks/20933-assert-v3.sql" 1>/dev/null 2>&1 &
      # done
      # wait
      
      # cp ${data}/postgresql.log ${repo}/../upload/postgresql_${token_time}.log
      
      echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
      sleep 5
      
      i=$((i + 1))
      since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
      if coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1; then
        {
          echo ">"
          echo "> ${repeat}"
          git -C ${repo} --no-pager log -n 1 --date=iso --pretty=format:"${gitmsg}"
          coredumpctl --no-pager --since="${since_time}" --until="now"
          echo "step : ${i}, time (begin,since,end) : ${begin_time} - ${since_time} - $(date +'%Y-%m-%d %H:%M:%S')"
          echo "------------------------------------------------------------"
          echo
        } | tee -a ~/20973-loop100.log
        break
      fi
      echo ">"
      echo "step : ${i}, time : ${since_time} - $(date +'%Y-%m-%d %H:%M:%S')"
      echo "------------------------------------------------------------"
      echo
      [[ ${i} -gt 100 ]] && break;
    done
  }
  cd ${home}
done
}
# coredumpctl --no-pager --since="20 minutes ago" --until="now"
```

```bash
LD_LIBRARY_PATH=/home/test/pg18/lib  ~/pgreplay/pgreplay -f -o logfile.replay logfile
grep -a -E '^(/\*\+|SELECT|INSERT|UPDATE|DELETE|CREATE|ALTER|DROP|WITH|--|/\*)' logfile.replay > logfile.sql

~/issues/20973/pgreplay/bin/pgreplay -f -o ${ppg}/upload/20973/logfile.replay ${ppg}/upload/20973/logfile




LD_LIBRARY_PATH=${install}/lib ${repo}/../pgreplay/bin/pgreplay -f -o ${ppg}/upload/20973/logfile.replay2 ${ppg}/upload/20973/logfile
      # v1
      # LD_LIBRARY_PATH=${install}/lib  ${repo}/../pgreplay/bin/pgreplay -f -o ${repo}/../upload/output_${i}.replay ${repo}/../logfile
      # grep -a -E '^(/\*\+|SELECT|INSERT|UPDATE|DELETE|CREATE|ALTER|DROP|WITH|--|/\*)' ${repo}/../upload/output_${i}.replay > ${repo}/../upload/ddl_${i}.sql
      # [[ ${i} -gt 5 ]] && break;
      
      #
 


ssh -p 22069 test@tstfrm5.l.postgrespro.ru
# Пароль TestPass1

# После входа:
export PATH=/home/test/pg18/bin:$PATH
export PAGER=cat
cd meow
./repro.sh
```




Интересно выходит.

на наших тестах видим

Parse statistics
================

Log lines read: 83
Total SQL statements processed: 16
Simple SQL statements processed: 16

а на ВМ твоей видим
Parse statistics ================
Log lines read: 83
Total SQL statements processed: 27
Simple SQL statements processed: 27





## https://jira.postgrespro.ru/browse/PGPRO-21178



```bash
{
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    echo "Ent ... "
    kill-pg
    env-pg ~/issues/21178/ent
    git-pg origin/21178-ent-16
    install-pg
    init-pg
    start-pg
  }
  {
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    token_time=$(date +%s.%6N)
    cd ${build} && (
      echo "- 1 -"
      # make -sj$(nproc) -C src/test/regress installcheck
      make -sj$(nproc) -C src/test installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
      
      # echo "- 2 -"
      # make -s -C src/test installcheck
      
      # make -sj$(nproc) -C src/test/cfs installcheck
      make -sj$(nproc) -C src/test/xid-64 installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    )
    
    cd ${install} && (
      # Запуск ПГ под Valgrind
      export SRC=${repo}
      export BIN=${install}/bin
     
      ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
      ./bin/psql --pset=pager=off \
                  -d "postgres" \
                  -c "select pg_backend_pid(), version();"
    )
     
    cd ${build} && (
      echo "- 3 -"
      # make -sj$(nproc) -C src/test/regress installcheck
      make -sj$(nproc) -C src/test installcheck
      make -sj$(nproc) -C src/test/xid-64 installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    )
    
    echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
    sleep 5

    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1;
  }
  cd ${home}
}
```





```text
Карл Бушби, бывший десантник британской армии, 
поставил себе цель добраться из Южной Америки до родного города Халл (Hull) в Англии, 
не используя никакой транспорт — только пешком и вплавь.

Старт: 1 ноября 1998 года, город Пунта-Аренас, Чили.

Правила: не пользоваться транспортом и не срезать путь. 
Если приходилось прерывать маршрут, он возвращался точно в ту же точку, где остановился.

Масштаб: за 28 лет он прошёл более 48 000 км через 29 стран .

Ключевые этапы пути:

Южная и Северная Америка: прошёл через опасный Дарьенский пробел (джунгли на границе Колумбии и Панамы).

Берингов пролив: в 2006 году пересёк его по льду из Аляски в Россию.

Азия и Европа: прошёл через Сибирь, переплыл Каспийское море (31 день).

Ла-Манш: последним серьёзным препятствием стал пролив между Францией и Англией. 
Ему отказали в проходе через туннель под Ла-Маншем, поэтому он переплыл его — провёл в воде около 20 часов за три дня.

5 октября 2026 года Бушби ступил на британскую землю в районе Дувра. 
Сейчас ему 57 лет, и до родного дома в Халле оставалось около 250 миль (400 км) пешком.
```




## https://jira.postgrespro.ru/browse/PGPRO-20065



```bash
{
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    echo "Ent ... "
    kill-pg
    env-pg ~/issues/20065/ent
    # # Точку ответвления А можно найти отдельно:
    # git merge-base origin/ent-master origin/20065-ent-master
    git-pg e7baef5dd989fb5e0dbfedae19cb753cc775a8d8
    
    # VALGRINDERROR : /home/jomikk/issues/20065/test-v1-postgresql.log
    # git-pg origin/20065-ent-19.1
    # patch-pg ${ppg}/patch/task/20065-v-elog-v1.patch
    install-pg
    # install-pg-ci
    init-pg
    start-pg
  }
  {
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    token_time=$(date +%s.%6N)
    
    tokens=(
      'ri_fastpath_is_applicable : 1'
      'ri_fastpath_is_applicable : 2'
      'VALGRINDERROR'
    );
      
    cd ${build} && (
      echo "- 1 -"
      # make -sj$(nproc) -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl
      make -sj$(nproc) -C src/test installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
      
      # make -sj$(nproc) -C src/test/isolation installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
      
      
      # make -sj$(nproc) -C src/test/regress check # PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
      # make -sj$(nproc) -C src/test/regress installcheck # PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
      
      # echo "- 2 -"
      # make -s -C src/test installcheck
      
      # make -sj$(nproc) -C src/test/cfs installcheck
      # make -sj$(nproc) -C src/test/xid-64 installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    )
    
    log-token-pg
    
    cd ${install} && (
      # Запуск ПГ под Valgrind
      export SRC=${repo}
      export BIN=${install}/bin
     
      ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
      ./bin/psql --pset=pager=off \
                  -d "postgres" \
                  -c "select pg_backend_pid(), version();"
    )
    
    cd ${build} && (
      echo "- 3 -"
      # make -sj$(nproc) -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl
      # make -sj$(nproc) -C src/test/regress installcheck
      make -sj$(nproc) -C src/test installcheck
      # make -sj$(nproc) -C src/test/xid-64 installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    )
    
    log-token-pg
    
    echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
    sleep 5

    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1;
  }
  cd ${home}
}
```

```bash
git diff 0d389727119a4550f1eb43a8137929769af0c6c6 3cb88ea85993a3987d21ebd3753222a5d8fb2c87 -- src/test/regress/expected/foreign_key.out
git show 0d389727119a4550f1eb43a8137929769af0c6c6

```

i.mikhaylovskiy@dev0-001:~$ cat /etc/os-release
PRETTY_NAME="Astra Linux (Leningrad 8.1)"
NAME="Astra Linux (Leningrad)"
ID=astra
ID_LIKE=debian
ANSI_COLOR="1;31"
HOME_URL="http://astralinux.ru"
SUPPORT_URL="http://astralinux.ru/support"
VARIANT_ID=leningrad
VARIANT=Leningrad
LOGO=astra
VERSION_ID=8.1
VERSION_CODENAME=leningrad
i.mikhaylovskiy@dev0-001:~$ gcc --version
lcc:1.23.21:Dec--9-2019:e2k-v4-linux
gcc (GCC) 5.5.0 compatible



HEAD is now at 11ae84fd582 [PGPRO-20065] Disable fast path (probe the PK unique index directly) for case share_lock_fk=on and enable_fk_scalability=on
11ae84fd582089095ddd28e14cdad3348ddae4f1  (HEAD, origin/20065-ent-master)
--> commit date: 2026-10-03 00:59:50 +0300, author date: 2026-09-24 21:34:32 +0300
--> Koval Dmitry: [PGPRO-20065] Disable fast path (probe the PK unique index directly) for case share_lock_fk=on and enable_fk_scalability=on

313d929f1ff1731f991871759c80b1c3cea8e99f
--> commit date: 2026-10-03 00:59:20 +0300, author date: 2026-09-24 20:10:56 +0300
--> Koval Dmitry: [PGPRO-20065] Restore previous foreign_key output

e7baef5dd989fb5e0dbfedae19cb753cc775a8d8
--> commit date: 2026-10-02 17:30:44 +0300, author date: 2026-10-02 16:41:29 +0300
--> a.gubareva: [DOC][PGPRO-20866]Change year to dbtimestamp in legal.sgml


```markdown
Какому устройству обычно дают такие имена /dev/hidraw6?


Устройство `/dev/hidraw6` — это не какое-то конкретное физическое устройство, а **интерфейс доступа к устройствам HID (Human Interface Device)** в Linux. Номер `6` в имени — это просто порядковый номер, присвоенный ядром при подключении устройства, он **не является фиксированным** и может измениться после перезагрузки или при подключении других устройств.

### 🔍 Что такое hidraw

`hidraw` — это драйвер в ядре Linux, который предоставляет **интерфейс «сырого» доступа** к USB- или Bluetooth-устройствам HID (таким как клавиатуры, мыши, геймпады, специализированные контроллеры и т.д.). В отличие от традиционного `hiddev`, который анализирует и преобразует данные, `hidraw` передаёт данные в пользовательское пространство **без изменений**, что удобно для разработки драйверов или работы с нестандартными устройствами.

### 🎯 Какому устройству обычно соответствует

Поскольку номер присваивается динамически, по одному лишь `/dev/hidraw6` невозможно определить, что это за устройство. В результатах поиска встречались различные примеры устройств, соответствующих этому узлу:

*   **USB-устройство HID общего назначения**: например, тестовое устройство с идентификатором `1915:521F`.
*   **Устройство с интерфейсом Bluetooth HID**: например, дисплей Braille Humanware Brailliant BI 40X (в некоторых системах).
*   **Периферийные устройства компьютера**: например, USB-устройство производства Logitech.
*   **Специализированное устройство хранения**: например, устройство Pace EHD100SD (также имеет интерфейс hidraw).

### 💡 Как точно определить, что это за устройство

Чтобы узнать, какое именно физическое устройство скрывается за `/dev/hidraw6`, можно использовать следующие команды:

1.  **Просмотр информации через udev**:
    ```bash
    udevadm info --attribute-walk --name=/dev/hidraw6
    ```
    Эта команда покажет цепочку родительских устройств, включая VID (идентификатор производителя) и PID (идентификатор продукта), что позволит идентифицировать конкретное устройство.

2.  **Просмотр системного журнала**:
    ```bash
    dmesg | grep hidraw6
    ```
    При подключении устройства ядро обычно выводит информацию о нём (например, `hid-generic 0003:XXXX:XXXX... hidraw6`), что позволяет напрямую увидеть производителя и название модели.

Если вам нужно, я могу помочь вам интерпретировать вывод этих команд.


Проблема в работе с токеном авторизации

Добрый день.
Такая проблема - после включения ноутбука (ОС  - Linux, Fedora) токен при нажатии на кнопочку  долго моргает индикатором, 
но никакого дополнительного код авторизации не генерирует. Начинает работать, только, 
если подключится к ВПН используя приложение Алладин, после этого позволяет пользоваться.




```


| o db71e48dc6dc4fecb3a90009ff60d91b16dc2b4e  (tag: MM-std-master-23.09.2026-798bdcae-R1, origin/20731-std-master)
| |    --> commit date: 2026-09-23 16:35:55 +0300, author date: 2026-09-23 16:35:55 +0300
| |    --> Sofia Kopikova: PGPRO-20731, PGPRO-20733 return old fields order to PROC_HDR structure
| |
| | o cb9cdb0bb3c87e9c1e342841ad8904154c6b8bed
| | |    --> commit date: 2026-09-29 16:36:52 +0300, author date: 2026-09-07 16:18:24 +0300
| | |    --> e.marchenko: [DOC][PGPRO-18116] Add description of MSQL-like features
| | |
| | | o 64a2ca9ea2b8d71739f4afa12fda52564cb9aafb  (tag: MM-std-master-30.09.2026-0c5d6269)
| | | |    --> commit date: 2026-09-30 11:03:36 +0700, author date: 2026-09-30 11:03:36 +0700
| | | |    --> Grigorii Novikov: Merge branch 'std-master' into 20781-std-master
| | | |
| | | | o ff543474cba78399a2ca1c43aaedac61868d39f1
| | | | |    --> commit date: 2026-09-29 18:13:59 +0300, author date: 2026-09-29 18:13:59 +0300
| | | | |    --> Marina Polyakova: Merge remote-tracking branch 'origin/20731-1c-master' into 20731-std-master
| | | | |
| | | | | o 1e7dc812bb98f6601c0260f5fe686a1d95260f82  (origin/21084-ent-master)
| | | | | |    --> commit date: 2026-10-06 22:51:35 +0300, author date: 2026-09-29 17:14:41 +0300
| | | | | |    --> K



## https://jira.postgrespro.ru/browse/PGPRO-16485


```bash
{
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    echo "Ent ... "
    kill-pg
    env-pg ~/issues/16485/ent
    git-pg 8756e5faeb4d50daa38ae5883095d947b0828281
    install-pg-v2
    init-pg
    # start-pg
  }
  {
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    token_time=$(date +%s.%6N)
    
    tokens=(
      'ri_fastpath_is_applicable : 1'
      'ri_fastpath_is_applicable : 2'
      'VALGRINDERROR'
    );
      
    cd ${build} && (
      while true; do
        echo "- 1 -"
        make -sj$(nproc) -C src/test/recovery check
      done
    )
    
    # log-token-pg
    # 
    # cd ${install} && (
    #   # Запуск ПГ под Valgrind
    #   export SRC=${repo}
    #   export BIN=${install}/bin
    #  
    #   ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
    #   ./bin/psql --pset=pager=off \
    #               -d "postgres" \
    #               -c "select pg_backend_pid(), version();"
    # )
    # 
    # cd ${build} && (
    #   echo "- 3 -"
    #   # make -sj$(nproc) -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl
    #   # make -sj$(nproc) -C src/test/regress installcheck
    #   make -sj$(nproc) -C src/test installcheck
    #   # make -sj$(nproc) -C src/test/xid-64 installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    # )
    # 
    # log-token-pg
    
    echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
    sleep 5

    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1;
  }
  cd ${home}
}
```

https://jira.postgrespro.ru/browse/PGPRO-21230

```bash
# Условие означает: MVER в диапазоне 15–18 (включительно) И USE_LZ4 не пустая
if [ "$MVER" -ge "15" ] && [ "$MVER" -le "18" ] && [ -n "$USE_LZ4" ];
then
  wal_compression=lz4
else
  wal_compression=on
fi
```

```bash
{
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    token_time=$(date +%s.%6N)
    
    branches=(
      'origin/21230-1c-14'
      'origin/21230-1c-15'
      'origin/21230-1c-16'
      'origin/21230-1c-17'
      'origin/21230-1c-18'
      'origin/21230-1c-19'
      'origin/21230-1c-master'
      'origin/21230-std-14'
      'origin/21230-std-15'
      'origin/21230-std-16'
      'origin/21230-std-17'
      'origin/21230-std-18'
      'origin/21230-std-19'
      'origin/21230-std-master'
      'origin/21230-ent-14'
      'origin/21230-ent-15'
      'origin/21230-ent-16'
      'origin/21230-ent-17'
      'origin/21230-ent-18'
      'origin/21230-ent-19'
      'origin/21230-ent-master'
    );
    for branch in "${branches[@]}"; do 
      {
        echo "Ent / ${branch} ... "
        kill-pg
        env-pg ~/issues/21230/ent
        git-pg ${branch}
        install-pg
        init-pg
        start-pg
        get-guc2 "wal_compression"
        stop-pg
      }
      {   
        echo "Ent / ${branch} / --enable-pgpro-tune ... "
        git-pg ${branch}
        install-pg-v2
        init-pg
        start-pg
        get-guc2 "wal_compression"
        stop-pg
      }
      echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
      sleep 5    
    done

    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1;
  }
  cd ${home}
}
```

## https://jira.postgrespro.ru/browse/PGPRO-20849


```bash
{
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    branches=(
      'origin/20849-std-master'
      'origin/20849-std-19.1'
      'origin/20849-std-14.25'
      'origin/20849-std-15.20'
      'origin/20849-std-16.16'
      'origin/20849-std-17.12'
      'origin/20849-std-18.7'
    );
    for branch in "${branches[@]}"; do 
      {
        echo "Ent / ${branch} ... "
        kill-pg
        env-pg ~/issues/20849/ent
        git-pg ${branch}
        # git-pg 2e13bdd43253d07771f2c8fd22a0787c171f5c7f
        patch-pg ${ppg}/patch/task/20849-simple_reproduce.patch
        install-pg
        init-pg
        start-pg
      }    
      {
        begin_time=$(date +'%Y-%m-%d %H:%M:%S')
        token_time=$(date +%s.%6N)
        
        tokens=(
          'ri_fastpath_is_applicable : 1'
          'ri_fastpath_is_applicable : 2'
          'VALGRINDERROR'
        );
          
        cd ${build} && (
          echo "- 1 -"
          make -sj$(nproc) -C src/test/modules/injection_points check
        )
        
        log-token-pg
        
        cd ${install} && (
          # Запуск ПГ под Valgrind
          export SRC=${repo}
          export BIN=${install}/bin
         
          ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
          ./bin/psql --pset=pager=off \
                      -d "postgres" \
                      -c "select pg_backend_pid(), version();"
        )
        
        cd ${build} && (
          echo "- 2 -"
          make -sj$(nproc) -C src/test/modules/injection_points check
          # echo "- 3 -" 
          # make -sj$(nproc) -C src/test installcheck
        )
        
        log-token-pg
        
        echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
        sleep 5
    
        since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
        coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1;
      }    
    done
  }



  cd ${home}
}
```


## https://jira.postgrespro.ru/browse/PGPRO-21602


```bash
{
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    branches=(
      'origin/ent-master'
      'origin/ent-19'
    );
    for branch in "${branches[@]}"; do 
      {
        echo "Ent / ${branch} ... "
        kill-pg
        env-pg ~/issues/20849/ent
        git-pg ${branch}
        
        # cd ${repo}/contrib && rm -rf wal2json
        # mkdir -p ${repo}/contrib/wal2json
        # cd ${repo}/contrib/wal2json && (
        #   echo "repo online_analyze : $(pwd)"
        #   hub1='git@git.postgrespro.ru:pgpro-dev/wal2json.git'
        #   hub2='https://git.postgrespro.ru/pgpro-dev/wal2json.git'
        #   (ls -A . 1>/dev/null 2>&1) && (
        #     test -z "$(ls -A . )" && (
        #       git clone ${hub1} . || git clone ${hub2} .
        #     )
        #   )
        #   git checkout -f origin/pgpro
        # )
        install-pg
        # cd ${repo} && make -C contrib/wal2json USE_PGXS=1 PG_CONFIG=${install}/bin/pg_config install
        init-pg
        set-conf-v2 "wal_level:logical"
        start-pg
        
        psql-c "SELECT * FROM pg_available_extensions WHERE name = 'wal2json'"
        ls -l /home/jomikk/issues/20849/ent/build/install/lib/postgresql/wal2json.so
      }    
      {
        begin_time=$(date +'%Y-%m-%d %H:%M:%S')
        token_time=$(date +%s.%6N)
        
        tokens=(
          'ri_fastpath_is_applicable : 1'
          'ri_fastpath_is_applicable : 2'
          'VALGRINDERROR'
        );
          
        cd ${build} && (
          echo "- 1 -"
          make -sj$(nproc) -C src/test/regress check
        )
        
        log-token-pg
        
        cd ${install} && (
          # Запуск ПГ под Valgrind
          export SRC=${repo}
          export BIN=${install}/bin
         
          ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
          ./bin/psql --pset=pager=off \
                      -d "postgres" \
                      -c "select pg_backend_pid(), version();"
        )
        
        cd ${build} && (
          echo "- 2 -"
          make -sj$(nproc) -C src/test/regress check
          # echo "- 3 -" 
          # make -sj$(nproc) -C src/test installcheck
        )
        
        log-token-pg
        
        echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
        sleep 5
    
        since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
        coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1;
      }    
    done
  }



  cd ${home}
}
```


## https://jira.postgrespro.ru/browse/PGPRO-17927


```bash
{
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    branches=(
      # 'origin/ent-master'
      # 'origin/ent-19'
      'origin/ent-18'
      'origin/ent-17'
      'origin/ent-16'
      'origin/ent-15'
      'origin/ent-14'
    );
    for branch in "${branches[@]}"; do 
      {
        echo "Ent / ${branch} ... "
        kill-pg
        env-pg ~/issues/17927/ent
        git-pg ${branch}

        cd ${repo}/contrib && rm -rf pgpro_stats
        mkdir -p ${repo}/contrib/pgpro_stats
        cd ${repo}/contrib/pgpro_stats && (
          echo "repo contrib : $(pwd)"
          hub1='git@git.postgrespro.ru:pgpro-dev/pgpro_stats.git'
          hub2='https://git.postgrespro.ru/pgpro-dev/pgpro_stats.git'
          (ls -A . 1>/dev/null 2>&1) && (
            test -z "$(ls -A . )" && (
              git clone ${hub1} . || git clone ${hub2} .
            )
          )
          git checkout -f 'origin/17927-assert-len_to_wrt'
          # git checkout -f 'origin/master'
          # git checkout -f 'v1.11.1' # installcheck : 8 of 16 tests failed. 
          # git checkout -f 'v1.10.1'  # installcheck : 4 of 10 tests failed. сравнить конфиги чека и инсталлчека
          git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
          # > 0978e083ecd86d5386b4195c1f9bd9b585bed1c2  (HEAD, origin/17927-assert-len_to_wrt)
          # >    --> commit date: 2026-10-15 19:58:02 +0300, author date: 2026-04-22 13:38:41 +0300
          # >    --> Egor Ivanov: [PGPRO-17927] failed Assert("len_to_wrt >= 0")
          # > 
          # > d4d99f4c229dc6878f65bef1647f4495e277020e  (origin/master, origin/HEAD, origin/18098-master, master)
          # >    --> commit date: 2026-09-30 21:20:23 +0300, author date: 2026-09-30 21:20:23 +0300
          # >    --> Mikhail Litsarev: PGPRO-18098 Fix ExplainState deallocation via queryDesc memory context.
        )
        
        # cd ${repo}/contrib && rm -rf pgpro_multiplan
        # mkdir -p ${repo}/contrib/pgpro_multiplan
        # cd ${repo}/contrib/pgpro_multiplan && (
        #   echo "repo contrib : $(pwd)"
        #   hub1='git@git.postgrespro.ru:pgpro-dev/pgpro_multiplan.git'
        #   hub2='https://git.postgrespro.ru/pgpro-dev/pgpro_multiplan.git'
        #   (ls -A . 1>/dev/null 2>&1) && (
        #     test -z "$(ls -A . )" && (
        #       git clone ${hub1} . || git clone ${hub2} .
        #     )
        #   )
        #   git checkout -f 'origin/master'
        #   git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        # )
        
        # install-pg-v2
        install-pg
        
        cd ${repo} && make -sj$(nproc) -C contrib/pgpro_stats USE_PGXS=1 PG_CONFIG=${install}/bin/pg_config install
        ls -l ${install}/lib/postgresql/pgpro_stats.so
        
        # cd ${repo} && make -sj$(nproc) -C contrib/pgpro_multiplan USE_PGXS=1 PG_CONFIG=${install}/bin/pg_config install
        # ls -l ${install}/lib/postgresql/pgpro_multiplan.so
        
        init-pg
        # set-conf-v2 "shared_preload_libraries:'pgpro_stats, pgpro_multiplan'"
        # set-conf-v2 "pgpro_multiplan.mode:'baseline, statistics'"
        # set-conf-v2 "pgpro_stats.track_planning:on"
        
        # Только это для успешного installcheck на contrib/pgpro_stats
        set-conf-v2 "shared_preload_libraries:'pgpro_stats'"
        set-conf-v2 "max_prepared_transactions:5"
        set-conf-v2 "compute_query_id:'regress'"
        start-pg
      }
      {
        begin_time=$(date +'%Y-%m-%d %H:%M:%S')
        token_time=$(date +%s.%6N)
        
        tokens=(
          'VALGRINDERROR'
        );
          
        cd ${build} && (
          echo "- 1.1 -"
          make -sj$(nproc) -C contrib/pgpro_stats check
          # make -sj$(nproc) -C src/test/regress check
          echo "- 1.2 -"
          make -sj$(nproc) -C contrib/pgpro_stats installcheck
          echo "- 1.3 -"
          make -sj$(nproc) -C src/test/regress installcheck
          # make -s -C contrib/pgpro_stats installcheck
        )
        
        log-token-pg
        
        cd ${install} && (
          # Запуск ПГ под Valgrind
          export SRC=${repo}
          export BIN=${install}/bin
         
          ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
          ./bin/psql --pset=pager=off \
                      -d "postgres" \
                      -c "select pg_backend_pid(), version();"
        )
        
        cd ${build} && (
          echo "- 2.1 -" 
          make -sj$(nproc) -C contrib/pgpro_stats installcheck
        
          echo "- 2.2 -"
          make -sj$(nproc) -C src/test/regress check
          # make -sj$(nproc) -C src/test/regress installcheck
          # make -sj$(nproc) -C src/test installcheck
        )
        
        log-token-pg
        
        echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
        sleep 5
    
        since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
        coredumpctl --no-pager --since="${since_time}" --until="now" 1>/dev/null 2>&1;
      }    
    done
  }

  coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}
```



```bash
{
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    branches=(
      # 'origin/ent-master'
      # 'origin/ent-19'
      'origin/ent-18'
      'origin/ent-17'
      'origin/ent-16'
    );
    for branch in "${branches[@]}"; do 
      {
        echo "Ent / ${branch} ... "
        kill-pg
        env-pg ~/issues/17927/ent
        git-pg ${branch}

        cd ${repo}/contrib && rm -rf pgpro_stats
        mkdir -p ${repo}/contrib/pgpro_stats
        cd ${repo}/contrib/pgpro_stats && (
          echo "repo contrib : $(pwd)"
          hub1='git@git.postgrespro.ru:pgpro-dev/pgpro_stats.git'
          hub2='https://git.postgrespro.ru/pgpro-dev/pgpro_stats.git'
          (ls -A . 1>/dev/null 2>&1) && (
            test -z "$(ls -A . )" && (
              git clone ${hub1} . || git clone ${hub2} .
            )
          )
          # Воспроизведение
          # git checkout -f 'origin/master'
          
          # Лечение
          git checkout -f 'origin/17927-assert-len_to_wrt'
          
          git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        )
        
        cd ${repo}/contrib && rm -rf pgpro_multiplan
        mkdir -p ${repo}/contrib/pgpro_multiplan
        cd ${repo}/contrib/pgpro_multiplan && (
          echo "repo contrib : $(pwd)"
          hub1='git@git.postgrespro.ru:pgpro-dev/pgpro_multiplan.git'
          hub2='https://git.postgrespro.ru/pgpro-dev/pgpro_multiplan.git'
          (ls -A . 1>/dev/null 2>&1) && (
            test -z "$(ls -A . )" && (
              git clone ${hub1} . || git clone ${hub2} .
            )
          )
          git checkout -f 'origin/master'
          git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        )
        
        install-pg-v2
        # install-pg
        
        cd ${repo} && make -sj$(nproc) -C contrib/pgpro_stats USE_PGXS=1 PG_CONFIG=${install}/bin/pg_config install
        ls -l ${install}/lib/postgresql/pgpro_stats.so
        
        cd ${repo} && make -sj$(nproc) -C contrib/pgpro_multiplan USE_PGXS=1 PG_CONFIG=${install}/bin/pg_config install
        ls -l ${install}/lib/postgresql/pgpro_multiplan.so
        
        init-pg
        set-conf-v2 "shared_preload_libraries:'pgpro_stats, pgpro_multiplan'"
        set-conf-v2 "pgpro_multiplan.mode:'baseline, statistics'"
        set-conf-v2 "pgpro_stats.track_planning:on"
        start-pg
      }
      {
        begin_time=$(date +'%Y-%m-%d %H:%M:%S')
        token_time=$(date +%s.%6N)
        
        tokens=(
          'Aborted'
          'Segmentation'
          'VALGRINDERROR'
        );
          
        # cd ${build} && (
        #   echo "- 1.1 -"
        #   
        #   psql-c "CREATE EXTENSION pgpro_multiplan;"
        #   psql-c "CREATE EXTENSION pgpro_stats;"
        #   psql-f "${ppg}/task-sql/17927-test-epic-1.sql"
        #   sleep 5
        # )
        # 
        # log-token-pg
        
        cd ${install} && (
          # Запуск ПГ под Valgrind
          export SRC=${repo}
          export BIN=${install}/bin
         
          ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
          ./bin/psql --pset=pager=off \
                      -d "postgres" \
                      -c "select pg_backend_pid(), version();"
        )
        
        cd ${build} && (
          echo "- 2.1 -"
          
          psql-c "CREATE EXTENSION pgpro_multiplan;"
          psql-c "CREATE EXTENSION pgpro_stats;"
          psql-f "${ppg}/sql-by-tasks/17927-test-epic-1.sql"
          
        #  make -sj$(nproc) -C contrib/pgpro_stats installcheck
        #
        #  echo "- 2.2 -"
        #  make -sj$(nproc) -C src/test/regress check
        #  # make -sj$(nproc) -C src/test/regress installcheck
        #  # make -sj$(nproc) -C src/test installcheck
        )
        
        log-token-pg
        
        echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
        sleep 5
    
        since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
        echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
        coredumpctl --no-pager --since="${since_time}" --until="now" #  1>/dev/null 2>&1;
      }    
    done
  }

  # coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}
```

```text
Анна Лихтинфельд (2.11.2026 11:09):
SELECT FROM pgpro_multiplan_register_query('-- this always works
INSERT INTO fk_partitioned_fk (a,b) VALUES (NULL, NULL);');
по-моему сначала взяла все sql файлы из исходников postgrespro и собирала в одну папку. 
потом нейросеть написала скрипт который пройдётся по всем операторам в sql-файле (то есть по всем строкам разделённым; ) 
и обернёт каждую строку в SELECT FROM pgpro_multiplan_register_query(
а под этим напишет оргинальный оператор то есть например в sql-файле такое операторы до
a; b; 
а после
SELECT FROM pgpro_multiplan_register_query(a); a; SELECT FROM pgpro_multiplan_register_query(b);b; 
этот метод называется автоподстановкой, а потом:

Анна Лихтинфельд (2.11.2026 11:11):
потом вытаскиваю несколько случайных sql из этой папки, слепляю их в один 
и скармливаю комбинатору потом эти пройденные через комбинатор sql выполняю в кластере
```


```bash
{
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    branches=(
      # 'origin/ent-master'
      # 'origin/ent-19'
      'origin/ent-18'
      # 'origin/ent-17'
      # 'origin/ent-16'
    );
    for branch in "${branches[@]}"; do 
      {
        echo "Ent / ${branch} ... "
        kill-pg
        env-pg ~/issues/17927/ent
        git-pg ${branch}

        cd ${repo}/contrib && rm -rf pgpro_stats
        mkdir -p ${repo}/contrib/pgpro_stats
        cd ${repo}/contrib/pgpro_stats && (
          echo "repo contrib : $(pwd)"
          hub1='git@git.postgrespro.ru:pgpro-dev/pgpro_stats.git'
          hub2='https://git.postgrespro.ru/pgpro-dev/pgpro_stats.git'
          (ls -A . 1>/dev/null 2>&1) && (
            test -z "$(ls -A . )" && (
              git clone ${hub1} . || git clone ${hub2} .
            )
          )
          # Воспроизведение
          # git checkout -f 'origin/master'
          
          # Лечение
          git checkout -f 'origin/17927-assert-len_to_wrt'
          
          git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        )
        
        cd ${repo}/contrib && rm -rf pgpro_multiplan
        mkdir -p ${repo}/contrib/pgpro_multiplan
        cd ${repo}/contrib/pgpro_multiplan && (
          echo "repo contrib : $(pwd)"
          hub1='git@git.postgrespro.ru:pgpro-dev/pgpro_multiplan.git'
          hub2='https://git.postgrespro.ru/pgpro-dev/pgpro_multiplan.git'
          (ls -A . 1>/dev/null 2>&1) && (
            test -z "$(ls -A . )" && (
              git clone ${hub1} . || git clone ${hub2} .
            )
          )
          git checkout -f 'origin/master'
          git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        )
        
        # install-pg-v2
        install-pg
         
        cd ${repo} && make -sj$(nproc) -C contrib/pgpro_stats USE_PGXS=1 PG_CONFIG=${install}/bin/pg_config install
        ls -l ${install}/lib/postgresql/pgpro_stats.so
        
        cd ${repo} && make -sj$(nproc) -C contrib/pgpro_multiplan USE_PGXS=1 PG_CONFIG=${install}/bin/pg_config install
        ls -l ${install}/lib/postgresql/pgpro_multiplan.so
        
        # Combinator
        export combinator=${repo}/../combinator
        # rm -rf ${combinator}
        # mkdir -p ${combinator}
        # cd ${repo}/../combinator && (
        #   echo "repo qa : $(pwd)"
        #   hub1='git@git.postgrespro.ru:qa/utils.git'
        #   hub2='https://git.postgrespro.ru/qa/utils.git'
        #   (ls -A . 1>/dev/null 2>&1) && (
        #     test -z "$(ls -A . )" && (
        #       git clone ${hub1} . || git clone ${hub2} .
        #     )
        #   )
        #   git checkout -f 'origin/master'
        #   git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        #   chmod a+x combinator.py
        # )
        
        # Пройти рекурсивно по repo, скопировать все sql файлы из исходников ПГ в указанную папку
        # Плоский режим: все файлы в одну папку, при конфликте имён добавляем суффикс
        export sql_=${repo}/../sql
        rm -rf "${sql_}"
        mkdir -p "${sql_}"
        count=0
        while IFS= read -r -d '' f; do
          base="$(basename "$f")"
          target="${sql_}/${base}"
          if [[ -e "$target" ]]; then
            # добавляем хеш от пути, чтобы не перезаписать
            suffix=$(printf '%s' "$f" | md5sum | cut -c1-8)
            target="${sql_}/${base%.sql}__${suffix}.sql"
          fi
          cp -p "$f" "$target"
          # echo "  $f -> $target"
          ((count++))
        done < <(find "${repo}" -type f -name '*.sql' -print0)
        echo "Done. Copied $count file(s) to ${sql_}."
        
        python ${ppg}/task-python/17927-test-prep-1.py "${sql_}"
        
        
        init-pg
        set-conf-v2 "shared_preload_libraries:'pgpro_stats, pgpro_multiplan'"
        set-conf-v2 "pgpro_multiplan.mode:'baseline, statistics'"
        set-conf-v2 "pgpro_stats.track_planning:on"
        cat ${combinator} >> ${conf}
        start-pg
      }
      {
        begin_time=$(date +'%Y-%m-%d %H:%M:%S')
        token_time=$(date +%s.%6N)
        
        tokens=(
          'Aborted'
          'Segmentation'
          'VALGRINDERROR'
        );
          
        # export regress="$($install/bin/pg_config --libdir)/pgxs/src/test/regress"
        # test
        # ├── expected
        # │   └── version.out
        # └── sql
        #     └── version.sql
        # cd ${build}/src/test/regress && (
        #   ./pg_regress  \
        #     --dlpath=${build}/src/test/regress \
        #     --bindir=${install}/bin \
        #     --inputdir=${repo}/../test \
        #     --outputdir=${repo}/../test \
        #     --max-concurrent-tests=20 \
        #     version
        # )
        
        cd ${combinator} && (
          for item in $(seq 10); do
            echo -e "Item : ${item}";
            export COMBINATOR_HISTORY_DIR=${combinator}/${branch}/comb_${item}
            mkdir -p ${COMBINATOR_HISTORY_DIR}
            for f in ${repo}/../sql/*.sql; do
              cat "${f}" | python ./combinator.py ${install}/bin/psql --pset=pager=off -d postgres -q
            done
            sleep 3;
          done;
        )
        #cd ${build}/src/test/regress && (
        #  ./pg_regress \
        #    --inputdir=${repo}/src/test/regress \
        #    --dlpath=${build}/src/test/regress \
        #    --bindir=${install}/bin \
        #    --max-concurrent-tests=20 \
        #    test_setup create_view atx0 atx1 atx2 atx3 atx4 atx_pt json vacuum_parallel subscription sysviews  select_views foreign_key
        #    # append_optimized
        ##  ./pg_regress \
        #    --inputdir=${repo}/src/test/regress \
        #    --dlpath=${build}/src/test/regress \
        #    --bindir=${install}/bin \
        #    --max-concurrent-tests=100 atx0 atx1 atx2 atx3 atx4 atx_pt atx0 atx1 atx2 atx3 atx4 atx_pt atx0 atx1 atx2 atx3 atx4 atx_pt atx0 atx1 atx2 atx3 atx4 atx_pt atx0 atx1 atx2 atx3 atx4 atx_pt atx0 atx1 atx2 atx3 atx4 atx_pt
        # )
          
        # cd ${build} && (
        #   echo "- 1.1 -"
        # 
        #   export utils=~/repo/git.postgrespro.ru/qa/utils/
        #   chmod a+x ${utils}/combinator.py
        #   
        #   for item in $(seq 10); do
        #     echo -e "Item : ${item}";
        #  
        #     combinator=${repo}/../combinator/${branch}/comb_${item}
        #     mkdir -p ${combinator}
        #     mkdir -p ${combinator}/log
        # 
        #     NO_TEMP_INSTALL=1 \
        #     TEMP_CONFIG=${utils}/extra.conf \
        #     EXTRA_REGRESS_OPTS="--launcher=${utils}/combinator.py" \
        #     COMBINATOR_HISTORY_DIR=${combinator} \
        #     make check > ${UTILS}/check_${IDATE}.log 2>&1;
        # 
        #      cp -f src/test/regress/log/* ${COMBINATOR}/log/
        # 
        #     sleep 3;
        # done;
   
        #   psql-c "CREATE EXTENSION pgpro_multiplan;"
        #   psql-c "CREATE EXTENSION pgpro_stats;"
        #   psql-f "${ppg}/sql-by-tasks/17927-test-epic-1.sql"
        #   sleep 5
        # )
        
        log-token-pg
        # 
        # cd ${install} && (
        #   # Запуск ПГ под Valgrind
        #   export SRC=${repo}
        #   export BIN=${install}/bin
        #  
        #   ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
        #   ./bin/psql --pset=pager=off \
        #               -d "postgres" \
        #               -c "select pg_backend_pid(), version();"
        # )
        # 
        # cd ${build} && (
        #   echo "- 2.1 -"
        #   
        #   psql-c "CREATE EXTENSION pgpro_multiplan;"
        #   psql-c "CREATE EXTENSION pgpro_stats;"
        #   psql-f "${ppg}/sql-by-tasks/17927-test-epic-1.sql"
        #   
        # #  make -sj$(nproc) -C contrib/pgpro_stats installcheck
        # #
        # #  echo "- 2.2 -"
        # #  make -sj$(nproc) -C src/test/regress check
        # #  # make -sj$(nproc) -C src/test/regress installcheck
        # #  # make -sj$(nproc) -C src/test installcheck
        # )
        #
        # log-token-pg
        
        echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
        sleep 5
    
        since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
        echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
        coredumpctl --no-pager --since="${since_time}" --until="now" #  1>/dev/null 2>&1;
      }    
    done
  }

  # coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}
```


## https://jira.postgrespro.ru/browse/PGPRO-21574

```bash
# Потребление памяти процессом ПГ и всеми потомками от него
PID=$(pgrep -f '/bin/[p]ostgres -D' | head -n1)
[ -z "$PID" ] && { echo "postgres не найден"; exit 1; }
echo "root PID: $PID"
while :; do
    PIDS=$PID
    for p in $PIDS; do
        PIDS="$PIDS $(cat /proc/$p/task/*/children 2>/dev/null)"
    done
    # разворачиваем дерево в один проход (BFS)
    ALL=$PID; Q=$PID
    while [ -n "$Q" ]; do
        N=""
        for p in $Q; do
            c=$(cat /proc/$p/task/*/children 2>/dev/null)
            N="$N $c"
        done
        ALL="$ALL $N"
        Q=$N
    done
    total=0
    echo "=== $(date '+%T') ==="
    for p in $ALL; do
        [ -d /proc/$p ] || continue
        rss=$(awk '{print $2}' /proc/$p/statm 2>/dev/null)
        [ -z "$rss" ] && continue
        kb=$(( rss * $(getconf PAGESIZE) / 1024 ))
        printf "%-8s %10s KB\n" "$p" "$kb"
        total=$(( total + kb ))
    done
    echo "TOTAL: $total KB"
    sleep 1
done
```

```bash
{
  # ps aux | grep -E '[p]ostgres([[:space:]]|:)' 
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    branches=(
      'origin/21574-ent-master'
      'origin/21574-ent-19.1'
      'origin/21574-ent-18.7'
    );
    for branch in "${branches[@]}"; do 
      {
        echo "Ent / branch : ${branch} ... "
        kill-pg
        env-pg ~/issues/21574/ent
        git-pg ${branch}
        install-pg
        init-pg
        start-pg
      }    
      {
        begin_time=$(date +'%Y-%m-%d %H:%M:%S')
        token_time=$(date +%s.%6N)
        
        tokens=(
          'Aborted'
          'Segmentation'
          'VALGRINDERROR'
        );
          
        cd ${build} && (
          echo "- 1.1 -"
          make -sj$(nproc) -C src/test/atx installcheck        
          # echo "- 1.2 -"
          # make -sj$(nproc) -C src/test/regress installcheck
          # echo "- 1.3 -"
          # psql-f "${ppg}/task-sql/21574-test-epic-1.sql"
          # psql-f "${ppg}/task-sql/21574-test-bug-1.sql"
          
          echo "- 2.1 -"
          make -s -C src/test/atx installcheck
          echo "- 2.2 -"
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
          echo "- 2.3 -"
          make -sj$(nproc) -C src/test/regress installcheck
          # echo "- 1.4 -"
          # psql-c "select  sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';"
          # echo "- 1.5 -"
          # psql-f "${ppg}/task-sql/21574-test-epic-1.sql"
        )
        
        log-token-pg
        
        cd ${install} && (
          # Запуск ПГ под Valgrind
          export SRC=${repo}
          export BIN=${install}/bin
         
          ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
          ./bin/psql --pset=pager=off \
                      -d "postgres" \
                      -c "select pg_backend_pid(), version();"
        )
        
        cd ${build} && (
          echo "- 3.1 -"
          make -sj$(nproc) -C src/test/atx installcheck
          # echo "- 3.2 -"
          # make -sj$(nproc) -C src/test/regress installcheck
          # echo "- 3 -" 
          # make -sj$(nproc) -C src/test installcheck
        )
        
        log-token-pg
        
        echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
        sleep 5
        
        since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
        echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
        coredumpctl --no-pager --since="${since_time}" --until="now" # 1>/dev/null 2>&1;
      }
    done
  }

  # coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}
```


```sql
-- Выполняем
drop table if exists t1;
create table if not exists t1 ( tm timestamp );

do $$
    declare
        p_total_bytes bigint;
        arr int[];
        ctx_rec RECORD;
    begin
        for ctx_rec in
            select name, sum(total_bytes) as total
            from pg_backend_memory_contexts
            group by name
            order by name
            loop
                raise notice '% : %', ctx_rec.name, ctx_rec.total;
            end loop;
        raise notice '--- 1 ---------------------------------';
        for i in 1 .. 1500000
            loop
                arr := array_append(arr, i);
                begin
                    perform array_length(arr, 1);
                    begin autonomous
                    insert into t1 values (clock_timestamp ());
                    end;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
        raise notice '--- 2 ---------------------------------';
        for ctx_rec in
            select name, sum(total_bytes) as total
            from pg_backend_memory_contexts
            group by name
            order by name
            loop
                raise notice '% : %', ctx_rec.name, ctx_rec.total;
            end loop;
        raise notice '--- 3 ---------------------------------';
    end $$;
-- log
-- NOTICE:  table "t1" does not exist, skipping
-- NOTICE:  CachedPlan : 8192
-- NOTICE:  CachedPlanQuery : 16384
-- NOTICE:  CachedPlanSource : 4096
-- NOTICE:  CacheMemoryContext : 1048576
-- NOTICE:  Caller tuples : 8080
-- NOTICE:  CFuncHash : 8192
-- NOTICE:  ErrorContext : 8192
-- NOTICE:  EventTriggerCache : 8192
-- NOTICE:  EventTriggerCacheHash : 8192
-- NOTICE:  ExecutorState : 57408
-- NOTICE:  ExprContext : 98304
-- NOTICE:  GUC hash table : 32768
-- NOTICE:  GUCMemoryContext : 32768
-- NOTICE:  index info : 191232
-- NOTICE:  LOCALLOCK hash : 8192
-- NOTICE:  Map from relid to OID of cached composite type : 8192
-- NOTICE:  MdSmgr : 8192
-- NOTICE:  MessageContext : 16384
-- NOTICE:  Operator class cache : 8192
-- NOTICE:  pg_get_backend_memory_contexts : 16384
-- NOTICE:  PgStat Pending : 32768
-- NOTICE:  PgStat Shared Ref : 8192
-- NOTICE:  PgStat Shared Ref Hash : 9280
-- NOTICE:  PL/pgSQL inline code context : 16384
-- NOTICE:  PLpgSQL cast expressions : 8192
-- NOTICE:  PLpgSQL private cast cache : 8192
-- NOTICE:  Portal hash : 8192
-- NOTICE:  PortalContext : 5120
-- NOTICE:  Record information cache : 8192
-- NOTICE:  relation rules : 8192
-- NOTICE:  Relcache by OID : 16384
-- NOTICE:  Rendezvous variable hash : 8192
-- NOTICE:  RowDescriptionContext : 8192
-- NOTICE:  search_path processing cache : 8192
-- NOTICE:  smgr relation table : 24576
-- NOTICE:  SPI Exec : 8192
-- NOTICE:  SPI Plan : 1024
-- NOTICE:  SPI Proc : 65536
-- NOTICE:  SPI TupTable : 8192
-- NOTICE:  Table function arguments : 8192
-- NOTICE:  Timezones : 95904
-- NOTICE:  TopMemoryContext : 222504
-- NOTICE:  TopPortalContext : 8192
-- NOTICE:  TopTransactionContext : 8192
-- NOTICE:  TransactionAbortContext : 32768
-- NOTICE:  TupleSort main : 41024
-- NOTICE:  TupleSort sort : 8192
-- NOTICE:  tuplestore tuples : 32768
-- NOTICE:  Type information cache : 24640
-- NOTICE:  WAL record construction : 49776
-- NOTICE:  --- 1 ---------------------------------
-- NOTICE:  total_bytes = 12 GB
-- NOTICE:  --- 2 ---------------------------------
-- NOTICE:  CachedExpression : 1024
-- NOTICE:  CachedPlan : 43008
-- NOTICE:  CachedPlanQuery : 59392
-- NOTICE:  CachedPlanSource : 34816
-- NOTICE:  CacheMemoryContext : 2097152
-- NOTICE:  Caller tuples : 8080
-- NOTICE:  CFuncHash : 8192
-- NOTICE:  CurTransactionContext : 12288000000
-- NOTICE:  ErrorContext : 8192
-- NOTICE:  EventTriggerCache : 8192
-- NOTICE:  EventTriggerCacheHash : 8192
-- NOTICE:  ExecutorState : 1655384
-- NOTICE:  expanded array : 12393200
-- NOTICE:  expanded record : 8192
-- NOTICE:  ExprContext : 335577152
-- NOTICE:  GUC hash table : 32768
-- NOTICE:  GUCMemoryContext : 32768
-- NOTICE:  index info : 191232
-- NOTICE:  LOCALLOCK hash : 8192
-- NOTICE:  Map from relid to OID of cached composite type : 8192
-- NOTICE:  MdSmgr : 8192
-- NOTICE:  MessageContext : 16384
-- NOTICE:  Operator class cache : 8192
-- NOTICE:  pg_get_backend_memory_contexts : 67174464
-- NOTICE:  PgStat Pending : 32768
-- NOTICE:  PgStat Shared Ref : 8192
-- NOTICE:  PgStat Shared Ref Hash : 9280
-- NOTICE:  PL/pgSQL inline code context : 16384
-- NOTICE:  PLpgSQL cast expressions : 8192
-- NOTICE:  PLpgSQL per-statement data : 8192
-- NOTICE:  PLpgSQL private cast cache : 8192
-- NOTICE:  Portal hash : 8192
-- NOTICE:  PortalContext : 5120
-- NOTICE:  Record information cache : 8192
-- NOTICE:  relation rules : 8192
-- NOTICE:  Relcache by OID : 16384
-- NOTICE:  Rendezvous variable hash : 8192
-- NOTICE:  RowDescriptionContext : 8192
-- NOTICE:  search_path processing cache : 8192
-- NOTICE:  smgr relation table : 24576
-- NOTICE:  SPI Exec : 8192
-- NOTICE:  SPI Plan : 11264
-- NOTICE:  SPI Proc : 65536
-- NOTICE:  SPI TupTable : 8192
-- NOTICE:  Table function arguments : 8192
-- NOTICE:  Timezones : 95904
-- NOTICE:  TopMemoryContext : 222504
-- NOTICE:  TopPortalContext : 8192
-- NOTICE:  TopTransactionContext : 8192
-- NOTICE:  TransactionAbortContext : 32768
-- NOTICE:  TupleSort main : 32832
-- NOTICE:  TupleSort sort : 8192
-- NOTICE:  tuplestore tuples : 8404992
-- NOTICE:  Type information cache : 24640
-- NOTICE:  WAL record construction : 49776
-- NOTICE:  --- 3 ---------------------------------

--
drop table if exists t1;
create table if not exists t1 ( tm timestamp );

do $$
    declare
        p_total_bytes bigint;
        arr int[];
        ctx_rec RECORD;
    begin
        for ctx_rec in
            select name, sum(total_bytes) as total
            from pg_backend_memory_contexts
            group by name
            order by name
            loop
                raise notice '% : %', ctx_rec.name, ctx_rec.total;
            end loop;
        raise notice '--- 1 ---------------------------------';
        for i in 1 .. 1500000
            loop
                arr := array_append(arr, i);
                begin
                    perform array_length(arr, 1);
                    -- begin autonomous
                    -- insert into t1 values (clock_timestamp ());
                    -- end;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
        raise notice '--- 2 ---------------------------------';
        for ctx_rec in
            select name, sum(total_bytes) as total
            from pg_backend_memory_contexts
            group by name
            order by name
            loop
                raise notice '% : %', ctx_rec.name, ctx_rec.total;
            end loop;
        raise notice '--- 3 ---------------------------------';
    end $$;

-- NOTICE:  total_bytes = 14 MB

--
drop table if exists t1;
create table if not exists t1 ( tm timestamp );

do $$
    declare
        p_total_bytes bigint;
        -- arr int[];
        ctx_rec RECORD;
    begin
        for ctx_rec in
            select name, sum(total_bytes) as total
            from pg_backend_memory_contexts
            group by name
            order by name
            loop
                raise notice '% : %', ctx_rec.name, ctx_rec.total;
            end loop;
        raise notice '--- 1 ---------------------------------';
        for i in 1 .. 1500000
            loop
                -- arr := array_append(arr, i);
                begin
                    -- perform array_length(arr, 1);
                    begin autonomous
                    insert into t1 values (clock_timestamp ());
                    end;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
        raise notice '--- 2 ---------------------------------';
        for ctx_rec in
            select name, sum(total_bytes) as total
            from pg_backend_memory_contexts
            group by name
            order by name
            loop
                raise notice '% : %', ctx_rec.name, ctx_rec.total;
            end loop;
        raise notice '--- 3 ---------------------------------';
    end $$;


-- =====================================================================================================================
-- для коммента под задачу
-- =====================================================================================================================

-- Скрипт SQL #1
drop table if exists t1;
create table if not exists t1 ( tm timestamp );

do $$
    declare
        p_total_bytes bigint;
        ctx_rec RECORD;
    begin
        for ctx_rec in
            select name, sum(total_bytes) as total
            from pg_backend_memory_contexts
            group by name
            order by name
            loop
                raise notice '% : %', ctx_rec.name, ctx_rec.total;
            end loop;
        raise notice '--- 1 ---------------------------------';
        for i in 1 .. 1500000
            loop
                begin
                    begin autonomous
                      insert into t1 values (clock_timestamp ());
                    end;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
        raise notice '--- 2 ---------------------------------';
        for ctx_rec in
            select name, sum(total_bytes) as total
            from pg_backend_memory_contexts
            group by name
            order by name
            loop
                raise notice '% : %', ctx_rec.name, ctx_rec.total;
            end loop;
        raise notice '--- 3 ---------------------------------';
    end $$;
-- [output] --
-- NOTICE:  table "t1" does not exist, skipping
-- NOTICE:  CachedPlan : 8192
-- NOTICE:  CachedPlanQuery : 16384
-- NOTICE:  CachedPlanSource : 4096
-- NOTICE:  CacheMemoryContext : 1048576
-- NOTICE:  Caller tuples : 8080
-- NOTICE:  CFuncHash : 8192
-- NOTICE:  ErrorContext : 8192
-- NOTICE:  EventTriggerCache : 8192
-- NOTICE:  EventTriggerCacheHash : 8192
-- NOTICE:  ExecutorState : 57408
-- NOTICE:  ExprContext : 98304
-- NOTICE:  GUC hash table : 32768
-- NOTICE:  GUCMemoryContext : 32768
-- NOTICE:  index info : 191232
-- NOTICE:  LOCALLOCK hash : 8192
-- NOTICE:  Map from relid to OID of cached composite type : 8192
-- NOTICE:  MdSmgr : 8192
-- NOTICE:  MessageContext : 16384
-- NOTICE:  Operator class cache : 8192
-- NOTICE:  pg_get_backend_memory_contexts : 16384
-- NOTICE:  PgStat Pending : 32768
-- NOTICE:  PgStat Shared Ref : 8192
-- NOTICE:  PgStat Shared Ref Hash : 9280
-- NOTICE:  PL/pgSQL inline code context : 16384
-- NOTICE:  PLpgSQL cast expressions : 8192
-- NOTICE:  PLpgSQL private cast cache : 8192
-- NOTICE:  Portal hash : 8192
-- NOTICE:  PortalContext : 5120
-- NOTICE:  Record information cache : 8192
-- NOTICE:  relation rules : 8192
-- NOTICE:  Relcache by OID : 16384
-- NOTICE:  Rendezvous variable hash : 8192
-- NOTICE:  RowDescriptionContext : 8192
-- NOTICE:  search_path processing cache : 8192
-- NOTICE:  smgr relation table : 24576
-- NOTICE:  SPI Exec : 8192
-- NOTICE:  SPI Plan : 1024
-- NOTICE:  SPI Proc : 65536
-- NOTICE:  SPI TupTable : 8192
-- NOTICE:  Table function arguments : 8192
-- NOTICE:  Timezones : 95904
-- NOTICE:  TopMemoryContext : 222504
-- NOTICE:  TopPortalContext : 8192
-- NOTICE:  TopTransactionContext : 8192
-- NOTICE:  TransactionAbortContext : 32768
-- NOTICE:  TupleSort main : 41024
-- NOTICE:  TupleSort sort : 8192
-- NOTICE:  tuplestore tuples : 32768
-- NOTICE:  Type information cache : 24640
-- NOTICE:  WAL record construction : 49776
-- NOTICE:  --- 1 ---------------------------------
-- NOTICE:  total_bytes = 12 GB
-- NOTICE:  --- 2 ---------------------------------
-- NOTICE:  CachedExpression : 1024
-- NOTICE:  CachedPlan : 38912
-- NOTICE:  CachedPlanQuery : 55296
-- NOTICE:  CachedPlanSource : 26624
-- NOTICE:  CacheMemoryContext : 2097152
-- NOTICE:  Caller tuples : 8080
-- NOTICE:  CFuncHash : 8192
-- NOTICE:  CurTransactionContext : 12288000000
-- NOTICE:  ErrorContext : 8192
-- NOTICE:  EventTriggerCache : 8192
-- NOTICE:  EventTriggerCacheHash : 8192
-- NOTICE:  ExecutorState : 1655384
-- NOTICE:  expanded record : 8192
-- NOTICE:  ExprContext : 335577152
-- NOTICE:  GUC hash table : 32768
-- NOTICE:  GUCMemoryContext : 32768
-- NOTICE:  index info : 191232
-- NOTICE:  LOCALLOCK hash : 8192
-- NOTICE:  Map from relid to OID of cached composite type : 8192
-- NOTICE:  MdSmgr : 8192
-- NOTICE:  MessageContext : 16384
-- NOTICE:  Operator class cache : 8192
-- NOTICE:  pg_get_backend_memory_contexts : 67174464
-- NOTICE:  PgStat Pending : 32768
-- NOTICE:  PgStat Shared Ref : 8192
-- NOTICE:  PgStat Shared Ref Hash : 9280
-- NOTICE:  PL/pgSQL inline code context : 16384
-- NOTICE:  PLpgSQL cast expressions : 8192
-- NOTICE:  PLpgSQL per-statement data : 8192
-- NOTICE:  PLpgSQL private cast cache : 8192
-- NOTICE:  Portal hash : 8192
-- NOTICE:  PortalContext : 5120
-- NOTICE:  Record information cache : 8192
-- NOTICE:  relation rules : 8192
-- NOTICE:  Relcache by OID : 16384
-- NOTICE:  Rendezvous variable hash : 8192
-- NOTICE:  RowDescriptionContext : 8192
-- NOTICE:  search_path processing cache : 8192
-- NOTICE:  smgr relation table : 24576
-- NOTICE:  SPI Exec : 8192
-- NOTICE:  SPI Plan : 9216
-- NOTICE:  SPI Proc : 65536
-- NOTICE:  SPI TupTable : 8192
-- NOTICE:  Table function arguments : 8192
-- NOTICE:  Timezones : 95904
-- NOTICE:  TopMemoryContext : 222504
-- NOTICE:  TopPortalContext : 8192
-- NOTICE:  TopTransactionContext : 8192
-- NOTICE:  TransactionAbortContext : 32768
-- NOTICE:  TupleSort main : 32832
-- NOTICE:  TupleSort sort : 8192
-- NOTICE:  tuplestore tuples : 8404992
-- NOTICE:  Type information cache : 24640
-- NOTICE:  WAL record construction : 49776
-- NOTICE:  --- 3 ---------------------------------

-- Скрипт SQL #2
drop table if exists t1;
create table if not exists t1 ( tm timestamp );

do $$
    declare
        p_total_bytes bigint;
        ctx_rec RECORD;
    begin
        for ctx_rec in
            select name, sum(total_bytes) as total
            from pg_backend_memory_contexts
            group by name
            order by name
            loop
                raise notice '% : %', ctx_rec.name, ctx_rec.total;
            end loop;
        raise notice '--- 1 ---------------------------------';
        for i in 1..1500000 loop
                begin autonomous
                insert into t1 values (clock_timestamp ());
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
        raise notice '--- 2 ---------------------------------';
        for ctx_rec in
            select name, sum(total_bytes) as total
            from pg_backend_memory_contexts
            group by name
            order by name
            loop
                raise notice '% : %', ctx_rec.name, ctx_rec.total;
            end loop;
        raise notice '--- 3 ---------------------------------';
    end $$;
-- [output] --
-- NOTICE:  table "t1" does not exist, skipping
-- NOTICE:  CachedPlan : 8192
-- NOTICE:  CachedPlanQuery : 16384
-- NOTICE:  CachedPlanSource : 4096
-- NOTICE:  CacheMemoryContext : 1048576
-- NOTICE:  Caller tuples : 8080
-- NOTICE:  CFuncHash : 8192
-- NOTICE:  ErrorContext : 8192
-- NOTICE:  EventTriggerCache : 8192
-- NOTICE:  EventTriggerCacheHash : 8192
-- NOTICE:  ExecutorState : 57408
-- NOTICE:  ExprContext : 98304
-- NOTICE:  GUC hash table : 32768
-- NOTICE:  GUCMemoryContext : 32768
-- NOTICE:  index info : 191232
-- NOTICE:  LOCALLOCK hash : 8192
-- NOTICE:  Map from relid to OID of cached composite type : 8192
-- NOTICE:  MdSmgr : 8192
-- NOTICE:  MessageContext : 16384
-- NOTICE:  Operator class cache : 8192
-- NOTICE:  pg_get_backend_memory_contexts : 16384
-- NOTICE:  PgStat Pending : 32768
-- NOTICE:  PgStat Shared Ref : 8192
-- NOTICE:  PgStat Shared Ref Hash : 9280
-- NOTICE:  PL/pgSQL inline code context : 16384
-- NOTICE:  PLpgSQL cast expressions : 8192
-- NOTICE:  PLpgSQL private cast cache : 8192
-- NOTICE:  Portal hash : 8192
-- NOTICE:  PortalContext : 5120
-- NOTICE:  Record information cache : 8192
-- NOTICE:  relation rules : 8192
-- NOTICE:  Relcache by OID : 16384
-- NOTICE:  Rendezvous variable hash : 8192
-- NOTICE:  RowDescriptionContext : 8192
-- NOTICE:  search_path processing cache : 8192
-- NOTICE:  smgr relation table : 24576
-- NOTICE:  SPI Exec : 8192
-- NOTICE:  SPI Plan : 1024
-- NOTICE:  SPI Proc : 65536
-- NOTICE:  SPI TupTable : 8192
-- NOTICE:  Table function arguments : 8192
-- NOTICE:  Timezones : 95904
-- NOTICE:  TopMemoryContext : 222504
-- NOTICE:  TopPortalContext : 8192
-- NOTICE:  TopTransactionContext : 8192
-- NOTICE:  TransactionAbortContext : 32768
-- NOTICE:  TupleSort main : 41024
-- NOTICE:  TupleSort sort : 8192
-- NOTICE:  tuplestore tuples : 32768
-- NOTICE:  Type information cache : 24640
-- NOTICE:  WAL record construction : 49776
-- NOTICE:  --- 1 ---------------------------------
-- NOTICE:  total_bytes = 3400 kB
-- NOTICE:  --- 2 ---------------------------------
-- NOTICE:  CachedExpression : 1024
-- NOTICE:  CachedPlan : 38912
-- NOTICE:  CachedPlanQuery : 55296
-- NOTICE:  CachedPlanSource : 26624
-- NOTICE:  CacheMemoryContext : 2097152
-- NOTICE:  Caller tuples : 8080
-- NOTICE:  CFuncHash : 8192
-- NOTICE:  ErrorContext : 8192
-- NOTICE:  EventTriggerCache : 8192
-- NOTICE:  EventTriggerCacheHash : 8192
-- NOTICE:  ExecutorState : 65600
-- NOTICE:  expanded record : 8192
-- NOTICE:  ExprContext : 98304
-- NOTICE:  GUC hash table : 32768
-- NOTICE:  GUCMemoryContext : 32768
-- NOTICE:  index info : 191232
-- NOTICE:  LOCALLOCK hash : 8192
-- NOTICE:  Map from relid to OID of cached composite type : 8192
-- NOTICE:  MdSmgr : 8192
-- NOTICE:  MessageContext : 16384
-- NOTICE:  Operator class cache : 8192
-- NOTICE:  pg_get_backend_memory_contexts : 16384
-- NOTICE:  PgStat Pending : 32768
-- NOTICE:  PgStat Shared Ref : 8192
-- NOTICE:  PgStat Shared Ref Hash : 9280
-- NOTICE:  PL/pgSQL inline code context : 16384
-- NOTICE:  PLpgSQL cast expressions : 8192
-- NOTICE:  PLpgSQL per-statement data : 8192
-- NOTICE:  PLpgSQL private cast cache : 8192
-- NOTICE:  Portal hash : 8192
-- NOTICE:  PortalContext : 5120
-- NOTICE:  Record information cache : 8192
-- NOTICE:  relation rules : 8192
-- NOTICE:  Relcache by OID : 16384
-- NOTICE:  Rendezvous variable hash : 8192
-- NOTICE:  RowDescriptionContext : 8192
-- NOTICE:  search_path processing cache : 8192
-- NOTICE:  smgr relation table : 24576
-- NOTICE:  SPI Exec : 8192
-- NOTICE:  SPI Plan : 9216
-- NOTICE:  SPI Proc : 65536
-- NOTICE:  SPI TupTable : 8192
-- NOTICE:  Table function arguments : 8192
-- NOTICE:  Timezones : 95904
-- NOTICE:  TopMemoryContext : 222504
-- NOTICE:  TopPortalContext : 8192
-- NOTICE:  TopTransactionContext : 8192
-- NOTICE:  TransactionAbortContext : 32768
-- NOTICE:  TupleSort main : 32832
-- NOTICE:  TupleSort sort : 8192
-- NOTICE:  tuplestore tuples : 32768
-- NOTICE:  Type information cache : 24640
-- NOTICE:  WAL record construction : 49776
-- NOTICE:  --- 3 ---------------------------------

```


```bash
coredumpctl --no-pager --since="25 minutes ago"
```

```text
Запускаю вот так

cd ~/20933-assert-test
rm -rf ~/20933-assert-test/ent
./20933-assert-test.sh 

 виртуалка вот эта
ssh -p 22070 test@tstfrm4.l.postgrespro.ru
пароль TestPass1

```


## https://jira.postgrespro.ru/browse/PGPRO-21800

```bash
{
  {
    files=(
      "${ppg}/bash/func-pg.sh"
      "${ppg}/issue/bash/21800-main-test-v1.sh"
      "${ppg}/issue/bash/21800-main-test-v2.sh"
    ); 
  }
  
  # ... 
}
```

Ваш тест отработал **полностью успешно** на исправлении и упал на коммитах до исправления на первой же итерации 
проверил корректность фикса «Avoid torn copy of the control file in base backups».

Избегайте появления поврежденных копий управляющего файла (control file) в базовых резервных копиях

Что сделал тест (по вашему выводу)

| Шаг | Что произошло | Что проверено |
|---|---|---|
| `server started` | Поднят primary-кластер (`start-pg`) | Базовая инфраструктура работает |
| `load + checkpoint done` | Создана таблица `t` на 100000 строк + `CHECKPOINT` | Сервер гарантированно пишет `pg_control` |
| `source pg_control : 16384` | Зафиксирован размер `pg_control` в primary — **16 КБ** | Это ваш форк (Postgres Pro/Cast) с Operation Log внутри `pg_control` |
| `starting background CHECKPOINT loop` | Запущен фоновый цикл `CHECKPOINT` (pid=2027580) | Создана постоянная нагрузка на запись `pg_control` — условие для гонки |
| `pg_basebackup -> …/backup` | Сделан базовый бэкап под этой нагрузкой | Бэкап выполнялся в «живом» состоянии, когда `pg_control` перезаписывается |
| `pg_basebackup completed` | Бэкап успешно завершён | — |
| `background CHECKPOINT loop stopped` | Цикл остановлен (pid=2027580) | Фоновая нагрузка снята |
| `backup pg_control : 16384` | Размер `pg_control` в бэкапе — **тоже 16 КБ** | **Ключевая проверка**: скопирован весь файл целиком, включая Operation Log, а не только 8 КБ |
| `pg_control size matches source` | Размеры совпали | **Нет обрезанной (torn) копии** |
| `pg_controldata on backup : CRC OK` | `pg_controldata` по бэкапу отработал без ошибок | **CRC сходится** → файл консистентен |
| `restored -> …/restored/data` | Бэкап восстановлен как standalone-кластер на порту 55433 | — |
| `restored cluster started` | Восстановленный кластер **запустился** | Самая сильная проверка: если бы `pg_control` был «torn», старт упал бы с `calculated CRC checksum does not match value stored in file` |
| `restored data readable (count(t)=100000)` | `SELECT count(*)` вернул 100000 | Данные восстановились корректно |
| `server stopped` ×2 | Оба кластера штатно остановлены | Cleanup сработал |
| `ALL TESTS PASSED` | — | Все проверки пройдены |

Что именно доказывает этот результат

1. **Размер совпал (16384 = 16384)** — сервер отдал в бэкап **весь** `pg_control`, включая Operation Log. Если бы был баг «torn copy» или обрезка до 8 КБ, размеры не совпали бы. Это особенно важно для вашего форка, где `pg_control` = 16 КБ, а не стандартные 8 КБ.

2. **`pg_controldata` на бэкапе отработал без ошибок CRC** — это прямой детектор «torn» состояния. Если бы файл был частично записан, CRC не сошёлся бы, и команда упала бы с `calculated CRC checksum does not match value stored in file`.

3. **Восстановленный кластер стартовал** — самая сильная, интегральная проверка. PostgreSQL при старте читает `pg_control` и проверяет CRC. Успешный старт = файл консистентен на 100%.

4. **Данные читаются (`count(t)=100000`)** — бэкап не только «валиден по control-файлу», но и содержит корректные данные.

Чего тест **не** доказывает (важно понимать)

Тест **не воспроизводит саму гонку** — он не «поймал» torn read, а **проверил отсутствие регрессии**: 
под нагрузкой `CHECKPOINT` бэкап всё равно консистентен. Это ожидаемо:

- Окно гонки — микросекунды, а `pg_basebackup` + `CHECKPOINT` не синхронизированы так, чтобы гарантированно попасть в него.
- Фикс как раз в том, что сервер **больше не читает `pg_control` с диска**, а копирует его из **shared memory под `ControlFileLock`**. Поэтому гонка в принципе невозможна — и тест это косвенно подтверждает: даже под агрессивным `CHECKPOINT` бэкап всегда консистентен.

Если бы фикса не было, тест **мог бы** (но не обязан) упасть на шаге `pg_controldata` или `restored cluster started` — в зависимости от того, попал бы `CHECKPOINT` ровно в момент чтения. То есть тест — **регрессионный**, а не «ловящий баг».

Что можно улучшить (опционально)

1. **Прогнать N итераций** (`for i in {1..10}`), каждый раз с новым `chk-loop-pg`/`basebackup-pg`/`restore-pg` — повышает шанс поймать нестабильность на CI.
2. **Добавить `sleep 0.01` в цикл `CHECKPOINT`** — если на CI цикл слишком грузит систему (у вас он крутился без паузы, что видно по быстрому завершению).
3. **Проверить, что в `pg_control` бэкапа есть Operation Log** — например, сравнить не только размер, но и `pg_controldata` вывод (поле `Mock authentication nonce` или наличие специфичных для форка полей). Но это уже форк-специфично.

Итог

Тест **прошёл все проверки** и подтвердил, что:
- `pg_basebackup` копирует `pg_control` целиком (16 КБ, включая Operation Log),
- CRC сходится,
- восстановленный кластер стартует,
- данные читаются.

Это ровно то, что должен проверять регрессионный тест на фикс «Avoid torn copy of the control file in base backups» — в вашем стиле, на ваших функциях, с фоновой нагрузкой `CHECKPOINT`. Отлично.


- Поднят primary-кластер
- Создана таблица `t` на 100000 строк + `CHECKPOINT`, гарантированно изменяется `pg_control`
- Зафиксирован размер `pg_control` в primary — **16 КБ**, с Operation Log внутри `pg_control`
- Запущен фоновый цикл `CHECKPOINT`, создана постоянная нагрузка на запись `pg_control`
- Сделан базовый бэкап под этой нагрузкой, бэкап выполняется на работающем кластере, когда `pg_control` перезаписывается
- Бэкап успешно завершён
- Цикл остановлен `CHECKPOINT`, фоновая нагрузка снята
- Проверяем размер `pg_control` в бэкапе - так же 16 КБ, т.е. нет обрезанной (torn) копии
- `pg_controldata` по бэкапу отработал без ошибок - CRC сходится, файл консистентен
- Бэкап восстановлен как standalone-кластер на порту 55433
- Восстановленный кластер запустился
- Данные восстановились корректно


## https://jira.postgrespro.ru/browse/PGPRO-21871

```bash
{
  # ps aux | grep -E '[p]ostgres([[:space:]]|:)'
  {
    source "${ppg}/bash/func-pg.sh"
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    branches=(
      # 'origin/21871-std-18.7-10.11.2026'
      'origin/ent-master'
    );
    for branch in "${branches[@]}"; do
      {
        echo "Ent / branch : ${branch} ... "
        kill-pg
        env-pg ~/issues/21871/ent
        git-pg ${branch}
        # для origin/ent-master делаем черепик основной правки, для проведения теста.
        git -C ${repo} cherry-pick 255b5e747cb30c38925e24c0195e4745be21bf15
        install-pg
        init-pg
        # cat ${repo}/src/test/modules/test_atomic_group/test_atomic_group.conf >> ${conf}
        start-pg
      }
      {
        begin_time=$(date +'%Y-%m-%d %H:%M:%S')
        token_time=$(date +%s.%6N)

        tokens=(
          'Aborted'
          'Segmentation'
          'VALGRINDERROR'
        );

        cd ${build} && (
          export PROVE_TESTS=t/039_end_of_wal.pl

          echo "- 1.1 -"
          make -sj$(nproc) -C src/test/recovery check
          echo "- 1.2 -"
          make -sj$(nproc) -C src/test/recovery installcheck
          # make -sj$(nproc) -C src/test/regress installcheck
          # echo "- 1.3 -"
          # psql-f "${ppg}/task-sql/21574-test-epic-1.sql"
          # psql-f "${ppg}/task-sql/21574-test-bug-1.sql"

          # echo "- 1.4 -"
          # psql-c "select  sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';"
          # echo "- 1.5 -"
          # psql-f "${ppg}/task-sql/21574-test-epic-1.sql"
        )

        log-token-pg

        cd ${install} && (
          # Запуск ПГ под Valgrind
          export SRC=${repo}
          export BIN=${install}/bin

          ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
          ./bin/psql --pset=pager=off \
                      -d "postgres" \
                      -c "select pg_backend_pid(), version();"
        )

        cd ${build} && (
          export PROVE_TESTS=t/039_end_of_wal.pl

          echo "- 3.1 -"
          make -sj$(nproc) -C src/test/recovery check
          echo "- 3.2 -"
          make -sj$(nproc) -C src/test/recovery installcheck
          # echo "- 3.2 -"
          # make -sj$(nproc) -C src/test/regress installcheck
          # echo "- 3 -"
          # make -sj$(nproc) -C src/test installcheck
        )

        log-token-pg

        echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
        sleep 5

        since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
        echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
        coredumpctl --no-pager --since="${since_time}" --until="now" # 1>/dev/null 2>&1;
      }
    done
  }
  # coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}
```

```bash
# 1. Переключится на ветку, куда нужно перенести коммит
git checkout -f origin/ent-master

# 2. Примените нужный коммит по его хешу
git cherry-pick 255b5e747cb30c38925e24c0195e4745be21bf15

# 3. Быстрая проверка перед тестом
git log --oneline --graph --all -10
```


```bash
{
  {
    files=(
      "${ppg}/bash/func-pg.sh"
      "${ppg}/issue/bash/21871-main-test-v1.sh"
    ); 
  }
  
  # ... 
}
```


## https://jira.postgrespro.ru/browse/PGPRO-21887



```markdown

mGit:
https://git.postgrespro.ru/pgpro-dev/postgrespro/-/tree/21887-ent-14.25
https://git.postgrespro.ru/pgpro-dev/postgrespro/-/tree/21887-ent-15.20
https://git.postgrespro.ru/pgpro-dev/postgrespro/-/tree/21887-ent-16.16
https://git.postgrespro.ru/pgpro-dev/postgrespro/-/tree/21887-ent-17.12
https://git.postgrespro.ru/pgpro-dev/postgrespro/-/tree/21887-ent-18.7



Стресс-тестирование postgres_fdw

Описание: в условиях конкуренции за ресурсы позволяют воспроизвести гонки потоков, таймауты и просадки производительности.

1. Параллельное зацикливание штатного теста (метод Buildfarm)

В рассылке разработчиков PostgreSQL (pgsql-hackers) для воспроизведения нестабильных падений
при высокой нагрузке на CPU и автовакуум используется многократный параллельный прогон 
основного регрессионного файла postgres_fdw.sql.

Как запустить:
В contrib/postgres_fdw/Makefile дублируется имя теста в переменной REGRESS (например, 20–50 раз подряд) 
и запускают make check с флагом параллелизма (-j8 или -j16).

Что проверяет:
При одновременной работе 10+ копий теста на одном инстансе проявляются плавающие ошибки из-за фонового autovacuum, 
изменения физического порядка страниц (ctid) и задержек планировщика.

Дополнительные условия: если от дублирования переменная REGRESS будет слишком длинной то, 
вопрос, сколько гарантированно может быть прочитано в скрипте линукс и как это узнать:
- Просмотр общего ограничения длины аргументов командной строки (ARG_MAX): `getconf ARG_MAX`
- Просмотр ограничения длины одного аргумента MAX_ARG_STRLEN — это жёстко заданная константа ядра Linux,
  не экспортируется через getconf, можно вычислить самостоятельно в терминале: `echo $(( $(getconf PAGE_SIZE) * 32 ))`

  
2. Нагрузочное тестирование через pgbench с кастомными сценариями

Стандартная утилита pgbench позволяет нагрузить FDW-соединения сотнями одновременных клиентских сессий, 
чего не делают обычные регрессионные тесты.
Транзакционный стресс-тест (REPEATABLE READ). Для каждого удаленного запроса postgres_fdw 
принудительно открывает транзакцию с уровнем изоляции REPEATABLE READ (согласно документации PostgreSQL). 
Запуск pgbench -c 50 -j 10 -T 300 поверх внешних таблиц жестко нагружает менеджер соединений (connection cache) 
и выявляет утечки дескрипторов или деградацию при переключении контекста.

Тест массовой вставки (batch_size). Кастомный SQL-скрипт для pgbench с вставкой больших объемов строк (INSERT INTO foreign_table SELECT ...) 
при разных значениях опции сервера batch_size (от 1 до 1000) проверяет пропускную способность 
сетевого буфера libpq и выделение памяти на стороне координатора.

3. Асинхронный партиционированный скан (async_capable)

Один из самых тяжелых функциональных сценариев для CPU и сетевого стека — параллельный опрос десятков шардов.
Схема теста. Создается секционированная таблица (PARTITION BY HASH), 
в которой 32 или 64 партиции являются внешними таблицами (CREATE FOREIGN TABLE), 
ссылающимися на разные серверы (или разные базы на том же хосте) с включенной опцией async_capable = 'true'.

Нагрузка. Выполнение тяжелых аналитических запросов (Append с агрегацией и сортировкой) 
в 10–20 параллельных потоков заставляет бэкенд одновременно управлять сотнями асинхронных соединений libpq, 
что быстро выявляет зависания по таймаутам опроса сокетов (epoll/poll) при нехватке процессорного времени.

4. Стресс-тест с искусственной деградацией сети (tc netem)

Чтобы проверить устойчивость postgres_fdw к тормозам «соседей» по виртуальной машине без запуска второго check-world, 
в Linux используют утилиту tc (Traffic Control) на петлевом интерфейсе lo.
Настройка. Добавление искусственной задержки и джиттера на localhost (например, tc qdisc add dev lo root netem delay 20ms 10ms) 
во время прогона make -C contrib/postgres_fdw check моментально выявляет все места, где логика пула соединений, 
keep_connections или обработка SIGINT/SIGTERM при отмене запроса (cancel request) завязаны на жесткие тайминги.



Новые знания:

Ключ при запуске кластера ПГ `-k /tmp`
Ключ -k /tmp (сокращение от unix_socket_directories) при запуске сервера postgres указывает директорию, 
в которой PostgreSQL создаст файл Unix-доменного сокета для локальных подключений.

Как это работает в контексте запуска

В команде pg_ctl -D "$PGDATA" -o "-p $PGPORT -k /tmp" start:
• -o "..." передает опции напрямую исполняемому файлу сервера postgres.
• -k /tmp переопределяет параметр конфигурации unix_socket_directories. 
В результате сервер создаст скрытый файл сокета /tmp/.s.PGSQL.55432 (и lock-файл /tmp/.s.PGSQL.55432.lock).

Зачем это нужно в тестовом скрипте

• Единый путь для клиента и сервера. В разных сборках PostgreSQL (например, из системных пакетов Debian/Ubuntu против ручной сборки из исходников) дефолтная папка для сокетов различается: системные пакеты используют /var/run/postgresql, а сборка из исходников — /tmp.
• Защита от проблем с правами. Если пользователь gitlab-runner запускает временно собранный бинарник, у него обычно нет прав на запись в системную директорию /var/run/postgresql. Явное указание -k /tmp гарантирует, что сервер успешно создаст сокет, а psql и pg_regress смогут подключиться к нему локально без ошибок.
(Примечание: для полной изоляции параллельных воркеров на одном раннере вместо /tmp в -k часто передают индивидуальную папку внутри директории сборки, а клиенту указывают её через переменную PGHOST).
Нужен ли пример того, как изолировать сокеты через отдельную папку и переменную PGHOST, чтобы избежать пересечений в общем /tmp?

```

```markdown
Тесты для проверки после ванильного коммита "Introduce attribute versioning to prevent unsafe deforming"

Коммит "Introduce attribute versioning to prevent unsafe deforming" закрывает класс уязвимостей 
и ошибок типа type confusion при распаковке кортежей (tuple deforming / JIT-компиляция выражений). 
Проблема возникает, когда дескриптор кортежа (TupleDesc) или композитного типа изменяется 
прямо во время выполнения запроса или внутри кэшированного плана 
(например, из-за ALTER TYPE, ALTER TABLE или в возвращающих RECORD функциях), 
и движок пытается прочитать байты старого/нового формата по неактуальным смещениям и типам.

Для проверки этого патча (в том числе в связке с postgres_fdw, JIT и регрессионными тестами ядра) 
необходимо прогнать следующие группы сценариев.

1. Изменение структуры таблицы и композитного типа во время активного курсора

Главный вектор атаки и сбоя — изменение схемы между фетчами одного открытого курсора (FETCH), когда деформирование кортежей уже инициализировано.
• Подмена колонок через ALTER TABLE (локально и через postgres_fdw). Открыть курсор DECLARE c CURSOR FOR SELECT * FROM foreign_table;, сделать FETCH 1 FROM c;, затем в другой сессии (или на удаленном сервере) изменить тип колонки (ALTER TABLE ... ALTER COLUMN ... TYPE text вместо int), добавить/удалить колонку и продолжить FETCH ALL FROM c;. Запрос должен либо безопасно выбросить ошибку несовместимости типов, либо корректно перестроить TupleDesc без чтения мусора из памяти и падения SIGSEGV.
• Изменение CREATE TYPE ... AS (композитные типы). Использовать композитный тип в качестве колонки таблицы или возвращаемого значения функции, открыть курсор, выполнить ALTER TYPE ... ADD ATTRIBUTE или ALTER ATTRIBUTE ... TYPE, и продолжить чтение из курсора или кэшированного PL/pgSQL-плана.

2. Стресс-тестирование с принудительным JIT (jit_above_cost = 0)

Механизм tuple deforming напрямую компилируется в машинный код через LLVM JIT (slot_compile_deform). Ошибки версионирования атрибутов чаще всего приводят к сегфолтам именно при включенном JIT.
• Настройка сессии. Перед прогоном тестов установить:sql
SET jit = on;
SET jit_above_cost = 0;
SET jit_inline_above_cost = 0;
SET jit_optimize_above_cost = 0;
Use code with caution.
• Что прогнать с JIT. Повторно запустить регрессионные тесты alter_table, plpgsql, rowtypes, join и contrib/postgres_fdw с этими параметрами. Если версионирование атрибутов реализовано корректно, JIT-скомпилированная функция распаковки не обратится за пределы выделенного буфера кортежа.

3. Конкурентные DDL и DML в две сессии (isolationtester / pgbench)

Проверка отсутствия гонок (race conditions) при инвалидации кэша отношений (relcache / typcache) во время массового сканирования.
• Сессия 1 (поток чтения/записи). В бесконечном цикле выполняет SELECT и UPDATE по партиционированной таблице и внешней таблице postgres_fdw (включая RETURNING * и обращение к системным или композитным полям t.*).
• Сессия 2 (поток DDL). В цикле выполняет безопасные или меняющие физическое представление операции: ALTER TABLE ... ADD COLUMN ... DEFAULT ..., ALTER TABLE ... DROP COLUMN ..., ALTER FOREIGN TABLE ... ALTER COLUMN ... TYPE ....
• Критерий успеха. Отсутствие падений бэкенда (PANIC / Segmentation fault), ошибок invalid memory alloc request size и срабатывания Assert в сборках с --enable-cassert.

4. Функции, возвращающие RECORD и полиморфные типы (anyelement)

Именно в SRF (Set-Returning Functions) и PL/pgSQL кэшированный TupleDesc часто переиспользуется между вызовами.
• Динамический RECORD в SELECT. Вызов функции RETURNS SETOF record в списке выборки (SELECT my_srf() FROM ...), где на первой строке возвращается структура (int, text), а на второй — (text, numeric) или меняются атрибуты передаваемого внутрь RECORD.
• Передача ROW во внешнюю таблицу. Выполнение SELECT f_table FROM f_table; (whole-row reference) через postgres_fdw при рассинхронизации схемы между локальной внешней таблицей и удаленной таблицей.

Готовый SQL-скрипт для быстрой проверки в psql

Вы можете выполнить этот минимальный воспроизводящий сценарий с включенным JIT и cassert:
sql
SET jit = on;
SET jit_above_cost = 0;

CREATE TYPE comp_v1 AS (a int, b text);
CREATE TABLE test_deform (id int, data comp_v1);
INSERT INTO test_deform VALUES (1, ROW(10, 'hello')), (2, ROW(20, 'world'));

BEGIN;
DECLARE cur CURSOR FOR SELECT id, (data).* FROM test_deform;
FETCH 1 FROM cur;

-- Меняем структуру композитного типа прямо посреди работы курсора
ALTER TYPE comp_v1 ALTER ATTRIBUTE a TYPE text;
ALTER TYPE comp_v1 ADD ATTRIBUTE c numeric DEFAULT 99.9;

-- Следующий FETCH не должен вызывать SIGSEGV или чтение битых указателей
FETCH ALL FROM cur;
COMMIT;

DROP TABLE test_deform;
DROP TYPE comp_v1;
Use code with caution.
Нужен ли вам специфический тест для isolationtester (.spec-файл), который проверяет конкурентный ALTER FOREIGN TABLE и FETCH из postgres_fdw в две сессии?

Ниже приведен готовый .spec-файл для isolationtester, который проверяет сценарии конкурентного изменения структуры таблицы и композитного типа во время активного курсора и чтения через postgres_fdw (с принудительно включенным JIT).
Этот тест проверяет, что изменение схемы в сессии s2 (как через ALTER FOREIGN TABLE, так и через изменение удаленной таблицы и ALTER TYPE) не вызывает type confusion, срабатывания Assert или SIGSEGV при продолжении FETCH в сессии s1.

Файл спецификации: fdw_attr_versioning.spec

Сохраните этот код в директорию contrib/postgres_fdw/specs/fdw_attr_versioning.spec (или в src/test/isolation/specs/).
spec
setup
{
CREATE EXTENSION IF NOT EXISTS postgres_fdw;

    -- Подключаем loopback-сервер на текущую тестовую БД
    DO $$
    BEGIN
        EXECUTE format(
            'CREATE SERVER loopback FOREIGN DATA WRAPPER postgres_fdw OPTIONS (dbname %L, port %L)',
            current_database(),
            current_setting('port')
        );
    END $$;

    CREATE USER MAPPING FOR CURRENT_USER SERVER loopback;

    CREATE TYPE fdw_comp_type AS (x int, y text);

    CREATE TABLE remote_ver_tbl (
        id int,
        payload text,
        comp fdw_comp_type
    );

    INSERT INTO remote_ver_tbl VALUES
        (1, 'row_one', ROW(100, 'alpha')),
        (2, 'row_two', ROW(200, 'beta')),
        (3, 'row_three', ROW(300, 'gamma'));

    CREATE FOREIGN TABLE foreign_ver_tbl (
        id int,
        payload text,
        comp fdw_comp_type
    ) SERVER loopback OPTIONS (table_name 'remote_ver_tbl');
}

teardown
{
DROP FOREIGN TABLE IF EXISTS foreign_ver_tbl;
DROP TABLE IF EXISTS remote_ver_tbl;
DROP TYPE IF EXISTS fdw_comp_type;
DROP USER MAPPING IF EXISTS FOR CURRENT_USER SERVER loopback;
DROP SERVER IF EXISTS loopback;
}

session s1
setup
{
SET jit = on;
SET jit_above_cost = 0;
SET jit_inline_above_cost = 0;
SET jit_optimize_above_cost = 0;
}
step s1_begin       { BEGIN; }
step s1_cursor      { DECLARE c1 CURSOR FOR SELECT id, payload, (comp).* FROM foreign_ver_tbl ORDER BY id; }
step s1_fetch_one   { FETCH 1 FROM c1; }
step s1_fetch_rest  { FETCH ALL FROM c1; }
step s1_select_all  { SELECT id, payload, (comp).* FROM foreign_ver_tbl ORDER BY id; }
step s1_commit      { COMMIT; }

session s2
step s2_alter_ft_type   { ALTER FOREIGN TABLE foreign_ver_tbl ALTER COLUMN id TYPE bigint; }
step s2_alter_ft_drop   { ALTER FOREIGN TABLE foreign_ver_tbl DROP COLUMN payload; }
step s2_alter_comp_type { ALTER TYPE fdw_comp_type ALTER ATTRIBUTE x TYPE text; }
step s2_alter_rem_type  { ALTER TABLE remote_ver_tbl ALTER COLUMN id TYPE text; }

# 1. Изменение типа колонки внешней таблицы посреди работы курсора
permutation s1_begin s1_cursor s1_fetch_one s2_alter_ft_type s1_fetch_rest s1_commit

# 2. Удаление колонки внешней таблицы посреди работы курсора
permutation s1_begin s1_cursor s1_fetch_one s2_alter_ft_drop s1_fetch_rest s1_commit

# 3. Изменение композитного типа, распаковываемого через (comp).*, во время FETCH
permutation s1_begin s1_cursor s1_fetch_one s2_alter_comp_type s1_fetch_rest s1_commit

# 4. Рассинхронизация типов: удаленная таблица сменила int на text, а внешняя еще нет
permutation s2_alter_rem_type s1_select_all
Use code with caution.

Как запустить этот тест

Для запуска вам понадобится собранный бинарник pg_isolation_regress (собирается автоматически при make в src/test/isolation) и запущенный инстанс PostgreSQL (или через make check внутри contrib/postgres_fdw, если прописать тест в Makefile).
• Добавление в contrib/postgres_fdw/Makefile. Добавьте в Makefile модуля строку:makefile
ISOLATION = fdw_attr_versioning
Use code with caution.
• Запуск. Выполните из корня дерева исходников:bash
make -C contrib/postgres_fdw installcheck
Use code with caution.
(или make -C contrib/postgres_fdw check, если хотите прогон на временном кластере).

На что смотреть в результате

При первом запуске isolationtester создаст файл с фактическим выводом и сравнит его с эталонным (.out).
• Корректное поведение. В первых трех пермутациях PostgreSQL должен либо безопасно завершить FETCH ALL с учетом новой версии атрибутов, либо выбросить штатную SQL-ошибку (например, ERROR: cached plan must not change result type или ошибку несовместимости типов), а в четвертой — корректно преобразовать текст в int или выдать ошибку парсинга invalid input syntax for type integer.
• Признак бага в патче. Любое падение сервера (server closed the connection unexpectedly), срабатывание TRAP: FailedAssertion в логе постмастера или возврат мусорных значений вместо чисел/строк.
Нужен ли вам готовый эталонный .out-файл для этого теста, чтобы сразу положить его в contrib/postgres_fdw/expected/ и включить в CI-прогон?


```


```bash
{
  {
    files=(
      "${ppg}/bash/func-pg.sh"
      "${ppg}/issue/bash/21887-main-test-v1.sh"
      "${ppg}/issue/plsql/21887-pgbench-init-fdw.sql"
      "${ppg}/issue/plsql/21887-tx-stress.sql"
      "${ppg}/issue/plsql/21887-batch-insert.sql"
      "${ppg}/issue/plsql/21887-async-queries.sql" 
      "${ppg}/issue/plsql/21887-async-init.sql"
    ); 
  }
  
  # ... 
}
```





## https://jira.postgrespro.ru/browse/PGPRO-14728

```bash
# Выполните поиск по изменениям в парсере SQL или регрессионных тестах вашего коммита:bash
{
  git fetch --all
  git checkout -f 'origin/14728-ent-master'
  git grep -n "PREPARE TRANSACTION" src/backend/parser/gram.y
}
```

```bash
{
  # ps aux | grep -E '[p]ostgres([[:space:]]|:)'
  {
    source ${ppg}/bash/func-pg.sh
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    branches=(
      'origin/14728-ent-master'
      # 'origin/14728-ent-19.1'
    );
    for branch in "${branches[@]}"; do
      {
        echo "Ent / branch : ${branch} ... "
        kill-pg
        env-pg ~/issues/14728/ent
        git-pg ${branch}
        install-pg
        init-pg
        set-conf-v2 "max_connections:1000"
        set-conf-v2 "max_prepared_transactions:64"
        set-conf-v2 "enable_tx_groups:true"
        # cat ${repo}/src/test/modules/test_atomic_group/test_atomic_group.conf >> ${conf}
        start-pg
      }
      {
        begin_time=$(date +'%Y-%m-%d %H:%M:%S')
        token_time=$(date +%s.%6N)

        tokens=(
          'Aborted'
          'Segmentation'
          'VALGRINDERROR'
        );

        cd ${build} && (
          echo "- 1.1 -"
          echo "pwd: $(pwd)"
           psql-c "CREATE TABLE IF NOT EXISTS test_tab (id INT);"

          # echo "Frame #1"
          # # Сессия 1: открываем транзакцию в группе в фоне без PREPARE
          # psql-c "BEGIN TRANSACTION IN GROUP 'g_unprepared_crash'; INSERT INTO test_tab VALUES (999); SELECT pg_sleep(30);" &
          # PID=$!
          # sleep 1
          # echo "Frame #2"
          # # Сессия 2: записываем .signal на диск и роняем сервер
          # psql-c "CHECKPOINT;"
          # ${install}/bin/pg_ctl -D "${data}" stop -m immediate
          # wait "${PID}" 2>/dev/null || true
          # echo "Frame #3"
          # # Перезапуск и проверка состояния
          # start-pg
          # psql-c "SELECT * FROM pg_atomic_group_members WHERE gid = 'g_unprepared_crash';"
          # ls -la "${data}/pg_twophase"
          # echo "Frame #4"
          # psql-c "ROLLBACK GROUP 'g_unprepared_crash';"
          # psql-c "SELECT * FROM pg_atomic_group_members WHERE gid = 'g_unprepared_crash';"
          # ls -la "${data}/pg_twophase"
          

          echo "=== Шаг 1: Создаем 3 смешанные группы (по 2 prepared + 2 not_prepared) ==="
          pids=()
          for g in 1 2 3; do
              gname="g_mixed_${g}"
              # 2 подготовленных участника (создадут state-файлы)
              for w in 1 2; do
                  psql-c "BEGIN TRANSACTION IN GROUP '${gname}'; INSERT INTO test_tab VALUES (${g}); PREPARE TRANSACTION IN GROUP;"
              done
              # 2 неподготовленных участника (создадут .signal файлы после CHECKPOINT)
              for w in 3 4; do
                  psql-c "BEGIN TRANSACTION IN GROUP '${gname}'; INSERT INTO test_tab VALUES (${g}); SELECT pg_sleep(30);" &
                  pids+=($!)
              done
          done
          
          sleep 1
          psql-c "CHECKPOINT;"
          
          echo "Файлов в pg_twophase до краша (ожидаем 12: 6 state + 6 .signal):"
          ls -1 "${data}/pg_twophase" | wc -l
          
          echo "=== Шаг 2: Первый краш (immediate) и рестарт ==="
          ${install}/bin/pg_ctl -D "${data}" stop -m immediate >/dev/null
          for pid in "${pids[@]}"; do wait "$pid" 2>/dev/null || true; done
          start-pg

          echo "Статусы участников после 1-го рестарта:"
          psql-c "SELECT gid, status, count(*) FROM pg_atomic_group_members GROUP BY gid, status ORDER BY gid, status;"
          echo "Файлов в pg_twophase после 1-го рестарта:"
          ls -la "${data}/pg_twophase"
          
          echo "=== Шаг 3: Проверка запрета COMMIT GROUP IN для смешанной (частично failed) группы ==="
          if psql-c "COMMIT GROUP IN 'g_mixed_1';" 2>/tmp/commit_err.log; then
              echo "BUG: COMMIT GROUP IN 'g_mixed_1' прошел успешно, хотя в группе есть failed участники!"
              exit 1
          else
              echo "OK: Коммит заблокирован ожидаемой ошибкой:"
              cat /tmp/commit_err.log
              rm -f /tmp/commit_err.log
          fi

          echo "=== Шаг 4: Откат всех групп + второй краш сразу после отката ==="
          for g in 1 2 3; do
              psql-c "ROLLBACK GROUP 'g_mixed_${g}';"
          done

          # Роняем сервер сразу после ROLLBACK GROUP (до очередного CHECKPOINT)
          ${install}/bin/pg_ctl -D "${data}" stop -m immediate >/dev/null
          start-pg

          echo "=== Шаг 5: Финальная проверка после 2-го рестарта ==="
          psql-c "SELECT * FROM pg_atomic_group_members;"
          echo "Содержимое pg_twophase (должно быть пусто):"
          ls -la "${data}/pg_twophase"
          
          LEFTOVER_FILES=$(ls -1 "${data}/pg_twophase" | wc -l)
          if [[ "${LEFTOVER_FILES}" -ne 0 ]]; then
              echo "BUG: В pg_twophase остались неубранные файлы (${LEFTOVER_FILES} шт.)!"
              exit 1
          fi
          echo "SUCCESS: Все 12 файлов (state и .signal) полностью удалены, частичный коммит заблокирован!"
          

# баг-репорт для разработчика задачи 14728
# ### Баг: `COMMIT GROUP IN` разрешает фиксацию группы при наличии участников в статусе `failed` после Crash Recovery
# 
# #### Описание проблемы
# Если в транзакционной группе (`atomic group`) часть участников успела выполнить `PREPARE TRANSACTION IN GROUP`, 
# а часть осталась в состоянии `not_prepared` в момент аварийного завершения работы сервера (`stop -m immediate` после `CHECKPOINT`), 
# то после рестарта неподготовленные участники переходят в статус `failed`.
# 
# При последующем вызове `COMMIT GROUP IN '<gid>'` сервер не блокирует фиксацию 
# (в отличие от ситуации, когда вся группа состоит из `failed` участников, 
# или когда есть `not_prepared` участники), и частично фиксирует группу (только `prepared` транзакции), нарушая атомарность группы.
# 
# #### Шаги воспроизведения
# 1. В группе `'g_mixed_1'` запустить 2 транзакции с `PREPARE TRANSACTION IN GROUP` и 2 транзакции оставить открытыми (`BEGIN TRANSACTION IN GROUP 'g_mixed_1'` без `PREPARE`).
# 2. Выполнить `CHECKPOINT;` (в `pg_twophase` создаются 2 state-файла и 2 `.signal`-файла).
# 3. Остановить сервер через `pg_ctl stop -m immediate` и запустить заново.
# 4. Проверить `SELECT gid, status, count(*) FROM pg_atomic_group_members WHERE gid = 'g_mixed_1' GROUP BY 1, 2;`:
#    - `failed | 2`
#    - `prepared | 2`
# 5. Выполнить `COMMIT GROUP IN 'g_mixed_1';`.
# 
# #### Фактический результат
# `COMMIT GROUP IN 'g_mixed_1'` завершается успешно (`COMMIT`), фиксируя только 2 из 4 транзакций группы.
# 
# #### Ожидаемый результат
# `COMMIT GROUP IN 'g_mixed_1'` должен завершаться ошибкой (аналогично `ERROR: group "g_mixed_1" is failed`), разрешая для такой группы только `ROLLBACK GROUP 'g_mixed_1'`.

#  Ниже приведен минимальный SQL-скрипт воспроизведения (разделенный на 3 логических шага, так как требуется перезапуск сервера между сессиями):
#  
#  Шаг 1. Подготовка данных и краш (Сессия 1 + Сессия 2)
#  
#  • Сессия 1 (удерживаем второй участник группы открытым без PREPARE):sql

#  CREATE TABLE test_tab (id int);
#  
#  -- Участник 1: доводим до PREPARED
#  BEGIN TRANSACTION IN GROUP 'g_mixed';
#  INSERT INTO test_tab VALUES (1);
#  PREPARE TRANSACTION IN GROUP;
#  
#  -- Участник 2: оставляем открытым (not_prepared)
#  BEGIN TRANSACTION IN GROUP 'g_mixed';
#  INSERT INTO test_tab VALUES (2);
#  Use code with caution.

#  • Сессия 2 (сбрасываем .signal на диск и аварийно роняем сервер):sql
#  CHECKPOINT;
#  -- Далее в терминале: pg_ctl -D $PGDATA stop -m immediate && pg_ctl -D $PGDATA start
#  -- Далее в терминале: ${install}/bin/pg_ctl -D ${data} stop -m immediate && start-pg
#  Use code with caution.
#  
#  Шаг 2. Проверка после рестарта (Сессия 3)
#  
#  sql
#  -- Видим смешанное состояние: 1 prepared и 1 failed
#  SELECT gid, transaction, status FROM pg_atomic_group_members WHERE gid = 'g_mixed';
#  
#  -- БАГ: команда проходит успешно, фиксируя только половину группы (значение 1), хотя в группе есть failed участник
#  COMMIT GROUP IN 'g_mixed';
#  
#  -- В таблице появляется только 1 строка вместо 2 (атомарность группы нарушена)
#  SELECT * FROM test_tab;
#  Use code with caution.
#  Нужно ли оформить этот сценарий в виде готового теста для Perl TAP (001_atomic_group.pl), чтобы разработчик мог сразу добавить его в регрессионный набор патча?

    
        )

        log-token-pg

        echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
        sleep 5

        since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
        echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
        coredumpctl --no-pager --since="${since_time}" --until="now" # 1>/dev/null 2>&1;
      }
    done
  }

  # coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}
```

```bash
{
  {
    files=(
      "${ppg}/bash/func-pg.sh"
      "${ppg}/issue/bash/14728-main-atomic-group-stress-v1.sh"
      "${ppg}/issue/bash/14728-atomic-group-stress.sh"
      "${ppg}/issue/bash/14728-atomic-group-crash-test.sh"
      "${ppg}/issue/bash/14728-repro-unprepared-crash.sh"
      "${ppg}/issue/bash/14728-atomic-group-standby-stress.sh"
    ); 
  }
  
  # ... 
}
```

## https://jira.postgrespro.ru/browse/PGPRO-21909


```bash
{
  {
    files=(
      "${ppg}/bash/func-pg.sh"
      "${ppg}/issue/bash/21909-main-btree_index-v1.sh"
      "${ppg}/issue/plsql/21909-btree-parallel-saop.sql"
      "${ppg}/issue/bash/21909-init-btree-parallel-saop.sql"
    ); 
  }
  # ... 
}
```


scp ${file} ${vm}:~/upload
issues/14728/ent/build/install/data/postgresql.log





## https://jira.postgrespro.ru/browse/PGPRO-21895



```bash
{
  # ps aux | grep -E '[p]ostgres([[:space:]]|:)'
  {
    source "${ppg}/bash/func-pg.sh"
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    branches=(
      # 'origin/21871-std-18.7-10.11.2026'
      'origin/21895-std-19'
    );
    for branch in "${branches[@]}"; do
      {
        echo "Ent / branch : ${branch} ... "
        kill-pg
        env-pg ~/issues/21895/ent
        git-pg ${branch}
        # для origin/ent-master делаем черепик основной правки, для проведения теста.
        # git -C ${repo} cherry-pick 255b5e747cb30c38925e24c0195e4745be21bf15
        install-pg
        init-pg
        set-conf-v2 "shared_preload_libraries:'pg_stat_statements'"
        set-conf-v2 "shared_preload_libraries:'pgpro_stat_statements'"
        # cat ${repo}/src/test/modules/test_atomic_group/test_atomic_group.conf >> ${conf}
        start-pg
      }
      {
        begin_time=$(date +'%Y-%m-%d %H:%M:%S')
        token_time=$(date +%s.%6N)

        tokens=(
          'Aborted'
          'Segmentation'
          'VALGRINDERROR'
        );

        cd ${build} && (
          echo "- 1.1 -"
          # make -sj$(nproc) -C src/test/recovery check
          # echo "- 1.2 -"
          # make -sj$(nproc) -C src/test/recovery installcheck
          # make -sj$(nproc) -C src/test/regress installcheck
          # echo "- 1.3 -"
          # psql-f "${ppg}/task-sql/21574-test-epic-1.sql"
          # psql-f "${ppg}/task-sql/21574-test-bug-1.sql"

          # echo "- 1.4 -"
          # psql-c "select  sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';"
          # echo "- 1.5 -"
          # psql-f "${ppg}/task-sql/21574-test-epic-1.sql"
        )

        log-token-pg

        cd ${install} && (
          # Запуск ПГ под Valgrind
          export SRC=${repo}
          export BIN=${install}/bin

          ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
          ./bin/psql --pset=pager=off \
                      -d "postgres" \
                      -c "select pg_backend_pid(), version();"
        )

        cd ${build} && (
          echo "- 3.1 -"
          # make -sj$(nproc) -C src/test/recovery check
          # echo "- 3.2 -"
          # make -sj$(nproc) -C src/test/recovery installcheck
          # echo "- 3.2 -"
          # make -sj$(nproc) -C src/test/regress installcheck
          # echo "- 3 -"
          # make -sj$(nproc) -C src/test installcheck
        )

        log-token-pg

        echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
        sleep 5

        since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
        echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
        coredumpctl --no-pager --since="${since_time}" --until="now" # 1>/dev/null 2>&1;
      }
    done
  }
  # coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}
```




## https://jira.postgrespro.ru/browse/PGPRO-20249


```markdown
relminmxid — это системный столбец в каталоге pg_class (для каждой таблицы и материализованного представления), 
который хранит самый старый идентификатор мультитранзакции (MultiXactId), всё ещё присутствующий в незамороженном виде внутри этой таблицы.

Зачем он нужен в PostgreSQL

1. Что такое MultiXactId:
Когда несколько транзакций одновременно блокируют одну и ту же строку (например, через SELECT ... FOR SHARE или при проверке внешних ключей), 
   PostgreSQL объединяет их идентификаторы в группу — мультитранзакцию (MultiXact), а в заголовок строки (xmax) записывает её общий номер (MultiXactId).
2. Роль relminmxid как «нижней границы»:
	• Значение relminmxid гарантирует, что в данной таблице нет ни одной строки с живым MultiXactId старше 
   этого порога — все более старые мультитранзакции уже либо очищены, либо «заморожены» (VACUUM FREEZE).
	• Это прямой аналог поля relfrozenxid (которое отслеживает возраст обычных транзакций XID), только для мультитранзакций.
3. Защита от переполнения (Wraparound) и очистка SLRU-файлов:
	• По минимальному значению relminmxid среди всех таблиц базы вычисляется граница всей базы (pg_database.datminmxid), 
   а по минимуму среди всех баз — граница всего кластера (oldestMultiXid в pg_control).
	• Как только VACUUM продвигает relminmxid вперёд, PostgreSQL понимает, что старые файлы в каталогах pg_multixact/offsets 
   и pg_multixact/members больше никому не нужны, и безопасно удаляет их, предотвращая переполнение счётчика (MultiXactId wraparound) и рост диска.

Как посмотреть на практике

Узнать текущее значение relminmxid и «возраст» мультитранзакций для своих таблиц можно запросом:
sql
SELECT relname,
       relminmxid,
       mxid_age(relminmxid) AS mxid_age
FROM pg_class
WHERE relkind IN ('r', 'm')
ORDER BY mxid_age DESC
LIMIT 10;
Use code with caution.
Нужно ли разобрать подробнее, как VACUUM продвигает relminmxid или почему в pg_class хранится именно порог, а не список всех мультитранзакций?

```

```bash
{
  {
    source "${ppg}/bash/func-pg.sh"
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
#  {
#    branch='origin/std-17.6'
#    echo "Ent / branch : ${branch} ... "
#    kill-pg
#    env-pg ~/issues/20249/std17
#    git-pg ${branch}
#    install-pg
#    std=${install}
#  }
  {
    # branch='origin/20249-ent-master'
    branch='origin/19782-ent-19.0-2'
    echo "Ent / branch : ${branch} ... "
    kill-pg
    env-pg ~/issues/20249/ent
    git-pg ${branch}
    # patch-pg ${ppg}/issue/patch/20249-v-fix-1.patch
    # cp -f ~/pgpro/src/bin/pg_upgrade/t/009_multixact_64bit_boundary.pl ${repo}/src/bin/pg_upgrade/t/
    # cp -f ~/sandbox/slonik/20249/009_multixact_64bit_boundary.pl ${repo}/src/bin/pg_upgrade/t/
    # install-pg
    install-m32
    cd ${build} && {
      make -sj$(nproc) -C contrib/pgpro_redefinition install
    }
    init-pg
    start-pg
    # gdb --args ${install}/bin/postgres -D ${data} -l ${log}
    # echo "Does it exist - t/009_multixact_64bit_boundary.pl ?"
    # ls -l ${repo}/src/bin/pg_upgrade/t/009_multixact_64bit_boundary.pl
    
    cd ${build} && {
      # oldinstall="${std}" make -sj$(nproc) -C src/bin/pg_upgrade check \
      # PROVE_TESTS="t/009_multixact_64bit_boundary.pl" # PROVE_FLAGS="--verbose"
      
      echo "- 1.1 -"
      make -sj$(nproc) -C contrib/pgpro_redefinition check
      echo "- 1.2 -"
      make -sj$(nproc) -C contrib/pgpro_redefinition installcheck
    }
  }
  # coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}
```

```bash
{
  # ps aux | grep -E '[p]ostgres([[:space:]]|:)'
  {
    source "${ppg}/bash/func-pg.sh"
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    branches=(
      'origin/20249-ent-master'
      'origin/std-17.6'
    );
    for branch in "${branches[@]}"; do
      {
        echo "Ent / branch : ${branch} ... "
        kill-pg
        env-pg ~/issues/20249/${branch##*/}
        git-pg ${branch}
        [[ 'origin/20249-ent-master' == "${branch}" ]] && patch-pg ${ppg}/issue/patch/20249-v-fix-1.patch
        install-pg
        # init-pg
        # start-pg
        # gdb --args ${install}/bin/postgres -D ${data} -l ${log}
      }
    done
  }
  # coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}
```

== PGPRO-20249 большие офсеты v2, запуск 2026-12-10 17:26:12
--- версии деревьев ---
std-17.6 [HEAD]: baafa1cd462 2025-10-22 [DOC] Automatic translation update
20249-ent-master [HEAD]: dfb8de63981 2026-12-03 [PGPRO-20249] Review fixes.
src : postgres (PostgreSQL) 17.6
tgt : postgres (PostgreSQL) 20devel
--- зона O0 -> ent ---
old control: oldestMulti=1 nextId=2 nextOff=3
ok    - O0/ent: мультиксакты созданы (nextOff=3)
ok    - O0/ent: pg_upgrade прошёл
ok    - O0/ent: assert отсутствует
ok    - O0/ent: 'Converting pg_multixact files' отработала
new control: oldestMulti=1 nextId=2 nextOff=2
ok    - O0/ent: control id/oldest перенесены
inv   - O0/ent: [F1] nextOff сжат/изменён: было 3, стало 2
ok    - O0/ent: участники мультиксактов old/new совпадают
ok    - O0/ent: VACUUM FREEZE прошёл
inv   - O0/ent: [F4] в логе сервера ERROR:
2026-12-10 17:26:24.829 MSK [199794] ERROR:  MultiXact 2 has invalid next offset
--- зона O1 -> ent ---
FAIL  - O1/ent: datminmxid=1, ожидалось 2147483653
old control: oldestMulti=2147483653 nextId=2147483656 nextOff=2147483656
ok    - O1/ent: мультиксакты созданы (nextOff=2147483656)
ok    - O1/ent: pg_upgrade прошёл
ok    - O1/ent: assert отсутствует
ok    - O1/ent: 'Converting pg_multixact files' отработала
new control: oldestMulti=2147483653 nextId=2147483656 nextOff=4
ok    - O1/ent: control id/oldest перенесены
inv   - O1/ent: [F1] nextOff сжат/изменён: было 2147483656, стало 4
FAIL  - O1/ent: [F2] участники РАЗЛИЧАЮТСЯ
3d2
< 751|sh
6d4
< 755|sh
ok    - O1/ent: VACUUM FREEZE прошёл
inv   - O1/ent: [F4] в логе сервера ERROR:
2026-12-10 17:26:45.911 MSK [200187] ERROR:  found multixact 2147483655 from before relminmxid 4294967296
--- зона O2 -> ent ---
FAIL  - O2/ent: datminmxid=1, ожидалось 4294967290
old control: oldestMulti=4294967290 nextId=4294967293 nextOff=4294966278
ok    - O2/ent: мультиксакты созданы (nextOff=4294966278)
ok    - O2/ent: pg_upgrade прошёл
ok    - O2/ent: assert отсутствует
ok    - O2/ent: 'Converting pg_multixact files' отработала
new control: oldestMulti=4294967290 nextId=4294967293 nextOff=4
ok    - O2/ent: control id/oldest перенесены
inv   - O2/ent: [F1] nextOff сжат/изменён: было 4294966278, стало 4
FAIL  - O2/ent: [F2] участники РАЗЛИЧАЮТСЯ
3d2
< 751|sh
6d4
< 755|sh
FAIL  - O2/ent: [F1b] 2^32 не пересечена (NextMultiXactId=4294967293)
ok    - O2/ent: pg_get_multixact_members(2^32) читается
ok    - O2/ent: VACUUM FREEZE прошёл
inv   - O2/ent: [F4] в логе сервера ERROR:
2026-12-10 17:27:06.965 MSK [200574] ERROR:  found multixact 4294967292 from before relminmxid 4294967296
2026-12-10 17:27:07.966 MSK [200580] ERROR:  found multixact 4294967292 from before relminmxid 4294967296
2026-12-10 17:27:07.988 MSK [200585] ERROR:  found multixact 4294967292 from before relminmxid 4294967296
--- зона O3 -> ent ---
FAIL  - O3/ent: datminmxid=1, ожидалось 2
old control: oldestMulti=2 nextId=2 nextOff=3000000000
ok    - O3/ent: мультиксакты созданы (nextOff=3000000000)
FAIL  - O3/ent: pg_upgrade rc=1
Performing Consistency Checks
-----------------------------
Checking cluster versions                                     ok
Checking cluster editions                                     ok
Checking database connection settings                         ok
Checking for unsupported encodings                            ok
Checking names of databases, roles, and tablespaces           ok
Checking database user is the install user                    ok
Checking for prepared transactions                            ok
Checking oldestXID and oldestMultiXid consistency             
oldestMultiXid (2) in control file is newer than the datminmxid (1) of database "postgres"
Failure, exiting
--- зона O4 -> ent ---
old control: oldestMulti=1 nextId=1 nextOff=0
FAIL  - O4/ent: мультиксактов нет (nextOff=0)
ok    - O4/ent: pg_upgrade прошёл
ok    - O4/ent: assert отсутствует
ok    - O4/ent: 'Converting pg_multixact files' отработала
new control: oldestMulti=1 nextId=1 nextOff=1
ok    - O4/ent: control id/oldest перенесены
inv   - O4/ent: [F1] nextOff сжат/изменён: было 0, стало 1
RESULT: big-offsets ok=25 fail=8 inv=7 2026-12-10 17:27:29
ALLDONE


/home/jomikk/sandbox/slonik/20249/20249-big-offsets-v4.sh:
>
/home/jomikk/issues/20249/20249-ent-master/build/install/bin/vacuumdb -U postgres --all --analyze-in-stages --missing-stats-only
/home/jomikk/issues/20249/20249-ent-master/build/install/bin/vacuumdb -U postgres --all --analyze-only
Running this script will delete the old cluster's data files:
./delete_old_cluster.sh
--- Состояние NEW (ent) сразу после pg_upgrade ---
Latest checkpoint's NextMultiXactId:  4294967293
Latest checkpoint's NextMultiOffset:  4
Latest checkpoint's oldestMultiXid:   4294967290
=== [5] Пересечение границы 2^32 на новом кластере и VACUUM FREEZE ===
ERROR:  found multixact 4294967292 from before relminmxid 4294967296
ERROR:  found multixact 4294967292 from before relminmxid 4294967296

Это баг, и именно в коде патча/ядра при обработке перехода MultiXactId через границу 2^32 (4294967296) — вы поймали реальную регрессию.

Почему это именно баг ядра, а не ошибка теста

1. Что должно было произойти с relminmxid:
   • При создании таблицы mx_t в старом кластере (17.6) её поле pg_class.relminmxid получило нормальное значение 1.
   • При pg_upgrade это значение 1 перенеслось в новый кластер (в pg_class.relminmxid по-прежнему хранится 32-битный MultiXactId, где порядок определяется по модулю 2^32 через MultiXactIdPrecedes(), то есть 1 < 4294967292 не выполняется — по круговой арифметике XID/MXID значение 4294967292 находится до 1 на расстоянии 4 шагов!).
   • Но почему-то в сообщении об ошибке PostgreSQL показал:
   found multixact 4294967292 from before relminmxid 4294967296
2. Откуда взялось число 4294967296 (2^32):
   • В 32-битном pg_class.relminmxid числа 4294967296 не существует (максимум uint32 — 4294967295).
   • Значение 4294967296 — это 1 с добавленной эпохой 1 (1 * 2^32 + 1 или 0 эпоха после pg_upgrade), то есть 64-битный FullMultiXactId / смещение эпохи!
   • В pg_upgrade при переносе relminmxid = 1 в новый кластер ему по ошибке была присвоена следующая эпоха (epoch = 1) (как будто 1 уже перешагнуло через 2^32, хотя oldestMultiXid в pg_control был 4294967290, то есть находился в эпохе 0!).
   • В результате PostgreSQL решил, что relminmxid таблицы равен 1 * 2^32 + 0 = 4294967296 (эпоха 1), а реальный кортеж в этой таблице 4294967292 (эпоха 0) оказался «старше порога заморозки» (4294967292 < 4294967296), и VACUUM / блокировка строки упала с ошибкой целостности данных.

Как убедиться и зафиксировать этот баг для разработчиков

Чтобы воспроизведение было на 100% чистым и неопровержимым:
1. В чистом тесте НЕ нужно подменять pg_class.relminmxid вручную (так как в реальной жизни у пользователя после долгой работы базы таблица, созданная давно, действительно имеет relminmxid = 1, а oldestMultiXid и NextMultiXactId докрутились до 4294967290).
2. Проверьте сразу после pg_upgrade (до запуска mx-make на новом кластере), чему равны:
   • oldestMultiXid и его эпоха в pg_controldata (Latest checkpoint's oldestMultiXid и oldestMultiXid's DB);
   • SELECT relname, relminmxid FROM pg_class WHERE relname = 'mx_t'; и SELECT datname, datminmxid FROM pg_database;.
3. Вы увидите, что pg_upgrade при конвертации 32-битного relminmxid = 1 неверно вычислил его эпоху относительно NextMultiXactId = 4294967293 (привязал 1 к эпохе 1 вместо эпохи 0, хотя 1 в старом кластере было меньше 4294967293 в эпохе 0).


$ ./repro-20249-relminmxid-2p32.sh
initdb: --icu-locale not specified, using lc_collate
initdb: warning: enabling "trust" authentication for local connections
initdb: hint: You can change this by editing pg_hba.conf or using the option -A, or --auth-local and --auth-host, the next time you run initdb.
initdb: --icu-locale not specified, using lc_collate
initdb: warning: enabling "trust" authentication for local connections
initdb: hint: You can change this by editing pg_hba.conf or using the option -A, or --auth-local and --auth-host, the next time you run initdb.
--- Значения relminmxid и xmax сразу после pg_upgrade ---
relname | relminmxid
---------+------------
mx_t    | 4294967296
(1 row)

id |    xmax    
----+------------
1 | 4294967292
(1 row)

ERROR:  found multixact 4294967292 from before relminmxid 4294967296
ERROR:  found multixact 4294967292 from before relminmxid 4294967296


Этот вывод на 100% доказывает наличие бага в коде патча pg_upgrade (расширение relminmxid до 64 бит).
Посмотрите на вывод запроса, выполненного сразу после pg_upgrade (ещё до создания новых транзакций на новом кластере):
text
--- Значения relminmxid и xmax сразу после pg_upgrade ---
relname | relminmxid
---------+------------
mx_t    | 4294967296
(1 row)

id |    xmax    
----+------------
1 | 4294967292
(1 row)
Use code with caution.

Что именно пошло не так в коде pg_upgrade

1. В вашем форке (ent-master, задача PGPRO-20249) колонка pg_class.relminmxid (как и datminmxid) была расширена до 64 бит (FullMultiXactId).
2. При конвертации 32-битного relminmxid = 1 из старого кластера (17.6) в 64-битное значение в новом кластере pg_upgrade сравнил 1 с новым 32-битным счётчиком NextMultiXactId = 4294967293:
   • Поскольку 1 < 4294967293, логика расширения эпохи ошибочно решила, что 1 уже перешагнуло через 32-битную границу (wraparound) и относится к эпохе 1, 
     поэтому записала в pg_class.relminmxid значение 1 * 2^32 + 0 = 4294967296 (вместо 1 в эпохе 0).
   • В то же время самому кортежу xmax = 4294967292 (поскольку 4294967292 <= 4294967293) была присвоена эпоха 0 (4294967292).
3. Итог: сразу после pg_upgrade таблица оказалась в неконсистентном состоянии — её relminmxid (4294967296) стал больше, чем живой xmax (4294967292) внутри неё, из-за чего любая последующая попытка заблокировать строку (FOR SHARE) или выполнить VACUUM FREEZE падает с ERROR: found multixact 4294967292 from before relminmxid 4294967296.
   Этот вывод (SELECT relname, relminmxid + SELECT id, xmax сразу после pg_upgrade) и скрипт repro-20249-relminmxid-2p32.sh можно смело прикреплять в задачу PGPRO-20249 как готовый воспроизводящий кейс для разработчика.
   Нужна ли помощь в обновлении текста отчёта для задачи PGPRO-20249 с добавлением этого точного вывода relminmxid = 4294967296 и xmax = 4294967292?



## https://jira.postgrespro.ru/browse/PGPRO-21823

```text
Отчёт о тестировании исправления pg_resetwal (запрет MultiXactOffset = 0 и автоопределение 1)

1. TAP-тесты `src/bin/pg_resetwal`, `src/bin/pg_upgrade`.
2. Проверка исправления на воспроизведении, обновление с 17.6 
3. Сценарии pg_upgrade 17.6 -> ('origin/21823-ent-master', 'origin/21823-ent-19.1', 'origin/21823-ent-19.0') с активными MultiXact
   - После `pg_upgrade` подтверждён перенос ненулевых счётчиков (как пример - `NextMultiXactId: 646`, `NextMultiOffset: 1335`).
   - Запуск `pg_resetwal -f -O 0` отклоняется с кодом возврата `1` (`pg_resetwal: error: next multitransaction offset (-O) must not be 0`).
   - При повреждении `global/pg_control` и очистке `pg_multixact/offsets/` утилита `pg_resetwal -f` в режиме автоопределения (`GuessControlValues`) корректно выставила начальные значения `NextMultiXactId: 1` и `NextMultiOffset: 1` (вместо невалидного `0`).
   - Последующий старт кластера, создание тестовой БД, генерация новых конкурентных мультитранзакций (`SELECT ... FOR SHARE`) и `VACUUM FREEZE` отработали штатно — без ошибок `MultiXact ... has invalid offset`, падений и срабатываний Assert.
```


## https://jira.postgrespro.ru/browse/PGPRO-20102

```text

 Что сделал фикс в contrib/pg_transfer/:
 - Критическая секция: MarkBufferDirty и работа с VM перенесены внутрь (раньше END_CRIT_SECTION() был до visibilitymap_set — это и был баг из описания задачи).
 - Блокировка VM-буфера: LockBuffer(vmbuffer, BUFFER_LOCK_EXCLUSIVE) с паттерном check→lock→recheck через !VM_ALL_FROZEN.
 - HEAP_XMIN_FROZEN добавлен в t_infomask — раньше кортежи получали xmin=Frozen, но бит фриза терялся.
 - WAL-логирование фриза убрано полностью (решение от 02.12: контриб — «hack», при крае лучше повторить прогон), документировано комментарием в коде; DEBUG1-логирование вынесено из
   крит-секции.
 - Makefile: EXTRA_INSTALL = contrib/pg_visibility; TAP-тест: VACUUM (ANALYZE) вместо (FREEZE, ANALYZE), проверка VM pg_visibility()=(t,t,t), новый шаг восстановления исходного
   тост-oid.

 ⚠️ Нашёл расхождение: ветка 20102-ent-19.1 (5e84f5dffb от 25.11) содержит устаревший вариант фикса — с крит-секцией и локом, но без удаления WAL-логирования, без EXTRA_INSTALL и без
 VM-проверок/restore-oid в TAP. В fixVersions задачи 19.1 не значится — стоит уточнить у команды, нужна ли её актуализация.

 План исследовательских тестов

 Сохранил в ~/sandbox/slonik/20102/20102-exploratory-tests-v1.md, 15 сценариев в 5 группах:
 - A. Базовые (★★★): перенос с тостами — содержимое, VM pg_visibility()=(t,t,t), heap_page_items (xmin=2, HEAP_XMIN_FROZEN), тосты на цели; идемпотентность (повторный вызов, короткий
   путь VM_ALL_FROZEN); restore-oid.
 - B. Состояния туплов (★★★): in-progress/aborted без VACUUM — по коду HeapTupleSatisfiesVacuum не вызывается, aborted попадут в новую базу замороженными (m.orlov это отмечал — стоит
   зафиксировать фактическое поведение); dead tuples → WARNING + повторный прогон; unused items — фриз без VACUUM FREEZE.
 - C. Краш/восстановление (★★★, главный риск — WAL не пишется): kill -9 до и после CHECKPOINT; FPW-поверхность (старые FPW против PageSetLSN-трюка); basebackup; checksums;
   wal_level=logical.
 - D. Конкурентность/прерывание: SELECT во время transfer; параллельные freeze; terminate на середине.
 - E. Стандартные: TAP-тест на обеих ветках, cassert-сборка (нет PANIC — крит-секция теперь шире), DEBUG-логи.

 Могу дальше: прогнать TAP-тест модуля на локальной сборке (у меня в /home/jomikk/issues/14728/ent/ есть собранное ядро) или написать драйвер для сценариев из списка — скажите, с
 чего начать.
```


## https://jira.postgrespro.ru/browse/PGPRO-19782


DEV_PACKAGES=(
# Compilers, linkers, build systems & caching (GCC + Clang/LLVM)
build-essential
gcc
clang
lld
llvm
llvm-dev
# Runtime libraries for ASan / UBSan / MSan / Profile (required for PostgreSQL sanitizer builds)
libclang-rt-dev
ccache
pkg-config
meson
ninja-build
autoconf
automake
autotools-dev
libtool
)

# Определяем кодовое имя релиза (например, noble, jammy, plucky)
CODENAME=$(. /etc/os-release && echo "${VERSION_CODENAME}")

# Создаём временный sources.list с зеркалом Яндекса
TMP_SOURCES=$(mktemp /tmp/yandex-sources.XXXXXX.list)
cat <<EOF > "${TMP_SOURCES}"
deb http://yandex.ru ${CODENAME} main restricted universe multiverse
deb http://yandex.ru ${CODENAME}-updates main restricted universe multiverse
deb http://yandex.ru ${CODENAME}-backports main restricted universe multiverse
deb http://yandex.ru ${CODENAME}-security main restricted universe multiverse
EOF

# Запускаем update и install, указав APT использовать только этот временный файл
sudo apt-get \
-o Dir::Etc::sourcelist="${TMP_SOURCES}" \
-o Dir::Etc::sourceparts="-" \
update

sudo DEBIAN_FRONTEND=noninteractive apt-get \
-o Dir::Etc::sourcelist="${TMP_SOURCES}" \
-o Dir::Etc::sourceparts="-" \
install -y "${DEV_PACKAGES[@]}"

rm -f "${TMP_SOURCES}"





udo DEBIAN_FRONTEND=noninteractive apt-get install -y valgrind clang lld llvm llvm-dev libclang-rt-dev





# Получаем список уникальных базовых URL, которые собирается скачать apt-get
REPO_URLS=$(sudo apt-get --print-uris -y update -dd 2>/dev/null \
| sed -nE "s|^'(https?://[^/']+).*|\1|p" \
| sort -u)

for url in ${REPO_URLS}; do
  echo "[Info] Checking mirror: ${url}"
  if ! curl -fsI --connect-timeout 5 "${url}" >/dev/null 2>&1; then
    echo "Error: Mirror '${url}' is unreachable!" >&2
  fi
done


## https://jira.postgrespro.ru/browse/PGPRO-19494

```bash
{
  {
    source "${ppg}/bash/func-pg.sh"
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    branch='origin/PGPRO-19494-ent-master'
    echo "Ent / branch : ${branch} ... "
    kill-pg
    env-pg ~/issues/20249/ent
    git-pg ${branch}
    # patch-pg ${ppg}/issue/patch/20249-v-fix-1.patch
    # cp -f ~/pgpro/src/bin/pg_upgrade/t/009_multixact_64bit_boundary.pl ${repo}/src/bin/pg_upgrade/t/
    # cp -f ~/sandbox/slonik/20249/009_multixact_64bit_boundary.pl ${repo}/src/bin/pg_upgrade/t/
    install-pg
    # init-pg
    # start-pg
    # gdb --args ${install}/bin/postgres -D ${data} -l ${log}
    # echo "Does it exist - t/009_multixact_64bit_boundary.pl ?"
    # ls -l ${repo}/src/bin/pg_upgrade/t/009_multixact_64bit_boundary.pl
    
    cd ${build} && {
      # ${ppg}/issue/bash/19494-test-main.sh
      # ${ppg}/issue/bash/19494-test-bufmgr-pinned-array-extend.sh
      # ${ppg}/issue/bash/19494-stress-bufmgr-extend.sh
      ${ppg}/issue/bash/19494-repro-buildinht-leak.sh
    }
  }
  coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}
```

Проведённые тестовые сценарии и результаты

№	Сценарий тестирования	Проверяемый аспект	Результат
1. Массовое расширение при заполненном кеше (test-bufmgr-bulk-extend.sh)
Предварительное заполнение shared_buffers грязными страницами (2026 из 2048 буферов dirty), 
последующая пакетная вставка (INSERT ... SELECT на 50 000 строк) в постоянную 
таблицу с принудительным CHECKPOINT и VACUUM FREEZE. 
Работа ExtendBufferedRelShared с BuildInHTRefCountEntry = true при вытеснении грязных victim-буферов; 
целостность данных и чтение через кешированный blockNum. Ошибок, Assert в логах нет.

2. Конкурентное расширение из 8 параллельных воркеров
Одновременная массовая вставка в общую постоянную таблицу из 8 сессий на фоне заполненного буферного пула.
Обработка коллизий в BufTableInsert (existing_id >= 0), корректный возврат лишних victim-буферов при extend_upto.
Все 120 000 строк записаны корректно, сбоев нет.

3. Краевой случай: переполнение PrivateRefCountArray + bulk extension (test-bufmgr-pinned-array-extend.sh)
Удержание 10 открытых курсоров по разным таблицам внутри одной транзакции (занятие всех 8 слотов массива 
и перевод ReservedRefCountSlot = -1) с последующим пакетным расширением таблицы на 40 000 строк при забитом 
грязными страницами кеше и чтением курсоров после расширения.
Выполнение ветки BuildInHTRefCountEntry && ReservedRefCountSlot == -1 (NewHashtablePrivateRefCountEntry); 
сохранность пинов и blockNum у ранее закреплённых буферов.
Аварийных дампов (coredumps) и нарушений Assert не зафиксировано.

## https://jira.postgrespro.ru/browse/PGPRO-21648



```bash
{
  {
    source "${ppg}/bash/func-pg.sh"
  }
  {
    killall postgres
  }
  {
    ccache --clear --zero-stats
    wait
    ccache -s
  }
  {
    branch='origin/21648-ent-master'
    echo "Ent / branch : ${branch} ... "
    kill-pg
    env-pg ~/issues/21648/ent
    git-pg ${branch}
    # patch-pg ${ppg}/issue/patch/20249-v-fix-1.patch
    # cp -f ~/pgpro/src/bin/pg_upgrade/t/009_multixact_64bit_boundary.pl ${repo}/src/bin/pg_upgrade/t/
    # cp -f ~/sandbox/slonik/20249/009_multixact_64bit_boundary.pl ${repo}/src/bin/pg_upgrade/t/
    install-pg
    init-pg
    start-pg
    # gdb --args ${install}/bin/postgres -D ${data} -l ${log}
    # echo "Does it exist - t/009_multixact_64bit_boundary.pl ?"
    # ls -l ${repo}/src/bin/pg_upgrade/t/009_multixact_64bit_boundary.pl
    
    cd ${build} && {
      make -sj$(nproc) -C contrib/pgpro_gbtree check
      make -sj$(nproc) -C contrib/pgpro_gbtree installcheck
      # ${ppg}/issue/bash/19494-test-main.sh
      # ${ppg}/issue/bash/19494-test-bufmgr-pinned-array-extend.sh
      # ${ppg}/issue/bash/19494-stress-bufmgr-extend.sh
      # ${ppg}/issue/bash/19494-repro-buildinht-leak.sh
    }
  }
  coredumpctl --no-pager --since="125 minutes ago"
  cd ${home}
}
```






## VM #1 - packer@x.x.x.x

```bash
{
  {
    files=(
      "${ppg}/bash/func-pg.sh"
      "${ppg}/bash/vds-deb-packages.sh"
      "${ppg}/issue/bash/19782-main-redefinition-v1.sh"
    );
  }
  
  {
    vm='packer@10.5.51.11'
    pass='packer'
  
    for file in "${files[@]}"; do
      echo "Upload : ${file} to VM ${vm}"
      sshpass -p ${pass} scp ${file} ${vm}:~/upload
    
      file_vm="${file##*/}"
      if [ "${file_vm##*.}" = "sh" ]; then
        sshpass -p ${pass} ssh -T ${vm} "chmod +x ~/upload/${file_vm}"
      fi
    done
    sshpass -p ${pass} ssh -T ${vm} "ls -la ~/upload;"
  }
}
```

```bash
{
  {
    files=(
      "${ppg}/bash/func-pg.sh"
      "${ppg}/bash/vds-info.sh"
      "${ppg}/bash/vds-deb-adduser.sh"
      "${ppg}/bash/vds-deb-packages.sh"
      "${ppg}/bash/pgpro-test.sh"
      "${HOME}/.ssh/gitlab-vm"
      "${ppg}/issue/bash/19782-main-redefinition-v1.sh"
      # "${HOME}/Downloads/vim-plug-0.15.0.zip"
    );
  }
  
  {
    vm='testPRO@10.10.15.237'
    # pass='packer'
    key="${HOME}/.ssh/id-ed25519-jomikk-vds"
  
    for file in "${files[@]}"; do
      echo "Upload : ${file} to VM ${vm}"
      # sshpass -p ${pass} scp ${file} ${vm}:~/upload
      scp -i ${key} ${file} ${vm}:~/upload
    
      file_vm="${file##*/}"
      if [ "${file_vm##*.}" = "sh" ]; then
        # sshpass -p ${pass} ssh -T ${vm} "chmod +x ~/upload/${file_vm}"
        ssh -i ${key} -T ${vm} "chmod +x ~/upload/${file_vm}"
      fi
    done
    # sshpass -p ${pass} ssh -T ${vm} "ls -la ~/upload;"
    ssh -i ${key} -T ${vm} "ls -la ~/upload;"
  }
}
```

```bash
# VM, https://one.d.postgrespro.ru/
sshpass -p 'packer' ssh packer@10.10.15.237
ssh -i ~/.ssh/id-ed25519-jomikk-vds testPRO@10.10.15.237
```

```bash
# Баннер SSH и версия ОС (самый информативный способ)
# Утилита ssh-keyscan запросит у сервера публичные ключи хоста и строку приветствия (баннер), 
# по которой, часто видна точная версия ОС:
ssh-keyscan -T 3 10.10.15.237 2>/dev/null
```

```bash
# VM, assusnode5, 631 (jomikk-clone-1014)
sshpass -p 'packer' ssh packer@10.5.51.11
```

```bash
{
  cd ~
  git clone https://github.com/jomikk/vds-bootstrap.git
  cd vds-bootstrap && {
  
    vds='jomikk@188.130.231.100'
    tar -czf - --exclude='.git' ./*.sh ./README.md 2>/dev/null \
    | ssh -T "${vds}" 'tar -xzf - -C ~ && chmod +x ~/*.sh && ls -l ~'
#    scp ./* ${vds}:~
#    ssh -T ${vds} "chmod +x ~/*.sh;ls -l ~;"
  }
}
```

ssh root@10.5.60.116
ssh packer@10.10.15.237

```bash
# [12:43:26.471] jomikk@fedora:postgrespro.ru$ ff=/home/packer/issues/14728/ent/build/install/data/postgresql.log
# [12:44:12.913] jomikk@fedora:postgrespro.ru$ scp packer@10.5.51.11:$ff ~/

{
  {
    files=(
      "/home/packer/issues/14728/ent/build/install/data/postgresql.log"
    ); 
  }
  
  {
    vm='packer@10.5.51.11'
    pass='packer'
  
    for file in "${files[@]}"; do
      echo "Upload : ${file} to VM ${vm}"
      sshpass -p ${pass} scp ${vm}:${file} "${ppg}/issue/upload/21909"
    
      file_local="${file##*/}"
      sshpass -p ${pass} ssh -T ${vm} "ls -l ${ppg}/issue/upload/21909/${file_local}"
    done
  }
}
```

```bash
# Погоняем тест на ВМ
sshpass -p 'packer' ssh packer@10.5.56.57
```
```bash
# Погоняем тест на ВМ
# assusnode5, 631 (jomikk-clone-1014)
sshpass -p 'packer' ssh packer@10.5.51.11
```
```bash
# Список сессий
tmux ls
# Новая сессия:
tmux new-session -d -s jmk
tmux new-session -s jmk

# Подключится к сессии:
tmux attach -t <имя>
tmux a -t <имя>
```
```bash
# Отключиться  от сессии ( [ctrl] + [b],[d] ):
tmux detach
```

assusnode5
631 (jomikk-clone-1014)



```text
## График выпуска релизов PostgresPro 2026Q4 + Major

Ключевые даты 2026Q4:

▪️ 17.11.2026 — Stop merge Std

▪️ 20.11.2026 — PostgreSQL Win 14-18

▪️ 25.11.2026 — Std 14.25.1
▪️ 26.11.2026 — Std 15.20.1
▪️ 27.11.2026 — Std 16.16.1
▪️ 01.12.2026 — Std 17.12.1
▪️ 03.12.2026 — Std 18.7.1
▪️ 08.12.2026 — Std cert

▪️ 03.12.2026 — Stop merge Ent

▪️ 07.12.2026 — Ent 14.25.1
▪️ 08.12.2026 — Ent 15.20.1
▪️ 09.12.2026 — Ent 16.16.1
▪️ 11.12.2026 — Ent 17.12.1
▪️ 15.12.2026 — Ent 18.7.1
▪️ 18.12.2026 — Ent cert

▪️ 16.12.2026 — 17.12.1 Ent-for-1C
▪️ 17.12.2026 — 18.7.1 Ent-for-1C

▪️ 18.12.2026 — 17.12.1 Std Trial 
▪️ 21.12.2026 — 18.7.1 Std Trial 
▪️ 22.12.2026 — 17.12.1 Ent Trial 
▪️ 23.12.2026 — 18.7.1 Ent Trial 
▪️ 24.12.2026 — 17.12.1 Ent-for-1C Trial 
▪️ 25.12.2026 — 18.7.1 Ent-for-1C Trial 
▪️ 12.01.2027 — 17.12.1 Std CERT Trial 
▪️ 13.01.2027 — 18.7.1 Std CERT Trial 
▪️ 14.01.2027 — 17.12.1 Ent CERT Trial 
▪️ 15.01.2027 — 18.7.1 Ent CERT Trial 

▪️ 10.12.2026 — Sdm 14.25.1
▪️ 23.12.2026 — Sdm 18.7.1
▪️ 15.01.2027 — Sdm cert

▪️ 26.01.2027 — PostgreSQL-for-1С 14-18

Ключевые даты Major:

▪️ 27.11.2026 — PostgreSQL 19.0 Win
▪️ 03.12.2026 — Stop merge 19.0.1
▪️ 19.01.2027 — 19.0.1 Core 
▪️ 20.01.2027 — 19.0.1 Ent/Std/Ent-for-1C/Trials
▪️ 10.02.2027 — PostgreSQL-for-1С  19.0


Общий график выпуска релизов 2026Q4 + Major можно найти здесь — https://confluence.postgrespro.ru/x/J7qwFg

```



