

```bash
# Сценарий воспроизведения на RED OS 8
# ----------------------------------------------------------------------------------------------------------------------
# Подключение к ферме #5 виртуальных машин (для создания ВМ и обратного туннеля (reverse tunnel)).
#   - Синтаксис команды использует псевдоним, результат настроек **~/.ssh/config**  
ssh tstfrm5
# --> [$ ... ]

cd /pgpro/i.mikhaylovskiy/pg-tests

# Создание ВМ на ферме (однократно)
./testrun.py --target redos-8 --vm_prefix=jomikk --vm_ram 8092 --keep

# Просмотр доступных ВМ с указанным префиксом
vl | grep jomikk

# Создадим обратный тоннель (reverse tunnel) от ВМ с фермы во внутреннюю сеть для подключения с внешних PC (хостов)
#   - Аутентификация по паролю без ключа: 
#     (User, Pass) = (test,TestPass1), 
#   - Общедоступное имя сервера фермы на котором создали туннель: 
#     tstfrm5.l.postgrespro.ru
#   - На рабочем ноутбуке (хосте) или в приложении (например dbeaver) доступ к ВМ по ssh: 
#     ssh -p 25068 test@tstfrm5.l.postgrespro.ru
ssh -Nf -L 0.0.0.0:25068:127.0.0.1:22 test@192.168.122.212

# Закрыть туннель:
ps aux | grep [2]506[89]
kill -9 <pid найденного тоннеля>

# Подключаемся к созданной ВМ.
# - При подключении будут выведены параметры и расход ресурсов ВМ, включая ip адрес
vssh jomikk--redos-8-118
# --> [ --> [$ ... ip : 192.168.122.212] ]

sudo systemctl status systemd-coredump.socket
# [output]
# systemd-coredump.socket - Process Core Dump Socket
#     Loaded: loaded (/usr/lib/systemd/system/systemd-coredump.socket; static)
#     Active: active (listening) since Thu 2026-01-22 14:18:52 MSK; 5min ago
#       Docs: man:systemd-coredump(8)
#     Listen: /run/systemd/coredump (SequentialPacket)
#   Accepted: 0; Connected: 0;
#     CGroup: /system.slice/systemd-coredump.socket
# Это означает, что systemd-coredump работает правильно, но корка не выводилась  
# 1. Проверим сокет
echo "Сокет активен: $(systemctl is-active systemd-coredump.socket)"
# 2. Проверим настройки ядра
echo "Core pattern: $(cat /proc/sys/kernel/core_pattern)"
# 3. Проверим ulimit
echo "Ulimit core: $(ulimit -c)"
# 4. Создадим и запустим тест
cd /tmp && cat > test.c <<'EOF' && gcc -g -o test test.c && ./test
int main(){int*p=0;return*p;}
EOF
# 5. Проверим результат
echo "Core dump создан: $(coredumpctl list test 2>/dev/null | wc -l)"
# None ...     
# Быстрое решение
# 1. Исправляем core_pattern
sudo sysctl -w kernel.core_pattern="|/usr/lib/systemd/systemd-coredump %P %u %g %s %t %c %h"
# 2. Делаем постоянным
echo "kernel.core_pattern=|/usr/lib/systemd/systemd-coredump %P %u %g %s %t %c %h" | sudo tee /etc/sysctl.d/99-coredump.conf
# 3. Тестируем
cd /tmp
cat > test.c <<'EOF' && gcc -g -o test test.c && ./test
int main(){int*p=0;return*p;}
EOF
# 4. Проверяем
coredumpctl list test 
#  TIME                         PID  UID  GID SIG     COREFILE EXE        SIZE
#  Thu 2026-01-22 14:35:07 MSK 1308 1000 1000 SIGSEGV present  /tmp/test 16.2K
#  Ok.
   
```



```bash
# Установка необходимых пакетов на RED OS для сборки Postgres
sudo dnf install git flex bison -y
# чтобы не использовать флаг --without-zlib, установим необходимую библиотеку
sudo dnf install zlib zlib-devel -y
# чтобы не использовать флаг --without-readlinec, установим необходимую библиотеку
sudo dnf install readline-devel -y
# чтобы не использовать флаг --without-icu, установим необходимую библиотеку (на RED OS установлен в ВМ)
sudo dnf install libicu libicu-devel -y

sudo dnf install perl-FindBin -y

sudo dnf install perl-CPAN -y
sudo cpan install File::Compare

# Для использования ts (из пакета moreutils)
sudo dnf install moreutils -y

sudo dnf reinstall tmux ncurses ncurses-devel -y
# try update if output by launch : tmux: symbol lookup error: tmux: undefined symbol: tiparm_s
sudo dnf update
```


