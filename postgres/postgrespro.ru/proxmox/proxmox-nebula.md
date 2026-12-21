
Pronode для новичков - 
Разворачивание окружения проекта + настройка и подготовка машин (на примере MacOS)
https://confluence.postgrespro.ru/pages/viewpage.action?pageId=298787510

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
# Создать новую сессию:
tmux new-session -d -s jmk
tmux new-session -s jmk

# Подключится к сессии:
tmux attach -t <имя>
tmux a -t <имя>
```


```bash
# Выполнение одиночных команд без интерактивности.
# Если необходимо выполнить команду и получить текстовый вывод,
# TTY не нужен и даже может мешать, поэтому используем ключ -T.
sshpass -p 'packer' ssh -T packer@10.5.56.57 "mkdir -p ~/upload; ls -la ~/"
```

```bash
sshpass -p 'q12345678' ssh administrator@10.128.31.8
```

```bash
sshpass -p 'q12345678' ssh administrator@10.128.30.180
dministrator@dprs-ent18-trn-12:~$ sudo -iu postgres
[sudo] пароль для administrator: q12345678
postgres@dprs-ent18-trn-12:~$

 
```


```bash
# update and upgrade VM
sudo apt update -y; sudo apt upgrade -y;

# on VM (ubuntu) add packages
sudo apt install systemd-coredump build-essential gcc libreadline-dev zlib1g-dev flex bison gdb libxml2-dev libxslt-dev libssl-dev libxml2-utils xsltproc ccache pkg-config icu-devtools libicu-dev liblz4-dev libipc-run-perl git tmux mc micro libtool pandoc automake autotools-dev libevent-dev libunwind-dev libzstd-dev libldap2-dev tcl-dev libperl-dev python3-dev libfuse-perl valgrind gettext systemtap-sdt-dev lcov -y;
# Пакет чтобы после установки python3 работала и команда python
sudo apt install python-is-python3 -y
```

```bash
# Копирование файла pgpro-build.sh с хоста на ВМ
sshpass -p 'packer' scp ${notes}/bash/pgvm.sh packer@10.5.56.57:~/upload

# Делаем файл pgpro-build.sh на ВМ исполняемым 
sshpass -p 'packer' ssh -T packer@10.5.56.57 "chmod +x ~/upload/pgvm.sh; ls -la ~/upload;"
```

```bash
# На ВМ можно запустить скрипт сборки БД:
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
Ошибка на ВМ (недостаточно места на носителе ВМ.):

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

#### SSH Keygen

На ВМ создать ключ для достума к GitLab

```bash
mkdir -p ~/.ssh
cd ~/.ssh && (ssh-keygen -C "gitlab-vm" -f gitlab-vm -t rsa -b 4096)
```

Скопируем публичный ключ и закрытый для других ВМ на локальный laptop 

```bash
sshpass -p 'packer' scp packer@10.5.51.11:~/.ssh/gitlab-vm ~
sshpass -p 'packer' scp packer@10.5.51.11:~/.ssh/gitlab-vm.pub ~
```

Разместим публичный ключ с ВМ из ~/.ssh/gitlab-vm.pub на 
https://git.postgrespro.ru/-/user_settings/ssh_keys нажатием [Add new key] и необходимыми действиями.

Проверка на ВМ:

```bash
ssh -i ~/.ssh/gitlab-vm -T git@git.postgrespro.ru
# Welcome to GitLab, @i.mikhaylovskiy!
```

Далее на ВМ создайте файл конфигурации (**~/.ssh/config**):

```bash
sudo chown "$(id -un):$(id -gn)" "${HOME}/.ssh/gitlab-vm"
chmod 600 "${HOME}/.ssh/gitlab-vm"

(test -f ~/.ssh/config || touch ~/.ssh/config) && (
{
  echo 'Host git.postgrespro.ru';
  echo '  Hostname git.postgrespro.ru';
  echo '  IdentityFile ~/.ssh/gitlab-vm';
  echo '  IdentitiesOnly yes';
} >>  ~/.ssh/config
)
```

Иначе будет ошибка:

```
$ git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git

loning into 'postgrespro'...
(git@git.postgrespro.ru) Password: 
```

Если репозиторий был клонирован по HTTPS, а не SSH. SSH-ключ работает, но remote URL указан как HTTPS.

