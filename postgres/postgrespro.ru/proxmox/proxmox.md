

#### SSH Proxmox

В `Server View` по ПКМ на `Virtual Machine 1014 (ubuntu-25.10-x86-64-project-rp-latest-template) on node 'asusnode5'`
выбрать - clone, и выполнить в режиме (Mode) - `Full Clone`


Узнать ip адрес ВМ изнутри:

```bash
ip a
```

```bash
# Когда установлен sshpass, чтобы не вводить пароль
# Требуется повторять команду после перезагрузки хоста.
sshpass -p 'packer' ssh packer@10.5.56.57
```


```bash
# Выполнение одиночных команд без интерактивности.
# Если необходимо выполнить команду и получить текстовый вывод,
# TTY не нужен и даже может мешать, поэтому используем ключ -T.
sshpass -p 'packer' ssh -T packer@10.5.56.57 "mkdir -p ~/upload; ls -la ~/"
```


```bash
# update and upgrade VM
sudo apt update -y; sudo apt upgrade -y;

# on VM (ubuntu) add packages
sudo apt install systemd-coredump build-essential gcc libreadline-dev zlib1g-dev flex bison gdb libxml2-dev libxslt-dev libssl-dev libxml2-utils xsltproc ccache pkg-config icu-devtools libicu-dev liblz4-dev libipc-run-perl git tmux mc micro libtool pandoc automake autotools-dev libevent-dev libunwind-dev libzstd-dev libldap2-dev tcl-dev libperl-dev python3-dev libfuse-perl valgrind gettext systemtap-sdt-dev lcov -y;
```

```bash
# Копирование с хоста на ВМ
sshpass -p 'packer' scp ${notes}/bash/pgpro-build.sh packer@10.5.56.57:~/upload

# Изменяем 
sshpass -p 'packer' ssh -T packer@10.5.56.57 "chmod +x ~/upload/pgpro-build.sh; ls -la ~/upload;"
```

```bash
# Из ВМ можно запустить скрипт сборки БД:
~/upload/pgpro-build.sh
```


```bash
# Копируем дамп на ВМ:
# 1
sshpass -p 'packer' scp -l ~/Downloads/r2_cred_debt.dmp.gz packer@10.5.56.57:~/upload
# 2
rsync -avh --progress ~/Downloads/r2_cred_debt.dmp.gz packer@10.5.56.57:~/upload

# Наблюдаем загрузку в ВМ:
watch -n 1 "ls -hla upload/$(ls -a -1 upload/ | grep r2_cred)"
```

```text
Ошибка на ВМ:

r2_cred_debt.dmp.gz
3.52G  46%    7.54MB/s    0:08:40  rsync: [receiver] write failed on "/home/packer/upload/r2_cred_debt.dmp.gz": No space left on device (28)

Увеличить виртуальный диск в Proxmox VE:

В веб-интерфейсе выберите ВМ.

Перейдите на вкладку Hardware.

Выберите диск (обычно Hard Disk (scsi0) или vda).

Нажмите Disk Action -> Resize.

Укажите новый размер (например, +5G или 20G).

Далее вносим изменения в fs внутри ВМ:
```

```bash
# Проверить, что ядро увидело новый размер диска:
sudo fdisk -l /dev/vda

# Расширить раздел 1 на диске vda
sudo growpart /dev/vda 1

# Расширить файловую систему (ext4):
sudo resize2fs /dev/vda1

# Проверка что все Ок:
df -h / ; df; sudo fdisk -l /dev/vda
```

#### Dump

```bash
# В текущей папке появится файл r2_cred_debt.dmp. Исходный .gz файл будет удалён.
gunzip r2_cred_debt.dmp.gz

# r2_cred_debt.dmp: PostgreSQL custom database dump - v1.16-0
file r2_cred_debt.dmp 
```

```bash
cd ~/ent-master/build/install/bin/

./psql --pset=pager=off -d "postgres" -c "alter user packer with password '123456';"
./psql --pset=pager=off -d "postgres" -c "create database r2_cred_debt;"
./psql --pset=pager=off -d "r2_cred_debt" -c "create schema if not exists bank;"

./pg_restore -d r2_cred_debt -U packer -h localhost  --clean --if-exists -v ~/upload/r2_cred_debt.dmp
# Ошибка восстановления дампа, требуется новый дамп.
```


```bash
sed -n '1,20p' ~/upload/r2_cred_debt.dmp
# PGDM6
#      ~pigd17.617.6
#                   _�0ENCODINENCODINGSET client_encoding = 'UTF8';
# false`�00
# STDSTRINGS
# STDSTRINGS(SET standard_conforming_strings = 'on';
# falsea�00
# SEARCHPATH
# SEARCHPATH8SELECT pg_catalog.set_config('search_path', '', false);
# falseb�126216413pigDATABASE�CREATE DATABASE pigd WITH TEMPLATE = template0 ENCODING = 'UTF8' LOCALE_PROVIDER = icu LC_COLLATE = 'C' LC_CTYPE = 'ru_RU.UTF-8' ICU_LOCALE = 'ru-RU' TABLESPACE = data;
# DROP DATABASE pigd;
# DATABASE pigdACL*GRANT CREATE ON DATABASE pigd TO app_srv;
# ibsownerfalse365154d�00pigdDATABASE PROPERTIES{ALTER ROLE app_srv IN DATABASE pigd SET search_path TO 'bank', 'sys', 'app', 'rtl', 'aud', 'uadm', 'public', 'pg_catalog';
# ibsownerfalse��1259244794Z#R2_CRED_DEBTTABLE�CREATE TABLE bank."Z#R2_CRED_DEBT" (
#     rowid character varying DEFAULT (nextval('app."Z#R2_CRED_DEBT_ROWID_SEQ"'::regclass))::character varying NOT NULL,
#     sn numeric(38,0),
#     su numeric(38,0),
#     c_pn numeric NOT NULL,
#     c_product numeric(38,0),
#     c_vid_debt numeric(38,0),
#     c_summa numeric(17,2),
#     c_currency numeric(38,0),
```