Clone source code from repo gitlab:
```bash
cd && (test -d pgpro || mkdir pgpro) && cd pgpro && pwd
# output:
# /home/test/pgpro

# по учетным данным как от jira до перехода на FreeIPA
git clone https://git.postgrespro.ru/pgpro-dev/postgrespro.git .
# output:
# Клонирование в «.»...
# Username for 'https://git.postgrespro.ru': i.mikhaylovskiy
# Password for 'https://i.mikhaylovskiy@git.postgrespro.ru': 
# --snip--

git checkout origin/ent-16

echo -e "\033[92m repo : $(git remote -v) \033[0m"
echo -e "\033[92m commit : $(git rev-parse HEAD) \033[0m"
    
git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
# d5acc515ea0bbad5086978a641b41f7ba1087cbb
#   --> commit date: 2026-01-19 17:42:14 +0300, author date: 2026-01-19 17:42:14 +0300
#   --> Marina Polyakova: Merge remote-tracking branch 'origin/16529-std-16' into 16529-ent-16
#
# 17845de67ebc21109f24d88478e1cfcd10d21ed3
#   --> commit date: 2026-01-19 17:42:03 +0300, author date: 2026-01-19 17:42:03 +0300
#   --> Marina Polyakova: Merge remote-tracking branch 'origin/16529-1c-16' into 16529-std-16
#
# fc57b9263e14a966700c8c771e1ed8cf95efe9dd
#   --> commit date: 2026-01-19 17:41:45 +0300, author date: 2026-01-19 17:41:45 +0300
#   --> Marina Polyakova: Merge remote-tracking branch 'origin/1c-16.12' into 16529-1c-16
#
# 070bebf052c53c7c3fc5d3bbea05e3bc45d0a5a3
#   --> commit date: 2026-01-16 14:15:02 +0300, author date: 2026-01-16 10:18:54 +0300
#   --> e.marchenko: [DOC][PGPRO-16131] Add minor fixes to auto-dump.sgml
#
# db43f9d521a2fd9c2fca9f773fe5f3540fcfe450
#   --> commit date: 2026-01-15 20:51:58 +0300, author date: 2026-01-15 20:51:58 +0300
#   --> Marina Polyakova: Merge remote-tracking branch 'origin/PGPRO-14343-ent-16' into 16529-ent-16

cd && cd pgpro && (
  echo $(nproc)
)
```


```bash
# Подключится к ВМ с ПГ
sshpass -p 'TestPass1' ssh -p 25068 test@tstfrm5.l.postgrespro.ru
```

```bash
# Отправить файл с PC на ВМ с ПГ
for f in 'force_rehash.patch' 'parallel_schedule'; do
  sshpass -p 'TestPass1' scp -P 25068 ~/task/16751/patch/${f} test@tstfrm5.l.postgrespro.ru:~/
done
```

```bash
# Отправить файл с ВМ с ПГ на PC
sshpass -p 'TestPass1' scp -P 25068 test@tstfrm5.l.postgrespro.ru:~/pgpro/install/data/postgresql.logfile ~/task/16751/upload/
```
```bash
# Отправить файл с ВМ с ПГ на PC
sshpass -p 'TestPass1' scp -P 25068 test@tstfrm5.l.postgrespro.ru:~/027_stream_regress_primary_err_r1.log ~/Downloads/
```

```bash
# Отправить файл с ВМ с ПГ на PC
sshpass -p 'TestPass1' scp -r -P 25068 test@tstfrm5.l.postgrespro.ru:~/pgpro/src/test/recovery ~/task/16751/upload/
```

```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ps aux | grep bin/[p]ostgres
```


```bash
# Сборка, установка, запуск инстанса ПГ с патчем force_rehash.patch.
export task=~/task/16751/
export patch=~/force_rehash.patch
export upstream=origin/PGPRO-16751-ent-18

mkdir -p ${task}
cd ${task} && (
 
  pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p') && [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.5432") || echo "[None] <pid> by socket .s.PGSQL.5432"
           
  test -d pgpro || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git pgpro
  
cd && cd pgpro && (
  git clean -dfxq
  git reset --hard
  git checkout ${upstream}
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  git apply --check ${patch} \
      && (git apply ${patch} && echo -e "\033[32m[Ok] git apply patch:\033[0m${patch}" ) \
      || echo -e "\033[31m[No] git apply patch:\033[0m${patch}"
  echo "configure ... "
  CFLAGS="-std=gnu17 -O0 -Wall" ./configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
  echo "install-world-bin ..."
  make -sj$(nproc) install-world-bin
  cd install && (
    echo "pwd : $(pwd)"
    ./bin/initdb -D ./data -k --no-locale
    echo 'postgresql.conf ...'
    export CONF=./data/postgresql.conf
    sed -i "s/^#\?listen_addresses = .*$/log_min_duration_sample = '*'/" ${CONF}
    sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug2/" ${CONF}
    sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug2/" ${CONF}
    sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${CONF}
    sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${CONF}
    sed -n '/^#\?listen_addresses/{=;p}' ${CONF}    
    sed -n '/^log_min_messages/{=;p}' ${CONF}
    sed -n '/^log_min_error_statement/{=;p}' ${CONF}
    sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
    sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
       
#    echo 'pg_hba.conf ...'
#    export CONF=./data/pg_hba.conf
#    sed -i "s/^host\s*all\s*all\s*127.0.0.1\/32.*/host  all  all  0.0.0.0\/0   md5/" ${CONF}
#    sed -n '/^host\s*all\s*all\s*/{=;p}' ${CONF}
        
    ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
    ./bin/psql --pset=pager=off -d 'postgres'  -c "select version();select * from pg_available_extensions where name like '%fdw';"
    # ./bin/pg_ctl stop -D ./data
  )
  # cd ..
  #  make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl 2>&1
  #  make -s -C src/test/recovery installcheck 2>&1 | ts '[%Y-%m-%d %H:%M:%S]'
)
)
cd -
```

