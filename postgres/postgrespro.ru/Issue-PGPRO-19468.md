

```bash
source ${notes}/bash/func-pg.sh
{
  export repo=~/issue/19468/ent;
  export branch=origin/ent-master;
}
env-pg ${repo}
stop-pg
git-pg ${branch}
cd ${repo}
git-info 445
cd ${home}
```


```bash
source ${notes}/bash/func-pg.sh
# killall postgres
# kill-pg 5432

{
  export repo=~/issue/19468/ent;
  # export branch=origin/ent-master;
  # export branch=97f606d326c4a5c9f95457e50a3aab6e5e74e0ea;  

  export branch=origin/19468-ent-master;
  export script=${notes}/bash/19468-v4-test2_pkey.sh;
}

env-pg ${repo}; stop-pg;
stop-pg;
git-pg ${branch}
install-pg 5432

init-pg

#  echo "Options - postgresql.conf"
#  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
#  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}
#  sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${conf}
#  sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${conf}
#    
#  sed -n '/^log_min_messages/{=;p}' ${conf}
#  sed -n '/^log_min_error_statement/{=;p}' ${conf}
#  sed -n '/^log_min_duration_statement/{=;p}' ${conf}
#  sed -n '/^log_min_duration_sample/{=;p}' ${conf}

start-pg

{
  chmod +x ${script}
  ${script}
}

cd ${home}
coredumpctl --no-pager --since="2 minutes ago"
```



```bash
# sudo -u postgres - переключиться на пользователя postgres
# Проверить, можно ли установить брекпоинт на бинарный файл с отладочными символами.
# -batch (неинтерактивный режим)
gdb -batch \
    -ex "file /home/jomikk/issue/19468/ent/build/contrib/amcheck/amcheck.so" \
    -ex "directory /home/jomikk/issue/19468/ent/contrib/amcheck" \
    -ex "break verify_nbtree.c:2809" \
    -ex "quit"
    
gdb -batch \
    -ex "file /home/jomikk/issue/19468/ent/build/install/lib/postgresql/amcheck.so" \
    -ex "directory /home/jomikk/issue/19468/ent/contrib/amcheck" \
    -ex "break verify_nbtree.c:2809" \
    -ex "quit"
```

```bash
gdb ${repo} amcheck_core.dump

```


```bash
#!/usr/bin/env bash
set -euo pipefail

# target="atx_reindex_probe_k_idx"
target="atx_reindex_probe_pkey"

psql=("${install}/bin/psql" -X -v ON_ERROR_STOP=1 -d postgres)

run_amcheck_or_stop() {
  echo "amcheck $1: select bt_index_check('${target}', true)"
  set +e

  # Test 1
    ${psql[@]} -c "select pg_sleep(10); select bt_index_check('${target}'::regclass, true);"
    local rc=$?
    set -e
    if [[ "$rc" -ne 0 ]]; then
      echo "AMCHECK FAILED during $1."
      touch /tmp/stop
      sleep 1
      rm /tmp/stop /tmp/err
      exit 1
    fi
  # ---------------------------------------------------------------------------

  # Test 2
  # PGAPPNAME="test1234" \
  # ${psql[@]} -c "select pg_sleep(10); select bt_index_check('${target}'::regclass, true);" &
  # 
  # PSQL_PID=$!
  # echo "psql PID: $PSQL_PID"
  # 
  # # Ждём, пока бэкенд создастся
  # sleep 2
  # 
  # # Находим PID бэкенда по application_name
  # BACKEND_PID=$(${psql[@]} -t -c "
  #   SELECT pid FROM pg_stat_activity WHERE application_name = 'test1234' AND pid <> pg_backend_pid();
  # " | xargs)
  # 
  # echo "Backend PID: $BACKEND_PID"
  # 
  # timeout --foreground --kill-after=5 15 \
  #   gdb -p "$BACKEND_PID" \
  #       # Отключает все confirm-вопросы 
  #       -ex "set confirm off" \
  #       # Просто добавляет символы из amcheck.so к уже загруженным
  #       -ex "add-symbol-file ${install}/lib/postgresql/amcheck.so" \
  #       # directory — команда GDB, которая добавляет путь в список поиска исходных файлов.
  #       -ex "directory ${repo}/contrib/amcheck" \
  #       # Установили брекпоинт в ожидаемое место
  #       -ex "break verify_nbtree.c:2809" \
  #       # Продолжаем, пока не остановимся на брекпоинте (тут попали там где возникает ошибка)
  #       -ex "continue" \
  #       # Делаем кордамп
  #       -ex "gcore ${repo}/../amcheck_core.dump" \
  #       -ex "thread apply all bt full" \
  #       -ex "quit || echo 'GDB exit by timeout...'"
  # 
  # wait $PSQL_PID
  # PSQL_EXIT_CODE=$?
  # 
  # set -e
  # if [[ $PSQL_EXIT_CODE -ne 0 ]]; then
  #   echo "AMCHECK FAILED during $1."
  #   touch /tmp/stop
  #   sleep 1
  #   rm /tmp/stop
  #   exit 1
  # fi
  # ---------------------------------------------------------------------------

}

echo "Preparing schema."
${psql[@]} <<'SQL'
create extension if not exists amcheck;

drop table if exists atx_reindex_probe cascade;
create table atx_reindex_probe (i serial primary key, k integer);
create index atx_reindex_probe_k_idx on atx_reindex_probe(k);

create or replace function atx_probe_insert()
    returns void
    language plpgsql
as $$
begin
    begin autonomous
      insert into atx_reindex_probe(k) values (1);
    end;
end;
$$;
SQL

(
 while true; do
   # Increasing the pause slows down the fall
   ${psql[@]} -c "select atx_probe_insert(); -- select pg_sleep(500/1000.0);";
   test -f /tmp/stop && exit 0;
 done;
) &>/dev/null &

for item in $(seq 1 1000); do
  run_amcheck_or_stop "before_reindex_${item}"
    echo "Item ${item}:"
    ${psql[@]} -c "reindex index concurrently ${target};"
  run_amcheck_or_stop "after_reindex_${item}"
done

echo "No error after all REINDEX runs. Stopping writers."
touch /tmp/stop
sleep 1
rm /tmp/stop
exit 0

```


```text
Временная шкала для 
$ timeout --foreground --kill-after=5 15 \
    gdb -p "$BACKEND_PID" ...

t=0    → Запуск gdb
t=15   → Основной таймаут истёк → timeout посылает SIGTERM gdb
t=15-20 → GDB имеет 5 секунд на корректное завершение (SIGTERM)
t=20   → --kill-after=5 истёк → timeout посылает SIGKILL (безусловное убийство)
```