Шаблон исправления:
```bash
# Посмотреть текущий URL
git remote -v

# Если https://git.org/... → заменить на SSH
git remote set-url origin git@git.org:username/repo.git

# Проверить
git remote -v
# origin  git@git.org:username/repo.git (fetch)
# origin  git@git.org:username/repo.git (push)

# Теперь заработает
git fetch --all
```

test-1@debian:~$ ls -l .ssh
total 8
-rw------- 1 root   root   3369 Dec 11 00:07 gitlab-vm
-rw-r--r-- 1 test-1 test-1  142 Dec 10 21:34 known_hosts
test-1@debian:~$
test-1@debian:~$
test-1@debian:~$
test-1@debian:~$ sudo cp ../packer/upload/pgpro-test.sh .
test-1@debian:~$ ./pgpro-test.sh
postgres: no process found
Clearing... 100.0% [===================================================================================================]
Statistics zeroed
Local storage:
Cache size (GiB): 0.0 / 5.0 ( 0.00%)
Ent / branch : origin/ent-master ...
repo : /home/test-1/ent-master
HEAD is now at f1bb7c7c0ed [PGPRO-22238] Fix search_path
Username for 'https://git.postgrespro.ru': ^C
test-1@debian:~$ chmod 600 ~/.ssh/gitlab-vm
chmod: changing permissions of '/home/test-1/.ssh/gitlab-vm': Operation not permitted
test-1@debian:~$ sudo chmod 600 ~/.ssh/gitlab-vm
test-1@debian:~$ ls -l .ssh
total 8
-rw------- 1 root   root   3369 Dec 11 00:07 gitlab-vm
-rw-r--r-- 1 test-1 test-1  142 Dec 10 21:34 known_hosts
test-1@debian:~$ sudo chown test-1:test-1 ~/.ssh/gitlab-vm
test-1@debian:~$ chmod 600 ~/.ssh/gitlab-vm
test-1@debian:~$ ls -l .ssh
total 8
-rw------- 1 test-1 test-1 3369 Dec 11 00:07 gitlab-vm
-rw-r--r-- 1 test-1 test-1  142 Dec 10 21:34 known_hosts


#### tmux.

Внутри ВМ на ферме необходимо работа только в **tmux**