```bash
# Упрощение для Jira.
# ----------------------------------------------------------------------------------------------------------------------
# Сборка, установка, запуск инстанса ПГ с патчем force_rehash.patch.
cd ~/pgpro && (
  git clean -dfxq
  git reset --hard
  git checkout origin/ent-16 # 1572
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  # export PATCH=~/force_rehash.patch
  export PATCH=~/force_rehash_2.patch
  git apply --check ${PATCH} \
      && (
           git apply ${PATCH} && echo -e "\033[32m[Ok] git apply patch:\033[0m${PATCH}"
           echo "configure ... "
           CFLAGS="-std=gnu17 -O0 -Wall" ./configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
           echo "install-world-bin ..."
           make -sj$(nproc) install-world-bin
#           cp -f ~/parallel_schedule src/test/regress/
           cd install && (
             echo "pwd : $(pwd)"
             ./bin/initdb -D ./data -k --no-locale
             
#             echo 'postgresql.conf ...'
#             export CONF=./data/postgresql.conf
#             sed -i "s/^#\?listen_addresses = .*$/log_min_duration_sample = '*'/" ${CONF}
#             sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug2/" ${CONF}
#             sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug2/" ${CONF}
#             sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${CONF}
#             sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${CONF}
#             sed -n '/^#\?listen_addresses/{=;p}' ${CONF}    
#             sed -n '/^log_min_messages/{=;p}' ${CONF}
#             sed -n '/^log_min_error_statement/{=;p}' ${CONF}
#             sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
#             sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
#                   
#             echo 'pg_hba.conf ...'
#             export CONF=./data/pg_hba.conf
#             sed -i "s/^host\s*all\s*all\s*127.0.0.1\/32.*/host  all  all  0.0.0.0\/0   md5/" ${CONF}
#             sed -n '/^host\s*all\s*all\s*/{=;p}' ${CONF}
             
             ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
             ./bin/psql --pset=pager=off -d 'postgres'  -c "select pg_backend_pid(), version();"
           )
           echo "time to run the test ..."
         ) \
      || echo -e "\033[31m[No] git apply patch:\033[0m${PATCH}"
)
cd -
```
```bash
# Упрощение для Jira.
# ----------------------------------------------------------------------------------------------------------------------
export LOG=~/027_stream_regress/027_stream_regress_primary_err_1.log

cd ~/pgpro && (
  echo "Info - patch:/home/jomikk/force_rehash_2.patch, not add conf, not cp shed" >> ${LOG}
  counter=1
  while true; do 
    echo "$(date '+[%Y-%m-%d %H:%M:%S]') Test, item: ${counter}"
    make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl 2>&1 ; result=$?
#    test $result -eq 0 \
#      || (grep 'Failed process was running:' src/test/recovery/tmp_check/log/027_stream_regress_primary.log)
    {
      test $result -eq 0 \
        && echo "Ok : $(date), item : ${counter}" \
        || echo "Error : --------------------------------------- : $(date), item : ${counter}"
    } >> ${LOG}
    test $result -eq 0 || (
      {
        grep   'Failed process was running:' src/test/recovery/tmp_check/log/027_stream_regress_primary.log;
        sed -n '/^not ok [0-9][0-9]*/{p;q;}' src/test/recovery/tmp_check/regression.out;
        echo "----- : ---------------------------------------";
      } >> ${LOG}
    )
    ((counter++))
  done
)
```


