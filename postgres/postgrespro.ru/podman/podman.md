


## Подготовка ВМ для Podman

Task: Требуется ВМ для работы с инструментом контейнеризации - [Podman](https://podman.io/).

Используемые понятия: 
> Ферма - хостинг ВМ
> ВМ - хостинг контейнеров podman
> PC (Хост) - локальный хост в корпоративной сети.

```bash
# Подключение к ферме #5 виртуальных машин, для создания ВМ и обратного туннеля (reverse tunnel).
# - Синтаксис команды использует псевдоним, результат настроек **~/.ssh/config**  
ssh tstfrm5
# --> [$ ... ]

cd /pgpro/i.mikhaylovskiy/pg-tests

# Создание ВМ на ферме (однократно)
./testrun.py --target ubuntu-25.04 --vm_prefix=jomikk-podman --vm_ram 8092 --keep

# Просмотр доступных ВМ с указанным префиксом
vl | grep jomikk

# Создадим обратный тоннель (reverse tunnel) от ВМ с фермы во внутреннюю сеть для подключения с внешних PC (хостов)
# - Аутентификация по паролю без ключа: 
#     (User, Pass) = (test,TestPass1), 
# - Общедоступное имя сервера фермы на котором создали туннель: 
#     tstfrm5.l.postgrespro.ru
# - На рабочем ноутбуке (хосте) или в приложении (например dbeaver) доступ к ВМ по ssh: 
#     ssh -p 25069 test@tstfrm5.l.postgrespro.ru

# Обратный туннель (reverse tunnel) ?AI:
# - Вы подключаетесь извне к машине 192.168.122.91
# - На вашей локальной машине (откуда запускается команда) открывается порт 25069
# - Когда кто-то подключается к ваш_IP:25069, соединение:
# - - Идет через SSH-туннель к 192.168.122.91
# - - Там перенаправляется на SSH-сервер (127.0.0.1:22 этой же машины)
# - 
# Типичный сценарий использования ?AI:
# - У вас есть сервер 192.168.122.91 в частной сети (за NAT/фаерволом)
# - Этот сервер не может принимать входящие подключения из интернета
# - Но он может инициировать исходящие соединения
# - Вы запускаете эту команду на другой машине, которая доступна из интернета
# - Теперь можно SSH-подключиться к 192.168.122.91 через вашу публичную машину

ssh -Nf -L 0.0.0.0:25069:127.0.0.1:22 test@192.168.122.91

# Закрыть туннель:
ps aux | grep [2]5069
kill -9 <pid найденного тоннеля>

# Подключаемся к созданной ВМ.
# - При подключении будут выведены параметры и расход ресурсов ВМ, включая ip адрес
vssh jomikk-podman--ubuntu-25.04-8088
# --> [ --> [$ ... ] ]

# OS Ubuntu -----------------------------------------------------------------------------------------------------------
sudo apt update
sudo apt upgrade -y

sudo apt install -y podman podman-docker uidmap slirp4netns fuse-overlayfs

# Включить поддержку unprivileged user namespace
echo "kernel.unprivileged_userns_clone=1" | sudo tee /etc/sysctl.d/99-userns.conf
sudo sysctl -p /etc/sysctl.d/99-userns.conf
# ---------------------------------------------------------------------------------------------------------------------

# OS Fedora -----------------------------------------------------------------------------------------------------------
sudo dnf -y install podman
# ---------------------------------------------------------------------------------------------------------------------

# Проверить установку
podman --version
podman info --format '{{.Host.OS}} {{.Host.Arch}}'

# Теперь можно разворачивать контейнеры приложений на ВМ
# ---------------------------------------------------------------------------------------------------------------------

# Копирование с хоста на ферму
# scp <path>/<template files> tstfrm5:/pgpro/i.mikhaylovskiy/pg-tests/<directory>

# Копирование с фермss на ВМ, доступ (User, Pass) = (test,TestPass1)
# scp ./<template files> tstfrm5:<directory>/ test@192.168.122.191:<path on VM>
```


### Oracle

https://www.oracle.com/database/free/ to button [Get the container image]

#### Using the Full image
Starting an Oracle Database 23ai Free container
The Oracle Database 23ai Free Container Image contains a pre-built database, so the startup time is very fast.
Fast startup can be helpful in CI/CD scenarios. To start an Oracle Database Free container,
run the following command where,<oracle-db> can be any custom name for the container:

```bash
# Загружаем образ (image) Oracle на хостинге контейнеров podman
podman pull container-registry.oracle.com/database/free:latest
```

```bash
# Просмотр доступных образов
podman image list
```
```terminaloutput
REPOSITORY                                   TAG         IMAGE ID      CREATED      SIZE
container-registry.oracle.com/database/free  latest      3c986e106c3e  5 weeks ago  9.95 GB
```

```bash
# Создаем контейнер добавляя псевдоним (name)
# NOTE: На ВМ необходимо использовать slirp4netns (старый драйвер)
podman run --name oracle23i --network slirp4netns -p 1521:1521 -e ORACLE_PWD=123456 container-registry.oracle.com/database/free:latest
```
```terminaloutput
Starting Oracle Net Listener.
Oracle Net Listener started.
Starting Oracle AI Database instance FREE.
Oracle AI Database instance FREE started.

The Oracle base remains unchanged with value /opt/oracle

SQL*Plus: Release 23.26.0.0.0 - Production on Thu Dec 4 14:01:11 2025
Version 23.26.0.0.0

Copyright (c) 1982, 2025, Oracle.  All rights reserved.
...
<ожидает комманд>
```

```bash
# Просмотр всех доступных контейнеров
podman ps -a
```
```terminaloutput
CONTAINER ID  IMAGE                                               COMMAND               CREATED        STATUS                                 PORTS                   NAMES
694ada53a978  container-registry.oracle.com/database/free:latest  /bin/bash -c $ORA...  7 minutes ago  Exited (130) 20 seconds ago (healthy)  0.0.0.0:1521->1521/tcp  oracle23i
```

```bash
# Показать статус запущенных контейнеров
podman ps --format "table {{.ID}}\t{{.Names}}\t{{.Status}}\t{{.Ports}}"
```
```terminaloutput
CONTAINER ID  NAMES       STATUS                 PORTS
694ada53a978  oracle23i   Up 10 hours (healthy)  0.0.0.0:1521->1521/tcp
```

```bash
# Следить за состоянием
watch -n 1 'podman ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'

# Или с colors
watch -c 'podman ps --format="table {{.Names}}\t{{.Status}}\t{{.Ports}}"'
```

```bash
podman start 694ada53a978
podman stop 694ada53a978
podman rm oracle23i
```

```bash
# Установить пароль
podman exec oracle23i ./setPassword.sh 123456
```

For IDE to Connect

 - На рабочем ноутбуке или в приложении, например dbeaver настроим доступ по ssh:
   ssh -p 25069 test@tstfrm5.l.postgrespro.ru

host localhost
SID FREE
Authentification SYSDBA
User SYS
Pass 123456

https://oracle-internals.com/blog/


#### Oracle Instant Client Downloads for Linux x86-64 (64-bit)

Для систем на базе RPM (RHEL, SUSE, РЕД ОС, ROSA, Альт Линукс) загрузите RPM-пакет oracle-instantclient и установите его с помощью rpm. 
Если вы используете систему на базе Debian (Ubuntu, Astra Linux), 
нужно либо преобразовать RPM-пакет в Debian-пакет с помощью alien, а затем установить его с помощью dpkg, 

либо загрузить ZIP-архив с клиентом и извлечь содержимое архива в каталог /opt/oracle.

```bash
# Проверить версию glibc
getconf GNU_LIBC_VERSION
```


1. Скачать oracle `instantclient-basiclite-linux.x64*.zip` и `instantclient-sdk-linux.x64*.zip`
2. Распаковать их в /opt/oracle

Загрузим из
https://www.oracle.com/database/technologies/instant-client/linux-x86-64-downloads.html
версии

oracle-instantclient19.29-basic-19.29.0.0.0-1.x86_64.rpm
oracle-instantclient19.29-devel-19.29.0.0.0-1.x86_64.rpm

для виндовс
https://www.oracle.com/database/technologies/instant-client/winx64-64-downloads.html


```bash
# https://download.oracle.com/otn_software/linux/instantclient/1929000/oracle-instantclient19.29-basic-19.29.0.0.0-1.x86_64.rpm
sudo yum install -y ~/Downloads/oracle-instantclient19.29-basic-19.29.0.0.0-1.x86_64.rpm
# https://download.oracle.com/otn_software/linux/instantclient/1929000/oracle-instantclient19.29-devel-19.29.0.0.0-1.x86_64.rpm
sudo yum install -y ~/Downloads/oracle-instantclient19.29-devel-19.29.0.0.0-1.x86_64.rpm

# https://download.oracle.com/otn_software/linux/instantclient/1929000/oracle-instantclient19.29-sqlplus-19.29.0.0.0-1.x86_64.rpm
# after can find into /usr/lib/oracle/19.29/client64/bin/sqlplus
sudo yum install -y ~/Downloads/oracle-instantclient19.29-sqlplus-19.29.0.0.0-1.x86_64.rpm
```

```text
$ which sqlplus
/usr/bin/sqlplus

$ cat /etc/ld.so.conf
include ld.so.conf.d/*.conf

$ ls -la /etc/ld.so.conf.d
total 24
drwxr-xr-x. 1 root root  232 Dec  8 16:57 .
drwxr-xr-x. 1 root root 5450 Dec  9 09:02 ..
-rw-r--r--. 1 root root   19 Feb  6  2025 dyninst-x86_64.conf
-rw-r--r--. 1 root root   24 Feb 14  2025 octave-x86_64.conf
-rw-r--r--  1 root root   35 Oct  2 04:50 oracle-instantclient.conf
-rw-r--r--  1 root root   30 Oct  9 03:00 pipewire-jack-x86_64.conf
-rw-r--r--. 1 root root   16 Aug 25 03:00 root-x86_64.conf
-rw-r--r--  1 root root   17 Oct 31 03:00 R-x86_64.conf

$ cat /etc/ld.so.conf.d/oracle-instantclient.conf
/usr/lib/oracle/19.29/client64/lib
```

Чтобы использовать двоичные файлы из пакета инструментов, yum
установите пакет, а затем обновите PATH переменную окружения, например:

```bash
export ORACLE_HOME=/usr/lib/oracle/19.29/client64
export PATH=$ORACLE_HOME/bin:$PATH
export TNS_ADMIN=$ORACLE_HOME/lib/network/admin
```

```bash
# Создаем туннель до туннеля на ферме (соединяем туннель с туннелем)

# Что делает команда:
# - Подключается к серверу tstfrm5.l.postgrespro.ru по SSH (порт 25069)
# - Создает на вашем компьютере локальный порт 1521
# - Весь трафик, отправленный на ваш localhost:1521, будет:
# - - Зашифрован через SSH
# - - Передан на удаленный сервер
# - - Там расшифрован и отправлен на порт 1521 того же самого удаленного сервера
# - 
# Типичное использование:
# На удаленном сервере работает база данных (Oracle, т.к. порт 1521 стандартный для Oracle), которая:
# - Недоступна напрямую из интернета
# - Доступна только с самого сервера (localhost)
# - Теперь вы можете подключиться к ней как будто она работает локально

ssh -Nf -L 1521:localhost:1521 -p 25069 test@tstfrm5.l.postgrespro.ru
```

```bash
# Когда установлен sshpass, чтобы не вводить пароль
# Требуется повторять команду после перезагрузки хоста.
sshpass -p 'TestPass1'  ssh -Nf -L 1521:localhost:1521 -p 25069 test@tstfrm5.l.postgrespro.ru
```


```bash
# После создания туннеля к туннелю, подключение к oracle будет выглядеть на хосте как локальное при использовании настроей:
sudo tee "${TNS_ADMIN}/tnsnames.ora" << EOF
CONN1 =
  (DESCRIPTION =
    (ADDRESS = 
     (PROTOCOL = TCP)
     (HOST = localhost)
     (PORT = 1521)
    )
    (CONNECT_DATA =
      (SERVER = DEDICATED)
      (SERVICE_NAME = FREE)
    )
  )
EOF

# Запускаем sql клиент без предварительного соединения:
sqlplus /nolog
```

> Команды внутри консольной утилиты sqlplus: 
> ```text
> SQL*Plus: Release 19.0.0.0.0 - Production on Tue Dec 9 16:26:51 2025
> Version 19.29.0.0.0
> 
> Copyright (c) 1982, 2025, Oracle.  All rights reserved.
> 
> SQL> 
> SQL> connect sys/123456@CONN1 
> ERROR:
> ORA-28009: connection as SYS should be as SYSDBA or SYSOPER
> 
> SQL> connect sys/123456@CONN1 as sysdba
> Connected.
> SQL> 
> ```

```bash
# Запускаем sql клиент с предварительным соединением as sysdba:
sqlplus SYS/123456@localhost:1521/FREE as sysdba

# На постгрес подключение к oracle через oracle_fdw с такой аутоидентификацией не работает.
# Причина - мешает (баг?) необходимость указывать способ аутоидентификации в виде: as sysdba
```
```sql
create extension oracle_fdw;

select * from pg_extension;

DROP SERVER oradb  CASCADE ;

-- ok
CREATE SERVER oradb FOREIGN DATA WRAPPER oracle_fdw
    OPTIONS (dbserver 'CONN1');

-- ok
-- CREATE SERVER oradb FOREIGN DATA WRAPPER oracle_fdw
--     OPTIONS (dbserver 'localhost:1521/FREE');

-- err
-- CREATE SERVER oradb FOREIGN DATA WRAPPER oracle_fdw
--     OPTIONS (dbserver 'CONN1 AS SYSDBA');

-- err
-- CREATE SERVER oradb FOREIGN DATA WRAPPER oracle_fdw
--     OPTIONS (dbserver '//localhost:1521/FREE as sysdba');
```

```sql
-- Создадим нового пользователя в oracle

-- 1. Создание пользователя C##FDW
CREATE USER C##FDW IDENTIFIED BY "123456"
DEFAULT TABLESPACE USERS
TEMPORARY TABLESPACE TEMP
QUOTA UNLIMITED ON USERS
ACCOUNT UNLOCK;

-- 2. Базовые привилегии
GRANT CREATE SESSION TO C##FDW;
GRANT SELECT ANY DICTIONARY TO C##FDW;
GRANT SELECT_CATALOG_ROLE TO C##FDW;

-- 3. Конкретные привилегии на объекты SYS (схему можно просматривать, но не изменять)
-- Таблицы словаря данных
GRANT SELECT ON SYS.DBA_TABLES TO C##FDW;
GRANT SELECT ON SYS.DBA_OBJECTS TO C##FDW;
GRANT SELECT ON SYS.DBA_USERS TO C##FDW;
GRANT SELECT ON SYS.DBA_TAB_COLUMNS TO C##FDW;
GRANT SELECT ON SYS.DBA_CONSTRAINTS TO C##FDW;
GRANT SELECT ON SYS.DBA_INDEXES TO C##FDW;
GRANT SELECT ON SYS.DBA_VIEWS TO C##FDW;
GRANT SELECT ON SYS.DBA_SYNONYMS TO C##FDW;
GRANT SELECT ON SYS.DBA_SEQUENCES TO C##FDW;
GRANT SELECT ON SYS.DBA_TABLESPACES TO C##FDW;
GRANT SELECT ON SYS.DBA_DATA_FILES TO C##FDW;

-- V$ представления (для мониторинга)
GRANT SELECT ON SYS.V_$DATABASE TO C##FDW;
GRANT SELECT ON SYS.V_$INSTANCE TO C##FDW;
GRANT SELECT ON SYS.V_$SESSION TO C##FDW;
GRANT SELECT ON SYS.V_$SQL TO C##FDW;
GRANT SELECT ON SYS.V_$PARAMETER TO C##FDW;

-- 4. Роли для удобства (опционально)
GRANT CONNECT TO C##FDW;
-- Не даем RESOURCE, так как она дает слишком много прав

-- 5. Привилегии на просмотр других системных представлений
GRANT SELECT ON SYS.ALL_TABLES TO C##FDW;
GRANT SELECT ON SYS.ALL_OBJECTS TO C##FDW;
GRANT SELECT ON SYS.ALL_USERS TO C##FDW;

-- 6. Для работы с внешними таблицами (если нужно)
GRANT CREATE TABLE TO C##FDW;
```

```bash
#  Запускаем sql клиент с предварительным соединением под новым юзером и паролем.
sqlplus C##FDW/123456@localhost:1521/FREE

# Можно попробовать сделать запросы:
# SQL> select sysdate from dual; select current_date from dual;
# SQL> select SYSTIMESTAMP, SYSTIMESTAMP AT TIME ZONE 'Europe/Moscow' from dual;
```
```bash
# Вариант подключения с аутоидентификацией по умолчанию под новым юзером и паролем.
sqlplus C##FDW/123456@CONN1
```


### MS Sql Server

```bash
podman pull mcr.microsoft.com/mssql/server:2025-latest
```


### Аутоидентификация по ssh

Подключение к тоннелю, аутоидентификация по ssh, по псевдониму и сохраним пароль

Добавить в **~/.ssh/config**:

```text
Host oracle-vm
  Hostname tstfrm5.l.postgrespro.ru
  User test
  Port 25069
  PreferredAuthentications password
  PubkeyAuthentication no
```

Установить sshpass, если не установлен

```bash
sudo dnf -y install sshpass
```

```bash
# Добавить пароль на псевдоним соединения:
sshpass -p 'TestPass1' ssh oracle-vm
```

```bash
# Просто исполнять команды
sshpass -p 'TestPass1' ssh oracle-vm "podman ps --format 'table {{.ID}}\t{{.Names}}\t{{.Status}}\t{{.Ports}}'"
```

Далее можно добавить алиас в ~/.bashrc:

```text
# Алиас для подключения к oracle-vm
alias ssh-oracle='sshpass -p "ваш_пароль" ssh oracle-vm'
```

> Настройка псевдонима ssh в **~/.ssh/config**
> ```text
>  Host tstfrm5
>    Hostname tstfrm5.l.postgrespro.ru
>    User tester
>    IdentityFile ~/.ssh/id-mikhaylovskiy-gitlab
>    IdentitiesOnly yes
>  ```

#### Ubuntu 26.04

podman ps -a
podman pull ubuntu:26.04

podman run -it ubuntu:24.04

```bash
# update and upgrade VM
sudo apt update -y; sudo apt upgrade -y;

# on VM (ubuntu) add packages
sudo apt install systemd-coredump build-essential gcc libreadline-dev zlib1g-dev flex bison gdb libxml2-dev libxslt-dev libssl-dev libxml2-utils xsltproc ccache pkg-config icu-devtools libicu-dev liblz4-dev libipc-run-perl git tmux mc micro libtool pandoc automake autotools-dev libevent-dev libunwind-dev libzstd-dev libldap2-dev tcl-dev libperl-dev python3-dev -y; 
#libfuse-perl valgrind gettext systemtap-sdt-dev lcov -y;
```

gcc --version
 gcc (Ubuntu 15.2.0-16ubuntu1) 15.2.0
 Copyright (C) 2025 Free Software Foundation, Inc.
 This is free software; see the source for copying conditions.  There is NO
 warranty; not even for MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.


getconf GNU_LIBC_VERSION
 glibc 2.43


(ls -A . 1>/dev/null 2>&1) && \
  (test -z "$(ls -A . )" && (git clone https://git.postgrespro.ru/pgpro-dev/postgrespro.git . ))

git clean -dfxq
git reset --hard
git checkout -f origin/ent-master 

git --no-pager log -n 5 --date=iso --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"



CFLAGS="-std=gnu17 -Og -Wall" ./configure \
--enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
--prefix=$(pwd)/install \
--quiet

make -sj$(nproc) install-world-bin


```
root@26cca6e841b3:/home/ubuntu/pg# make -sj$(nproc) install-world-bin
compression.c: In function 'parse_compress_options':
compression.c:458:13: warning: assignment discards 'const' qualifier from pointer target type [-Wdiscarded-qualifiers]
458 |         sep = strchr(option, ':');
|             ^
compression.c: In function 'parse_compress_options':
compression.c:458:13: warning: assignment discards 'const' qualifier from pointer target type [-Wdiscarded-qualifiers]
458 |         sep = strchr(option, ':');
|             ^
zic.c: In function 'doabbr':
zic.c:2638:16: warning: assignment discards 'const' qualifier from pointer target type [-Wdiscarded-qualifiers]
2638 |         slashp = strchr(format, '/');
|                ^
pg_type.c: In function 'makeMultirangeTypeName':
pg_type.c:980:18: warning: assignment discards 'const' qualifier from pointer target type [-Wdiscarded-qualifiers]
980 |         rangestr = strstr(rangeTypeName, "range");
|                  ^
```

так проблем нет
root@26cca6e841b3:/home/ubuntu/pg# git clean -dfxq
git reset --hard
git checkout -f origin/ent-master
HEAD is now at c86a6e64852 [DOC][PGPRO-17896]Update info related to pgpro_multiplan_local_cache view
HEAD is now at c86a6e64852 [DOC][PGPRO-17896]Update info related to pgpro_multiplan_local_cache view
root@26cca6e841b3:/home/ubuntu/pg#
root@26cca6e841b3:/home/ubuntu/pg#
root@26cca6e841b3:/home/ubuntu/pg# CFLAGS="-std=gnu17 -Og -Wall -Wno-discarded-qualifiers" ./configure \
--enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
--prefix=$(pwd)/install \
--quiet
root@26cca6e841b3:/home/ubuntu/pg# make -sj$(nproc) install-world-bin


root@26cca6e841b3:/home/ubuntu/pg# git clean -dfxq
git reset --hard
git checkout -f origin/ent-master
HEAD is now at c86a6e64852 [DOC][PGPRO-17896]Update info related to pgpro_multiplan_local_cache view
HEAD is now at c86a6e64852 [DOC][PGPRO-17896]Update info related to pgpro_multiplan_local_cache view

root@26cca6e841b3:/home/ubuntu/pg# CFLAGS="-std=gnu17 -Og -Wall" ./configure \
--enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
--prefix=$(pwd)/install \
--quiet
root@26cca6e841b3:/home/ubuntu/pg# make -sj$(nproc) install-world-bin
