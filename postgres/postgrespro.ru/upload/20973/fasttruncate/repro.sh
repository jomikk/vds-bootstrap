#!/bin/bash
sudo rm -r /var/log/journal/*/*
sudo rm -rf /var/lib/systemd/coredump/*

for i in `seq 1000`;do

pg_ctl  -D /home/test/data18 -l /home/test/data18/logfile stop -m immediate || true
#sudo pkill -9 -f postgres
sudo rm -rf /home/test/data18 || true
initdb -D /home/test/data18
cat >> /home/test/data18/postgresql.auto.conf <<'EOF'
shared_preload_libraries = 'online_analyze'

lock_timeout = '5s'
EOF
pg_ctl -D /home/test/data18 -l /home/test/data18/logfile start

psql -d postgres -c "CREATE EXTENSION online_analyze;"

for i in `seq 1`;do  LD_LIBRARY_PATH=/home/test/pg18/lib  ~/pgreplay/pgreplay logfile;if coredumpctl;then break;fi;done

sleep 5
if coredumpctl;then break;fi
done

sleep 5
sudo coredumpctl
if coredumpctl && grep -rq "Failed process was running: SELECT fasttruncate('temp1');" ~/data18/logfile; then
 echo "coredump found"
 exit 0
else
 exit 1
fi