```bash
# on RED OS

tmux ls
tmux new-session -s test
# detach: [Ctrl+b],[d]
tmux attach -t test

ss -xlp | grep .s.PGSQL.

# Последний выданный PID (Linux 4.3+)
cat /proc/sys/kernel/ns_last_pid

git fetch --all

# Упрощение для Jira.
# ----------------------------------------------------------------------------------------------------------------------
# Сборка, установка, запуск инстанса ПГ с патчем force_rehash.patch.
export PATCH=~/force_rehash.patch
export CHECK=origin/PGPRO-16751-ent-17
# the commit before fix on origin/PGPRO-16751-ent-16
# export CHECK=d5acc515ea0bbad5086978a641b41f7ba1087cbb

cd ~/pgpro && (
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout ${CHECK} 
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  git apply --check ${PATCH} \
      && (
           git apply ${PATCH}
           CFLAGS="-std=gnu17 -O0 -Wall" ./configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
           make -sj$(nproc) install-world-bin
           cd install && (
             ./bin/initdb -D ./data -k --no-locale
             ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
             ./bin/psql --pset=pager=off -d 'postgres'  -c "select pg_backend_pid(), version();"
           )
           echo "Time to run the test."
         ) \
      || echo -e "[Err] git apply patch ${PATCH}"
)
cd -

# ----------------------------------------------------------------------------------------------------------------------
# Сборка, установка, запуск инстанса ПГ с патчем force_rehash.patch.
export PATCH=~/force_rehash.patch
export CHECK=origin/PGPRO-16751-ent-master

cd ~/pgpro && (
  # git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout ${CHECK} 
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  git apply --check ${PATCH} \
      && (
           git apply ${PATCH} && echo -e "\033[32m[Ok] git apply patch:\033[0m${PATCH}"
           echo "configure ... "
           CFLAGS="-std=gnu17 -O0 -Wall" ./configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
           echo "install-world-bin ..."
           make -sj$(nproc) install-world-bin
           cd install && (
             echo "install : $(pwd)"
             ./bin/initdb -D ./data -k --no-locale
             ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
             ./bin/psql --pset=pager=off -d 'postgres'  -c "select pg_backend_pid(), version();"
           )
           echo -e "\033[32mTime to run the test.\033[0m"
         ) \
      || echo -e "\033[31m[Err] git apply patch:\033[0m${PATCH}"
)
cd -

# Упрощение для Jira.
# ----------------------------------------------------------------------------------------------------------------------
export LOG=~/027_stream_regress_primary_err_ee19_2.log

cd ~/pgpro && (
  echo "Info - PGPRO-16751-ent-18, fix, patch force_rehash.patch" >> ${LOG}
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso >> ${LOG}
  echo "----- :";
  counter=1
  while true; do 
    echo "$(date '+[%Y-%m-%d %H:%M:%S]') Test, item: ${counter}"
    make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl 2>&1 ; result=$?
    # Попробовать такой запуск: регрессионный тест
    make -C src/test/regress installcheck FILE=btree_index 2>&1 ; result=$?
    {
      test $result -eq 0 \
        && echo "Ok : $(date), item : ${counter}" \
        || echo "Error : --------------------------------------- : $(date), item : ${counter}"
    } >> ${LOG}
    test $result -eq 0 || (
      {
        grep   'Failed process was running:' src/test/recovery/tmp_check/log/027_stream_regress_primary.log;
        sed -n '/^not ok [0-9][0-9]*/{p;q;}' src/test/recovery/tmp_check/regression.out;
        echo "----- : ---------------------------------------";
      } >> ${LOG}
    )
#    test $result -eq 0 || break
    ((counter++))
  done
)
  
  
# Разбираемся с installcheck-parallel 
# ----------------------------------------------------------------------------------------------------------------------
export LOG=~/027_stream_regress_primary_err_r2.log

cd ~/pgpro && (
  echo "Info - src/test/regress installcheck-parallel MAX_CONNECTIONS=20, patch force_rehash.patch, not add conf, not cp shed" >> ${LOG}
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso >> ${LOG}
  echo "----- :";
  counter=1
  while true; do 
    echo "$(date '+[%Y-%m-%d %H:%M:%S]') Test, item: ${counter}"
#    export MAX_CONNECTIONS=2000
    make -s -C src/test/regress installcheck-parallel MAX_CONNECTIONS=20 -f GNUmakefile 2>&1 ; result=$?
    {
      test $result -eq 0 \
        && echo "Ok : $(date), item : ${counter}" \
        || echo "Error : --------------------------------------- : $(date), item : ${counter}"
    } >> ${LOG}
    test $result -eq 0 || (
      {
        grep   'Failed process was running:' install/data/postgresql.logfile;
        sed -n '/^not ok [0-9][0-9]*/{p;q;}' src/test/regress/regression.out;
        echo "----- : ---------------------------------------";
      } >> ${LOG}
    )
    ((counter++))
  done
)  
  

grep 'Failed process was running:' ~/pgpro/install/data/postgresql.logfile

```


```terminaloutput
[test@localhost ~]$ grep   'Failed process was running:' 027_stream_regress_primary_err_r3.log
2026-01-30 08:20:13.414 MSK [181645] DETAIL:  Failed process was running: DROP SCHEMA collate_tests CASCADE;
2026-01-30 08:22:26.032 MSK [184683] DETAIL:  Failed process was running: DROP TABLE ctlt1, ctlt2, ctlt3, ctlt4, ctlt12_storage, ctlt12_comments, ctlt1_inh, ctlt13_inh, ctlt13_like, ctlt_all, ctla, ctlb CASCADE;
2026-01-30 08:49:13.217 MSK [215885] DETAIL:  Failed process was running: DROP SCHEMA collate_tests CASCADE;
2026-01-30 09:01:39.411 MSK [230533] DETAIL:  Failed process was running: DROP SUBSCRIPTION regress_testsub3;
2026-01-30 09:15:23.047 MSK [247061] DETAIL:  Failed process was running: DROP FUNCTION IF EXISTS atx_test_30_two();
2026-01-30 09:39:16.676 MSK [274971] DETAIL:  Failed process was running: DROP TABLE ctlt1, ctlt2, ctlt3, ctlt4, ctlt12_storage, ctlt12_comments, ctlt1_inh, ctlt13_inh, ctlt13_like, ctlt_all, ctla, ctlb CASCADE;
[test@localhost ~]$ 
```

