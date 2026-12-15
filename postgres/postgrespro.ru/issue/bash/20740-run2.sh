# sudo -u postgres pgbench -i -h dprs-biha-951-11 -U postgres pgbench
#!/usr/bin/env bash

HOSTS="ivan-tst-1,ivan-tst-2,ivan-tst-3"
LOG_FILE="./pgbench-test.log"

if [[ "$1" != "SKIP" ]]; then
	$OLD_BIN/psql -h ivan-tst-1 -qtAXc "CREATE DATABASE pgbench"
	$OLD_BIN/pgbench -h ivan-tst-1 --initialize --scale 50 pgbench
fi;

# При каждом запуске создать/очистить лог
: > "$LOG_FILE"

# Вывод одновременно на экран и в файл
exec > >(tee -a "$LOG_FILE") 2>&1

echo "$(date -Is) test started"

while true; do

    $OLD_BIN/pgbench "host=${HOSTS} port=5432 user=postgres dbname=pgbench \
             target_session_attrs=read-write connect_timeout=3" \
             -c 250 -j 32 -T 630 -P 1 --verbose-errors

    echo "$(date -Is) next try"
    sleep 1

done
