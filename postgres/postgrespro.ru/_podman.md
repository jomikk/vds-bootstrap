

## Ферма #5

```bash
# Подключение к ферме #5, для создания ВМ.
# - Синтаксис команды использует псевдоним, результат настроек **~/.ssh/config**  
ssh tstfrm5
# --> [  ]

cd /pgpro/i.mikhaylovskiy/pg-tests

# Создание ВМ на ферме (однократно)
./testrun.py --target ubuntu-25.04 --vm_prefix=jomikk-podman --vm_ram 8092 --keep

# Просмотр доступных ВМ с указанным префиксом
vl | grep jomikk

# Создадим тоннель от ВМ с фермы во внутреннюю сеть для подключения с внешних PC
# - Аутоидентификация по парлю без ключа: (User, Pass) = (test,TestPass1), 
#   **tstfrm5.l.postgrespro.ru** - общедоступное имя сервера фермы на которой создали туннель.
# - На рабочем ноутбуке или в приложении, например dbeaver настроим доступ по ssh:
#   ssh -p 25069 test@tstfrm5.l.postgrespro.ru
ssh -Nf -L 0.0.0.0:25069:127.0.0.1:22 test@192.168.122.91

# Закрыть туннель:
ps aux | grep [2]5069
kill -9 <pid найденного тоннеля>

# Подключаемся к созданной ВМ.
# - При подключении будут выведены параметры и расход ресурсов ВМ, включая ip адрес
vssh jomikk-podman--ubuntu-25.04-8088
# --> [ --> [  ] ]

# OS Ubuntu -----------------------------------------------
sudo apt update
sudo apt upgrade -y

sudo apt install -y podman podman-docker uidmap slirp4netns fuse-overlayfs

# Включить поддержку unprivileged user namespace
echo "kernel.unprivileged_userns_clone=1" | sudo tee /etc/sysctl.d/99-userns.conf
sudo sysctl -p /etc/sysctl.d/99-userns.conf
# ---------------------------------------------------------

# OS Fedora -----------------------------------------------
sudo dnf -y install podman
# ---------------------------------------------------------

# Проверить установку
podman --version
podman info --format '{{.Host.OS}} {{.Host.Arch}}'


# cp from laptop to tstfrm5
# scp ${MAKEFILES2}/*.mk tstfrm5:/pgpro/i.mikhaylovskiy/pg-tests/upload/

# cp from tstfrm5 to VM and (User, Pass) = (test,TestPass1)
# scp ./*.mk tstfrm5:upload/ test@192.168.122.191:/home/test/pgpro/postgrespro/

```


### Oracle

https://www.oracle.com/database/free/ to button [Get the container image]

#### Using the Full image
Starting an Oracle Database 23ai Free container
The Oracle Database 23ai Free Container Image contains a pre-built database, so the startup time is very fast.
Fast startup can be helpful in CI/CD scenarios. To start an Oracle Database Free container,
run the following command where,<oracle-db> can be any custom name for the container:

```bash
# Загружаем образ (image) Oracle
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

Проверить версию glibc
```bash
getconf GNU_LIBC_VERSION
```


1. Скачать oracle `instantclient-basiclite-linux.x64*.zip` и `instantclient-sdk-linux.x64*.zip`
2. Распаковать их в /opt/oracle

Загрузим из 
https://www.oracle.com/database/technologies/instant-client/linux-x86-64-downloads.html
версию instantclient-basiclite-linux.x64-19.29.0.0.0dbru.zip

oracle-instantclient19.29-basic-19.29.0.0.0-1.x86_64.rpm
oracle-instantclient19.29-devel-19.29.0.0.0-1.x86_64.rpm


```bash
sudo yum install -y ~/Downloads/oracle-instantclient19.29-basic-19.29.0.0.0-1.x86_64.rpm
sudo yum install -y ~/Downloads/oracle-instantclient19.29-devel-19.29.0.0.0-1.x86_64.rpm

# after can find into /usr/lib/oracle/19.29/client64/bin/sqlplus
sudo yum install -y ~/Downloads/oracle-instantclient19.29-sqlplus-19.29.0.0.0-1.x86_64.rpm
```

Чтобы использовать двоичные файлы из пакета инструментов, yum
установите пакет, а затем обновите PATHпеременную окружения, например:

```bash
export PATH=/usr/lib/oracle/19.29/client64/bin:$PATH
export ORACLE_HOME=/usr/lib/oracle/19.29/client64
export TNS_ADMIN=$ORACLE_HOME/lib/network/admin

```

```bash
# ?
sudo touch ${TNS_ADMIN}/tnsnames.ora && sudo chmod 777 "${TNS_ADMIN}/tnsnames.ora"

sudo tee "${TNS_ADMIN}/tnsnames.ora" << EOF
ORCL =
  (DESCRIPTION =
    (ADDRESS = (PROTOCOL = TCP)(HOST = localhost)(PORT = 1521))
    (CONNECT_DATA =
      (SERVER = DEDICATED)
      (SERVICE_NAME = FREE)
      (UR = A)
    )
  )
EOF
```


```bash
# Создаем тоннель до тунелля на ферме
ssh -f -N -L 1521:localhost:1521 -p 25069 test@tstfrm5.l.postgrespro.ru

# Подключаемся 
sqlplus SYS/123456@localhost:1521/FREE as sysdba
```


```bash

```


### MS Sql Server

```
$ podman pull mcr.microsoft.com/mssql/server:2025-latest
```


### Аутоидентификация по ssh

Аутоидентификация по ssh, по псевдониму и сохраним пароль

Добавить в **~/.ssh/config**:

```text
Host oracle-vm
  Hostname tstfrm5.l.postgrespro.ru
  User test
  PreferredAuthentications password
  PubkeyAuthentication no
```

Установить sshpass, если не установлен

```bash
sudo dnf -y install sshpass
```

Добавить пароль на псевдоним соединения:

```bash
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