```terminaloutput
[test@localhost ~]$ 
[test@localhost ~]$ grep 'Error' 027_stream_regress_primary_err_ee18.log
Error : --------------------------------------- : Пт 30 янв 2026 19:31:41 MSK, item : 103
Error : --------------------------------------- : Пт 30 янв 2026 22:15:39 MSK, item : 197
Error : --------------------------------------- : Сб 31 янв 2026 21:19:14 MSK, item : 991
Error : --------------------------------------- : Сб 31 янв 2026 23:42:13 MSK, item : 1073
[test@localhost ~]$ grep 'not ok' 027_stream_regress_primary_err_ee18.log
not ok 110   + btree_index                              8822 ms
not ok 110   + btree_index                              9231 ms
not ok 110   + btree_index                              9021 ms
not ok 110   + btree_index                              8963 ms
[test@localhost ~]$
[test@localhost ~]$ coredumpctl list | grep 2026-01-31
[test@localhost ~]$ 
[test@localhost ~]$ 
[test@localhost ~]$ coredumpctl list | grep 2026-01-3
Fri 2026-01-30 08:20:13 MSK  182496 1000 1000 SIGSEGV present  /home/test/pgpro/install/bin/postgres   1.9M
Fri 2026-01-30 08:22:26 MSK  185522 1000 1000 SIGSEGV present  /home/test/pgpro/install/bin/postgres   1.6M
Fri 2026-01-30 08:49:13 MSK  216739 1000 1000 SIGSEGV present  /home/test/pgpro/install/bin/postgres   1.8M
Fri 2026-01-30 09:01:39 MSK  231729 1000 1000 SIGSEGV present  /home/test/pgpro/install/bin/postgres   1.5M
Fri 2026-01-30 09:15:23 MSK  247858 1000 1000 SIGSEGV present  /home/test/pgpro/install/bin/postgres   1.5M
Fri 2026-01-30 09:39:16 MSK  275814 1000 1000 SIGSEGV present  /home/test/pgpro/install/bin/postgres   1.7M
Fri 2026-01-30 09:39:16 MSK  275822 1000 1000 SIGSEGV present  /home/test/pgpro/install/bin/postgres   1.9M
Fri 2026-01-30 09:59:26 MSK  297934 1000 1000 SIGABRT present  /home/test/pgpro/install/bin/postgres 652.0K
[test@localhost ~]$ 
[test@localhost ~]$ 


```


src/test/regress/GNUmakefile


cd ~/pgpro && (
git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
)



```bash
# pgbench -p 5432 -U jomikk -i testdb
cd ~/pgpro/install/ && (

cat > custom_script.sql << EOF
\set schema_id random(1, 1000)
\set table_id random(1, 10000)
\set column_id random(1, 100)
\set index_id random(1, 5000)
\set view_id random(1, 2000)

-- Случайный выбор действия: 1-создание, 2-удаление, 3-изменение
\set action random(1, 3)

-- BEGIN транзакция для создания/удаления объектов
BEGIN;

-- Действие 1: Создание объектов
SELECT CASE WHEN :action = 1 THEN
    -- Создание временной таблицы
    format('CREATE TABLE IF NOT EXISTS temp_table_%s (id serial, data text)', :table_id)::text
WHEN :action = 2 THEN
    -- Удаление таблицы (если существует)
    format('DROP TABLE IF EXISTS temp_table_%s', :table_id)::text
ELSE
    -- Изменение таблицы (добавление столбца)
    format('ALTER TABLE IF EXISTS temp_table_%s ADD COLUMN IF NOT EXISTS col_%s integer', 
           :table_id, :column_id)::text
END AS sql_command
\gset

-- Выполнение сгенерированной команды
:sql_command;

COMMIT;
EOF


  ./bin/pgbench -p 5432 -T 1000 -f custom_script.sql postgres

)

```




```c++
/* src/include/utils/catcache.h
 *		struct catctup:			individual tuple in the cache. (отдельный кортеж в кэше.)
 *		struct catclist:		list of tuples matching a partial key. (список кортежей, соответствующих частичному ключу.)
 *		struct catcache:		information for managing a cache. (информация для управления кэшем.)
 *		struct catcacheheader:	information for managing all the caches. (информация для управления всеми кэшами.)
 */
 
 /* Move all entries from old hash table to new. (Переместить все записи из старой хеш-таблицы в новую.)*/
 
```

```sql

select pg_backend_pid();


create extension if not exists citext;

create table test
(
    id int not null,
    nums bigint not null,
    event citext
);

create index test_idx on test USING btree(id);


```


```bash
# src/test/recovery
# make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl
# надо искать - create table part_default partition
# ----------------------------------------------------------------------------------------------------------------------
cd && cd pgpro && (
  counter=1
  while true; do 
    echo "Test" | ts '[%Y-%m-%d %H:%M:%S]'
    echo "Item: $counter"
    
#    make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl
#             EXTRA_REGRESS_OPTS="--temp-config=./install/data/postgresql.conf --port=5432 --host=localhost --user=jomikk" \
#             2>&1 ; result=$?
    
    make -s -C src/test/recovery installcheck 2>&1 ; result=$?
#    test $result -eq 0 || break
    test $result -eq 0 || echo "$(date), ${counter}" >> ~/027_stream_regress_primary_err
    ((counter++))
  done
  echo "ERROR: src/test/recovery installcheck" > ~/result
)
cd -
```


