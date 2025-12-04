

```bash
# Подключение к ферме 5, для создания ВМ, такой синтаксис команды результат настроек **~/.ssh/config**  
ssh tstfrm5
# --> [  ]

cd /pgpro/i.mikhaylovskiy/pg-tests

# Создание ВМ на ферме
./testrun.py --target ubuntu-25.04 --vm_prefix=jomikk-podman --vm_ram 8092 --keep

vl | grep jomikk


$ virsh domiflist jomikk-podman--ubuntu-25.04-8088
 Interface    Type     Source   Model    MAC
------------------------------------------------------------
 vnet341688   bridge   virbr0   virtio   00:16:3e:61:0e:83

На ферме создаем туннель:

ssh -Nf -L 0.0.0.0:25069:127.0.0.1:22 test@<ip созданной на ферме ВМ>

sudo arp -a | grep -i jomikk-podman--ubuntu-25.04-8088

# Подключаемся к созданной ВМ для настройки, сон во сне
vssh jomikk-podman--ubuntu-25.04-8088
# --> [ --> [  ] ]

# OS Ubuntu

# Обновить пакеты
sudo apt update
sudo apt upgrade -y

# Установить Podman
sudo apt install -y podman podman-docker uidmap slirp4netns fuse-overlayfs

#Включить поддержку unprivileged user namespace
echo "kernel.unprivileged_userns_clone=1" | sudo tee /etc/sysctl.d/99-userns.conf
sudo sysctl -p /etc/sysctl.d/99-userns.conf

# OS Fedora
sudo dnf -y install podman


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


Connected to:
Oracle AI Database 26ai Free Release 23.26.0.0.0 - Develop, Learn, and Run for Free
Version 23.26.0.0.0

SQL> 
User altered.

SQL> 
User altered.

SQL> 
Session altered.

SQL> 
User altered.

SQL> Disconnected from Oracle AI Database 26ai Free Release 23.26.0.0.0 - Develop, Learn, and Run for Free
Version 23.26.0.0.0
The Oracle base remains unchanged with value /opt/oracle
#########################
DATABASE IS READY TO USE!
#########################
The following output is now a tail of the alert.log:
Dumping current patch information
===========================================================
No patches have been applied
===========================================================
2025-12-04T14:01:11.104498+00:00
FREEPDB1(3):Opening pdb with Resource Manager plan: DEFAULT_PLAN
Completed: Pluggable database FREEPDB1 opened read write 
Completed: ALTER DATABASE OPEN
2025-12-04T14:01:12.490646+00:00
FREEPDB1(3):TABLE AUDSYS.AUD$UNIFIED: ADDED INTERVAL PARTITION SYS_P317 (4175) VALUES LESS THAN (TIMESTAMP' 2025-12-05 00:00:00')


```

```bash
# Просмотр доступных контейнеров
podman ps -a
```
```terminaloutput
CONTAINER ID  IMAGE                                               COMMAND               CREATED        STATUS                                 PORTS                   NAMES
694ada53a978  container-registry.oracle.com/database/free:latest  /bin/bash -c $ORA...  7 minutes ago  Exited (130) 20 seconds ago (healthy)  0.0.0.0:1521->1521/tcp  oracle23i
```



```
$ podman exec oracle23i ./setPassword.sh 123456

$ podman stop 694ada53a978

$ podman start 694ada53a978

$ podman rm oracle23i
```

For IDE to Connect

host localhost
SID FREE
Authentification SYSDBA
User SYS
Pass 123456

https://oracle-internals.com/blog/

### MS Sql Server

```
$ podman pull mcr.microsoft.com/mssql/server:2025-latest
```