[man tmux](https://manpages.ubuntu.com/manpages/focal/man1/tmux.1.html)

[Шпаргалка по работе с Tmux (терминальный мультиплексор)](https://habr.com/ru/articles/327630/)

```bash
# Ubuntu
sudo apt-get install tmux -y
# Fedora/RED OS
sudo dnf install tmux -y
```

```bash
# Создать новую сессию:
tmux new-session -s <имя>
```

```bash
# Отключиться  от сессии ( [ctrl] + [b],[d] ):
tmux detach
```

```bash
# Подключится к сессии:
tmux attach -t <имя>
tmux a -t <имя>
```

Не делать ```exit ``` для выхода из сессии, это закроет сессию все запущенные под ней процессы будут завершены.


```bash
# Внутри сессии

# Просмотр всех настроек:
tmux show-options -g
# Установить лимит в 50000 строк 
tmux set-option history-limit 50000
# Включить мышь для скроллинга
tmux set-option mouse on 
# Войти в режим копирования (прокрутки) ( [ctrl] + [b], [, затем используя PageUp/PageDown или стрелки
# Выйти из режима копирования [q] или [Esc]
```

```bash
# Настройки tmux через файл конфигурации
cat > ~/.tmux.conf << EOF
set -g history-limit 5000000      # Сохранить строк истории
set -g mouse on                   # Включить мышь для скроллинга
EOF

tmux source-file ~/.tmux.conf
```


```bash
#!/bin/bash

# Создаем сессию
tmux new-session -d -s multi_session

# Делим окно на 4 панели
tmux split-window -v
tmux split-window -h
tmux select-pane -t 0
tmux split-window -h

# Запускаем команды в каждой панели
commands=$(cat << 'EOF'
echo "hello 1"
read
EOF
)

tmux send-keys -t 0 "$commands" C-m

tmux send-keys -t 1 'echo "hello 2"; read;'  
tmux send-keys -t 2 'echo "hello 3"; read;'
tmux send-keys -t 3 'echo "hello 4"; read;'

# Подключаемся к сессии
# tmux attach-session -t multi_session

Основные команды для перехода: 
Ctrl+b + ← (стрелка влево) — перейти в левую панель.
Ctrl+b + → (стрелка вправо) — перейти в правую панель.
Ctrl+b + ↑ (стрелка вверх) — перейти в верхнюю панель.
Ctrl+b + ↓ (стрелка вниз) — перейти в нижнюю панель.
Для чего нужны эти команды: 
Перемещение фокуса: После нажатия префиксной клавиши Ctrl+b, tmux ожидает дальнейшую команду. Клавиша со стрелкой указывает tmux, в какую именно из смежных панелей нужно переместить курсор (активный фокус).
Порядок действий: Сначала нажмите и отпустите префиксную клавишу (например, Ctrl+b), а затем сразу же нажмите клавишу со стрелкой, чтобы выбрать нужную панель.
	&& cp -far src  $${DIR}/ \
	&& cp -far config  $${DIR} /\
	&& cp -far contrib  $${DIR}/ \
	&& cp -far doc  $${DIR}/ \
```


## ONE or Open Nebula

```bash
test -f ~/.token_one || install -m 600 /dev/null ~/.token_one
```


```bash
{
  # Задайте адрес API OpenNebula (обычно порт 2633)
  ONE_XMLRPC="http://one.d.postgrespro.ru:2633/RPC2"
  ONE_USER="i.mikhaylovskiy"
  ONE_PASS="\$EnterVPN123456"
  
  curl -v ${ONE_XMLRPC} \
       -H "Content-Type: text/xml" \
       -d '<?xml version="1.0"?>
<methodCall>
  <methodName>one.system.version</methodName>
  <params>
    <param><value><string>'"$ONE_USER:$ONE_PASS"'</string></value></param>
  </params>
</methodCall>'
}

```



```bash
{
  # Задайте адрес API OpenNebula (обычно порт 2633)
  ONE_XMLRPC="http://one.d.postgrespro.ru:2633/RPC2"
  ONE_USER="i.mikhaylovskiy"
  ONE_PASS="\$EnterVPN123456"
  
  curl -v ${ONE_XMLRPC} \
       -H "Content-Type: text/xml" \
       -d '<?xml version="1.0"?>
<methodCall>
  <methodName>one.vmpool.info</methodName>
  <params>
    <param><value><string>'"$ONE_USER:$ONE_PASS"'</string></value></param>
    <param><value><i4>-2</i4></value></param>
    <param><value><i4>-1</i4></value></param>
    <param><value><i4>-1</i4></value></param>
    <param><value><i4>-1</i4></value></param>
  </params>
</methodCall>' -s > /tmp/response.xml

  # Извлечь второе значение (XML-строку) и декодировать
  xmllint --xpath 'string(//methodResponse/params/param/value/array/data/value[2]/string)' /tmp/response.xml \
  | sed 's/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g' \
  | xmllint --format -
  
  # Декодируем XML-сущности и выводим таблицу шаблонов
  # sed -e 's/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g; s/&quot;/"/g' <<< "${response}"
  # sed -e 's/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g' <<< "${response}" | xmllint --format -
}
```


```bash

# Название проекта ONE состоит из двух корней: [O]pen + [Ne]bula = ONE, читается как английское слово - one
# Link - http://one.d.postgrespro.ru
# OpenNebula: Hotplug CPU и памяти : https://confluence.postgrespro.ru/spaces/INF4DEV/pages/402328361
# Служба one-context [open nebula] и все стартовые скрипты START_SCRIPT / START_SCRIPT_BASE64) по умолчанию всегда запускается от root,
# так как нужны права суперпользователя для настройки сети, имени хоста,
# дисков и создания пользователей в системе.
# Служба one-context запускает one-start-script из своей временной рабочей директории /var/lib/one-context/tmp/one-context.XXXXXX/,
# которая может быть удалена, после завершения скрипта.
# Чтобы скрипты сохранились на ВМ после загрузки, необходимо указать явный путь в командах:
# mkdir -p "/root/vds-bootstrap", cd "/root/vds-bootstrap".

```


2. С подсветкой синтаксиса в консоли (через bat или pygmentize)

Если в системе установлена утилита bat (или batcat в Debian/Ubuntu), она раскрасит отформатированный XML и откроет его в удобном пейджере:
bash
echo "${RESPONSE}" | xmllint --format - | bat -l xml