```bash
# src/test/recovery
# make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl
# надо искать - Failed process was running:, существуют одинаковые падения.
# grep 'Failed process was running:' 027_stream_regress_primary_.log
# for counter in $(seq 1000); do
#   # echo "${counter} : 027_stream_regress_primary_${counter}.log"
#   test -f "027_stream_regress_primary_${counter}.log" || break
#   grep 'Failed process was running:' "027_stream_regress_primary_${counter}.log" && echo -e "by file : ${counter}\n"
# done;
# ----------------------------------------------------------------------------------------------------------------------
cd && cd pgpro && (
  mkdir -p ~/027_stream_regress
  counter=1
  while true; do 
    echo "Test, item: ${counter}" | ts '[%Y-%m-%d %H:%M:%S]'
    # test $counter -eq 2 && sleep 30    
    make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl 2>&1 ; result=$?
    test $result -eq 0 \
      && (echo "Ok : $(date), item : ${counter}" >> ~/027_stream_regress/027_stream_regress_primary_err) \
      || (echo "Er : $(date), item : ${counter}" >> ~/027_stream_regress/027_stream_regress_primary_err)
    cp src/test/recovery/tmp_check/log/027_stream_regress_primary.log ~/027_stream_regress/"027_stream_regress_primary_c${counter}.log"
    cp src/test/recovery/tmp_check/regression.out ~/027_stream_regress/"regression_c${counter}.out"
    grep 'Failed process was running:' ~/027_stream_regress/"027_stream_regress_primary_c${counter}.log"  
    # test $result -eq 0 || break
    ((counter++))
  done
)
cd -
```


```text
2026-01-27 08:27:36.603 MSK [25252] DETAIL:  Failed process was running: select atx_28_update_func();
by file : 7

2026-01-27 08:37:04.348 MSK [40947] DETAIL:  Failed process was running: SELECT subname AS "Name"
by file : 16

2026-01-27 09:11:55.553 MSK [99000] DETAIL:  Failed process was running: DROP ROLE regress_subscription_user;
by file : 49

2026-01-27 09:15:43.278 MSK [106187] DETAIL:  Failed process was running: DROP ROLE regress_subscription_user;
by file : 53

2026-01-27 09:17:21.170 MSK [109836] DETAIL:  Failed process was running: DROP TABLE ctlt1, ctlt2, ctlt3, ctlt4, ctlt12_storage, ctlt12_comments, ctlt1_inh, ctlt13_inh, ctlt13_like, ctlt_all, ctla, ctlb CASCADE;
by file : 55

2026-01-27 09:25:20.762 MSK [124184] DETAIL:  Failed process was running: CREATE SUBSCRIPTION regress_testsub3 CONNECTION 'dbname=regress_doesnotexist' PUBLICATION testpub WITH (slot_name = NONE, connect = false);
by file : 63

2026-01-27 09:41:58.611 MSK [152791] DETAIL:  Failed process was running: DROP TABLE ctlt1, ctlt2, ctlt3, ctlt4, ctlt12_storage, ctlt12_comments, ctlt1_inh, ctlt13_inh, ctlt13_like, ctlt_all, ctla, ctlb CASCADE;
by file : 79

2026-01-27 09:55:10.821 MSK [174995] DETAIL:  Failed process was running: SELECT subname AS "Name"
by file : 91

2026-01-27 10:01:16.374 MSK [185972] DETAIL:  Failed process was running: DROP SUBSCRIPTION regress_testsub3;
by file : 97

2026-01-27 10:04:02.090 MSK [191426] DETAIL:  Failed process was running: DROP TABLE ctlt1, ctlt2, ctlt3, ctlt4, ctlt12_storage, ctlt12_comments, ctlt1_inh, ctlt13_inh, ctlt13_like, ctlt_all, ctla, ctlb CASCADE;
by file : 100

2026-01-27 10:10:01.544 MSK [202119] DETAIL:  Failed process was running: DROP TABLE ctlt1, ctlt2, ctlt3, ctlt4, ctlt12_storage, ctlt12_comments, ctlt1_inh, ctlt13_inh, ctlt13_like, ctlt_all, ctla, ctlb CASCADE;
by file : 106

2026-01-27 10:32:40.845 MSK [241095] DETAIL:  Failed process was running: DROP TABLE ctlt1, ctlt2, ctlt3, ctlt4, ctlt12_storage, ctlt12_comments, ctlt1_inh, ctlt13_inh, ctlt13_like, ctlt_all, ctla, ctlb CASCADE;
by file : 127

2026-01-27 10:33:18.812 MSK [242583] DETAIL:  Failed process was running: DROP TABLE ctlt1, ctlt2, ctlt3, ctlt4, ctlt12_storage, ctlt12_comments, ctlt1_inh, ctlt13_inh, ctlt13_like, ctlt_all, ctla, ctlb CASCADE;
by file : 128

jomikk@fedora:027_stream_regress$ 

```


