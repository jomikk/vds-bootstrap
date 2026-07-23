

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


## ...





