```bash
# src/test/recovery
# make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl
# ----------------------------------------------------------------------------------------------------------------------
cd && cd pgpro && (
  while true; do 
    echo "Test" | ts '[%Y-%m-%d %H:%M:%S]'
#    ./install/bin/pg_ctl $(test -f ./install/data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./install/data -l ./install/data/postgresql.logfile
#    sleep 1
    ./install/bin/psql --pset=pager=off -d 'postgres'  -c "select pg_backend_pid();
    create extension if not exists citext;

create table events
(
    nrec bigint,
        emoment bigint not null,
        cuser bigint not null,
        cstation bigint not null,
        typeevent integer not null,
        event citext,
        info  bigint
);
insert into events(info,emoment,cuser,cstation,typeevent,event)
select null,
       EXTRACT(EPOCH FROM
               TIMESTAMP '2024-01-01 00:00:00' +
               (random() * INTERVAL '365 days')
       )::bigint as emoment,
       200030004000 +(random() * 1)::bigint + 1 as cuser,
       300040005000 +(random() * 1)::bigint + 1 as cstation,
       (random() * 9)::integer as typeevent,
       CASE (random() * 9)::integer
           WHEN 1 THEN 'FIRST'
           WHEN 2 THEN 'SECOND'
           WHEN 3 THEN 'THIRD'
           WHEN 4 THEN 'FOURTH'
           WHEN 5 THEN 'FIFTH'
           WHEN 6 THEN 'SIXTH'
           WHEN 7 THEN 'SEVENTH'
           WHEN 8 THEN 'EIGHTH'
           WHEN 9 THEN 'NINTH'
           ELSE 'INFO'
       END as event
FROM generate_series(1, 5000)
RETURNING nrec, xmin;"
#    make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl 2>&1 ; result=$?
    test $result -eq 0 || break
  done
)
cd -
```



```bash
# src/test/recovery
# make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl
# ----------------------------------------------------------------------------------------------------------------------
cd && cd pgpro && (
  while true; do 
    echo "Test" | ts '[%Y-%m-%d %H:%M:%S]'
#    ./install/bin/pg_ctl $(test -f ./install/data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./install/data -l ./install/data/postgresql.logfile
#    sleep 1
    ./install/bin/psql --pset=pager=off -d 'postgres'  -c "select pg_backend_pid();
insert into events(info,emoment,cuser,cstation,typeevent,event)
select null,
       EXTRACT(EPOCH FROM
               TIMESTAMP '2024-01-01 00:00:00' +
               (random() * INTERVAL '365 days')
       )::bigint as emoment,
       200030004000 +(random() * 1)::bigint + 1 as cuser,
       300040005000 +(random() * 1)::bigint + 1 as cstation,
       (random() * 9)::integer as typeevent,
       CASE (random() * 9)::integer
           WHEN 1 THEN 'FIRST'
           WHEN 2 THEN 'SECOND'
           WHEN 3 THEN 'THIRD'
           WHEN 4 THEN 'FOURTH'
           WHEN 5 THEN 'FIFTH'
           WHEN 6 THEN 'SIXTH'
           WHEN 7 THEN 'SEVENTH'
           WHEN 8 THEN 'EIGHTH'
           WHEN 9 THEN 'NINTH'
           ELSE 'INFO'
       END as event
FROM generate_series(1, 5)
RETURNING nrec, xmin;"
#    make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl 2>&1 ; result=$?
    test $result -eq 0 || break
  done
)
cd -
```



DROP TABLE IF EXISTS ctlt4, ctlt10, ctlt11, ctlt11a, ctlt12;

```bash
# stop
# ----------------------------------------------------------------------------------------------------------------------
cd && cd pgpro/install/ && (

  pwd
  test -f ./data/postmaster.pid && ./bin/pg_ctl stop -D ./data
)
cd -
```

```bash
# stop
# ----------------------------------------------------------------------------------------------------------------------
cd && cd pgpro/install/ && (

  pwd
  test -f ./data/postmaster.pid || ./bin/pg_ctl start -D ./data
)
cd -
```



```bash
vi install/data/postgresql.logfile
```


#### PC

```bash
# Создаем туннель до туннеля на ферме (соединяем туннель с туннелем)

# Что делает команда:
# - Подключается к серверу tstfrm5.l.postgrespro.ru по SSH (порт 25069)
# - Создает на вашем компьютере локальный порт 1521
# - Весь трафик, отправленный на ваш localhost:1521 на ВМ, будет:
# - - Зашифрован через SSH
# - - Передан на удаленный сервер
# - - Там расшифрован и отправлен на порт 1521 того же самого удаленного сервера
# - 
# Типичное использование:
# На удаленном сервере работает база данных (Oracle, т.к. порт 1521 стандартный для Oracle), которая:
# - Недоступна напрямую из интернета
# - Доступна только с самого сервера (localhost)
# - Теперь вы можете подключиться к ней как будто она работает локально
ps aux | grep [5]4320

ssh -Nf -L 54320:localhost:5432 -p 25068 test@tstfrm5.l.postgrespro.ru
```

```bash
# Когда установлен sshpass, чтобы не вводить пароль
# Требуется повторять команду после перезагрузки хоста.
sshpass -p 'TestPass1' ssh -Nf -L 54320:localhost:5432 -p 25068 test@tstfrm5.l.postgrespro.ru
```

```sql
/*
Настраиваем IDE на порт 54320, ДБ - postgres, Пользователь - test, Пароль - 123456
*/

-- У клиента
-- Postgres Pro (enterprise) 16.9.1 on x86_64-pc-linux-gnu, compiled by gcc (GCC) 12.4.1 20240730 (RED SOFT 12.4.0-1), 64-bit


select version();



select * from pg_available_extensions where name like '%cit%';

/*

galaktika_db=# \d+ galaktika_db.events
                   Table "galaktika_db.events"
   Column   |  Type   | Collation | Nullable | Default | Storage  | Compression | Stats target | Description
------------+---------+-----------+----------+---------+----------+-------------+--------------+-------------
 nrec       | bigint  |           | not null | 0       | plain    |             |              |
 emoment    | bigint  |           | not null | 0       | plain    |             |              |
 cuser      | bigint  |           | not null | 0       | plain    |             |              |
 cstation   | bigint  |           | not null | 0       | plain    |             |              |
 typeevent  | integer |           | not null | 0       | plain    |             |              |
 event      | citext  |           |          |         | extended |             |              |
 info       | bigint  |           |          |         | plain    |             |              |
Indexes:
    "events0_idx" UNIQUE, btree (nrec)
    "events1_idx" UNIQUE, btree (emoment, nrec)
    "events2_idx" UNIQUE, btree (typeevent, nrec)
    "events3_idx" UNIQUE, btree (cuser, nrec)
    "events4_idx" UNIQUE, btree (cuser, cstation, nrec)
Triggers:
    crevents_px BEFORE INSERT OR UPDATE ON galaktika_db.events FOR EACH ROW EXECUTE FUNCTION galaktika_db.crevets()
    "jdm$48" AFTER DELETE ON galaktika_db.events FOR EACH ROW EXECUTE FUNCTION galaktika_db."jdm$48_tp"()
    nrevets BEFORE INSERT ON galaktika_db.events FOR EACH ROW EXECUTE FUNCTION galaktika_db.nr_nrec_universal()
    upevents BEFORE UPDATE OF nrec ON galaktika_db.events FOR EACH ROW EXECUTE FUNCTION galaktika_db.upd_universal_tp()
Access method: heap

*/

create extension if not exists citext;

create table events
(
    nrec bigint,
    emoment bigint not null,
    cuser bigint not null,
    cstation bigint not null,
    typeevent integer not null,
    event citext,
    info  bigint
);


create unique index events0_idx on events USING btree(nrec);
create unique index events1_idx on events USING btree (emoment, nrec);
create unique index events2_idx on events USING btree (typeevent, nrec);
create unique index events3_idx on events USING btree (cuser, nrec);
create unique index events4_idx on events USING btree (cuser, cstation, nrec);


create or replace function getnextnrec(
    table_name text,
    current_value integer,
    field_name text default 'nrec'
) returns integer as $$
declare
next_val integer;
begin
    -- если значение уже установлено, возвращаем его
    if current_value is not null then
        return current_value;
end if;

    -- получаем максимальное значение из таблицы
execute format('select coalesce(max(%i), 0) + 1 from %i',
               field_name, table_name) into next_val;

return next_val;
end;
$$ language plpgsql;

   
create or replace function nr_nrec_universal()
    returns trigger
    language 'plpgsql'
    cost 100
    volatile not leakproof security definer
as $body$

begin
    new.nrec := getnextnrec(tg_table_name, new.nrec, 'nrec');
return new;
end;
$body$;

grant execute on function nr_nrec_universal() to public;


```



### Воспроизводит падение PGPRO-16540 4 на 1000 итераций

```bash
# ----------------------------------------------------------------------------------------------------------------------
# Сборка, установка, запуск инстанса ПГ с патчем force_rehash.patch.
export PATCH=~/force_rehash.patch
export CHECK=origin/PGPRO-16751-ent-18

cd ~/pgpro && (
  # git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout ${CHECK} 
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  git apply --check ${PATCH} \
      && (
           git apply ${PATCH} && echo -e "\033[32m[Ok] git apply patch:\033[0m${PATCH}"
           echo "configure ... "
           CFLAGS="-std=gnu17 -O0 -Wall" ./configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
           echo "install-world-bin ..."
           make -sj$(nproc) install-world-bin
           cd install && (
             echo "install : $(pwd)"
             ./bin/initdb -D ./data -k --no-locale
             ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
             ./bin/psql --pset=pager=off -d 'postgres'  -c "select pg_backend_pid(), version();"
           )
           echo -e "\033[32mTime to run the test.\033[0m"
         ) \
      || echo -e "\033[31m[Err] git apply patch:\033[0m${PATCH}"
)
cd -

# Упрощение для Jira.
# ----------------------------------------------------------------------------------------------------------------------
export LOG=~/027_stream_regress_primary_err_ee18_catch_mistake_4.log

cd ~/pgpro && (
  echo "Info - PGPRO-16751-ent-18, fix, patch force_rehash.patch" >> ${LOG}
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso >> ${LOG}
  echo "----- :";
  counter=1
  while true; do 
    echo "$(date '+[%Y-%m-%d %H:%M:%S]') Test, item: ${counter}"
    make -s -C src/test/recovery installcheck PROVE_TESTS=t/027_stream_regress.pl 2>&1 ; result=$?
    {
      test $result -eq 0 \
        && echo "Ok : $(date), item : ${counter}" \
        || echo "Error : --------------------------------------- : $(date), item : ${counter}"
    } >> ${LOG}
    test $result -eq 0 || (
      {
        grep   'Failed process was running:' src/test/recovery/tmp_check/log/027_stream_regress_primary.log;
        sed -n '/^not ok [0-9][0-9]*/{p;q;}' src/test/recovery/tmp_check/regression.out;
        echo "----- : ---------------------------------------";
      } >> ${LOG}
    )
    test $result -eq 0 || break
    ((counter++))
  done
)
  
```


