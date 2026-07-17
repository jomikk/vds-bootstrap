<!-- ============================================================================================================== -->
<!-- ============================================================================================================== -->
## Утро.

Run IDE:
```
$ nohup clion.sh &
$ nohup pycharm.sh &
```

New tab bash:
```
[Ctrl]+[Shift]+[T]
```

Go to farm:
```
$ ssh tstfrm5

$ cd /pgpro/i.mikhaylovskiy/pg-tests
```

Check running VM and SSH Tunnels:
```
$ vl | grep jomikk

$ ps aux | grep [2]506[89]
```

It is VM no commit of task - make, check, install, installsheck: 
```
$ vssh jomikk--altlinux-11-20639

$ tmux ls
$ tmux new -s jmk-20639
$ tmux attach -t jmk-20639

=$ action:
=$ cd pgpro/deploy/bin
=$ ./pg_ctl -D /home/test/pgpro/data -l logfile start

=? pgbench -i -s 1000 --partitions=12 --partition-method=range -d postgres

=$===== ===== =====

$ tmux detach

[Ctrl]+[b],[d]
```

It is VM no commit of task - tap and other: 
```
$ vssh jomikk--altlinux-11-32579

$ tmux ls
$ tmux new -s jmk-32579
$ tmux attach -t jmk-32579

=$ action:

=$ cd pgpro/deploy/bin
=$ ./pg_ctl -D /home/test/pgpro/data -l logfile start

=$ cd pgpro/postgrespro/build

=? pgbench -i -s 1000 --partitions=12 --partition-method=range -d postgres

=$===== ===== =====



$ tmux detach

[Ctrl]+[b],[d]
```

```text
curl wttr.in
lynx www.google.ru
```



## Компания.

[Веб сервисы компании общего пользования.](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=97681449)

> [Сервис копипасты для передачи текста.](https://pastebin.postgrespro.ru)
> 
> [CI платформа, сборка и тестирование.](https://jenkins.l.postgrespro.ru) 
>
> [Интерфейс к системе автоматических сборок и тестирования.](https://pgfarm.l.postgrespro.ru)
>
> [Внутренний репозиторий с пакетами, исходниками, инструментами и литературой.](https://localrepo.l.postgrespro.ru)	
> 
> [Nextcloud](https://nextcloud.postgrespro.ru/) 
> - доступ по паролю от прежней Jira до смены входа на нее по ВПН.


[Актуальный полный список фич](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=53444618)

[Команды разработки](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=119439533)

> Каждая проектная команда внутри занимается тест-анализом и покрытием разрабатываемого функционала.

[Система сборки и тестирования Home](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=74122626)

> [Общий обзор для непрограммистов](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=176788197)

> [Требования к контейнерам и виртуалкам](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=166232455)

<!-- ============================================================================================================== -->
<!-- ============================================================================================================== -->

## Планерки.

[Ежедневный канбан-митинг - 12:00 МСК](https://jitsi.postgrespro.ru/dev0)

Еженедельно:

[Планерка отдела QA, каждый вторник - 10:30 МСК](https://jitsi.postgrespro.ru/QAtalks)

> [Еженедельная встреча QA, описание, артефакты](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249676099)

Не обязательна, но бывают интересные доклады (Ссылка каждый раз в корпоративном чате)

[Планерка разработки, каждый вторник  - 15:00 МСК](https://jitsi.postgrespro.ru/QAtalks)

> [Еженедельная Встреча разработчиков, описание, артефакты](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=286132690)

[Релизная планерка, каждый вторник - 11:15 МСК](https://jitsi.postgrespro.ru/ReleaseTeam)


[Доска текущих задач](https://jira.postgrespro.ru/secure/RapidBoard.jspa?rapidView=14&selectedIssue=PGPRO-12287&quickFilter=90#)

1) Проделать шаги по onboarding странице
2) https://jira.postgrespro.ru/browse/PGPRO-13785
3) https://jira.postgrespro.ru/browse/PGPRO-13400
4) https://jira.postgrespro.ru/browse/PGPRO-7219
   https://jira.postgrespro.ru/browse/PGPRO-14838
## Доступы.

Требуется доступ к LDAP-группе:

> jenkins - для запуска сборок на сервере jenkins.l.postgrespro.ru
> 
> qa - для запуска тестов на сервере qa.l.postgrespro.ru


<!-- ============================================================================================================== -->
<!-- ============================================================================================================== -->

## Тестирование.

### Структура групп тестеров.

1) Отдел контроля качества - руководитель Юлия Рынденкова
2) Департамент разработки - в нем руководитель тестировщиков Кирилл Калашников.
3) Группа тестировщиков исследователей - руководитель Андрей Билле

[Confluence Пространство - Тестирование](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=228069586)

Из него важно:

> [Описание процессов тестирования в компании](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=228065699)
>
> [График дежурства по тестовым сборкам Jenkins (в DEV)](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=200312056)
> > Пароль к виртуальным машинам, Полезные команды при работе с ВМ на фермах, Настройка туннеля ssh до ВМ.


[Тест-план](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=200317511)


#### Юнит-тесты.

Написание и запуск юнит-тестов входят в зону ответственности разработчиков, которые создают тесты параллельно с разработкой функциональности. 

Использование юнит-тестов целесообразно в проектах, написанных на языках программирования, 
в которых четко выделяются отдельные единицы кода для тестирования 
и обеспечивается возможность их изоляции. Как правило, это проекты, написанные на языке отличном от С/С++. 

#### Функциональные тесты.

Тап-тесты хранятся вместе с исходным кодом, обычно в каталогах src/test/t или src/bin/t, нписаны на Perl. 

#### Регрессионные тесты.

[Подробнее про регрессионные тесты PostgreSQL](https://postgrespro.ru/docs/postgresql/17/regress-run)
Написанием регрессионный тестов как правило занимаются разработчики после правок багов и доработок функционала. 
Если брать для примера разработку ядра, то как правило в контрибе фичи есть папка t, в которой и лежат тесты, например, contrib/biha/t.

тап-тесты по сути своей уже являются функциональными тестами, но бывают ситуации когда какой-то функционал невозможно покрыть тап-тестами, 
в таком случае инженеры по тестированию реализуют свои тесты и сценарии на Python, 

Для избежания дублирования тестов инженерам по тестированию необходимо тесно взаимодействовать с разработчиками на этапах проверок задач 
и в том числе анализировать как разработчики покрывают тестами функционал.


#### Интеграционное тестирование.

Интеграционное тестирование реализуется через тап-тесты и функциональные тесты Python. 
Python-тесты хранятся в https://git.postgrespro.ru/test-automation/integration-tests

На этапе интеграционного тестирования проверяются взаимодействия компонентов и смежных фичей между собой. 
На этом этапе работают и взаимодействуют инженеры по тестированию разных департаментов - проектная команда проверяет интеграции компонентов.

#### Интеграционное тестирование.

Интеграционное тестирование реализуется через тап-тесты и функциональные тесты Python. Python-тесты хранятся в https://git.postgrespro.ru/test-automation/integration-tests

тап-тесты
функциональные тесты Python
На этапе интеграционного тестирования проверяются взаимодействия компонентов и смежных фичей между собой. 
На этом этапе работают и взаимодействуют инженеры по тестированию разных департаментов.
Проектная команда проверяет интеграции компонентов

### Основные инструменты для тестировщиков. 

Инструменты такие как pronode/proup скорее нужны разработчикам/девопсам, 
в онбординге приведены в качестве дополнительных ресурсов для ознакомления скорее. 

Но посмотреть что это и как тоже полезно.

Касаемо инструментов, которые пригодятся непосредственно для тестирования задач команды dev0
1) В первую очередь нужно научиться запускать встроенные тесты постгреса. Я думаю ты это уже мог попробовать
2) Во вторую очередь это сборка сервера с Valgrind и ASAN и последующий запуск тестов постгреса.
3) https://git.postgrespro.ru/qa/utils Есть вот такой репозиторий, где лежат полезные утилитки, например комбинатор. 
Штука берет sql тесты каких то модулей и перемалывает их так, что на выходе получается очень нечеловекочитаемый sql-скрипт. 
Ее тоже можно попробовать позапускать на примере стандартных контрибов. 
Это типа фазера, только он работает на основе готовых тестов, а не генерит свои sql запросы
4) https://git.postgrespro.ru/qa/icx еще хорошо бы было вникнуть в параллельный инсталчек, попробовать позапускать. 


Postgresql (Alexandr Popov)
https://confluence.postgrespro.ru/display/~a.popov/Postgresql


Сборка пакетов в Jenkins (https://jenkins.l.postgrespro.ru/)
https://confluence.postgrespro.ru/pages/viewpage.action?pageId=228095717

График дежурства по тестовым сборкам Jenkins (в DEV)
https://confluence.postgrespro.ru/pages/viewpage.action?pageId=200312056

Первичный анализ провалов тестов
https://confluence.postgrespro.ru/pages/viewpage.action?pageId=68419715

Proxmox
https://confluence.postgrespro.ru/display/DMS/3.+Proxmox


<!-- ============================================================================================================== -->
<!-- ============================================================================================================== -->

## GitHub.

#### [https://github.com/jomikk]

Get access to the GitHub repository

```
$ cd ~/.ssh
$ ssh-keygen -C "jomikk github" -f id-jomikk-github -t rsa -b 4096
```

add key pub ~/.ssh/id-jomikk-github.pub to https://github.com/settings/keys push [New SSH key], check:

```
$ ssh -i ~/.ssh/id-jomikk-github -T git@github.com

The authenticity of host 'github.com (140.82.121.4)' can't be established.
ED25519 key fingerprint is SHA256:+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU.
This key is not known by any other names.
Are you sure you want to continue connecting (yes/no/[fingerprint])? yes
Warning: Permanently added 'github.com' (ED25519) to the list of known hosts.
Hi jomikk! You've successfully authenticated, but GitHub does not provide shell access.
```

repeat check:
```
$ ssh -i ~/.ssh/id-jomikk-github -T git@github.com

Hi jomikk! You've successfully authenticated, but GitHub does not provide shell access.
```

Next, do:

``` 
$ (test -f ~/.ssh/config || touch ~/.ssh/config) && vi ~/.ssh/config
```

and add content to **~/.ssh/config**:

Host github.com
  Hostname github.com
  IdentityFile ~/.ssh/id-jomikk-github
  IdentitiesOnly yes

без этих настроек, будет ошибка при клонировании закрытых репозиториев:

```
$ git clone git@github.com:jomikk/notes-by.git ./jomikk/notes-by

Cloning into 'notes-by'...
git@github.com: Permission denied (publickey).
fatal: Could not read from remote repository.

Please make sure you have the correct access rights and the repository exists.
```

Можно сделать аналогичные настройки для всех необходимых хостов.

Файл конфигурации лучше скрыть от глаз других пользователей машины установив права доступа 600 и убедиться, что файл принадлежит вашему пользователю:

chmod 600 ~/.ssh/config

chown $USER ~/.ssh/config

Подробная информация о доступных опциях файла конфигурации доступна в man ssh_config.

good of link: https://habr.com/ru/articles/802179/


#### [https://github.com/jomikk/notes-by]

```
$ cd && cd Development/Repo/github.com/

$ git clone git@github.com:jomikk/notes-by.git ./jomikk/notes-by

Cloning into 'notes-by'...
remote: Enumerating objects: 312, done.
remote: Counting objects: 100% (312/312), done.
remote: Compressing objects: 100% (251/251), done.
remote: Total 312 (delta 63), reused 296 (delta 49), pack-reused 0 (from 0)
Receiving objects: 100% (312/312), 21.79 MiB | 10.15 MiB/s, done.
Resolving deltas: 100% (63/63), done.

$ cd && cd Development/Repo/github.com/jomikk/notes-by

$ git config user.name jomikk
$ git config user.email jomikk2706@gmail.com
```

Add new and commit:
```
$ cd && cd Development/Repo/github.com/jomikk/notes-by 

$ git status

$ git add -A
   
$ git commit -am  "add notes by onboarding qa"

$ git push

$ gitk --all
```

Add content to **~/.bashrc**:

```
# notes-by to git it is - add and commit all, push
alias ntg=cd && cd Development/Repo/github.com/jomikk/notes-by && git add -A && git commit -am  "add notes by onboarding qa" &&  git push
alias ctg=cd && cd Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/.jomikk/ && cp -r *.* ~/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/tasks/
```

Reload **.bashrc** with 

```
source ~/.bashrc
```

#### [https://github.com/postgres/postgres]

```
$ cd && cd Development/Repo/github.com/

$ git clone git@github.com:postgres/postgres.git ./postgres/postgres

$ cd postgres//postgres/
```

Add patch:
```
$ git checkout -B global-unique-index 85d8b30724c0fd117a683cc72706f71b28463a05 -f
$ git checkout -B global-unique-index 8c76a556658ddb56e33be5507131874776c00907 -f

Все теги на текущей ветке
$ git tag --merged global-unique-index

 -- $ git checkout -B REL_15_STABLE origin/REL_15_STABLE -f


собрем для проверки перед вливанием патча:
$ ./../configure --prefix=/home/jomikk/Development/Postgres/15b/ --without-readline --without-zlib --without-icu 

--disable-thread-safety 

$ make CFLAGS='-std=c11'


$ make

$ git apply --check /home/jomikk/Development/Postgres/Patch/global-unique-index/highgo.ca/*.patch

Применить с разрешением конфликтов
$ git apply --3way /home/jomikk/Development/Postgres/Patch/global-unique-index/highgo.ca/*.patch


$ ./../configure --prefix=/home/jomikk/Development/Postgres/15b/ --without-readline --without-zlib --without-icu


```
Add content to **~/.bashrc**:

```
$ alias pgpro='cd && cd /Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/'
```

Reload **.bashrc** with 

```
source ~/.bashrc
```


<!-- ============================================================================================================== -->
<!-- ============================================================================================================== -->

## GitLab

[PostgresPro git-flow](https://confluence.postgrespro.ru/display/DEV/PostgresPro+git-flow)

[Инструкция по мёрджу задач и ваниллы](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=131203192)

[Инструкции по работе с GitLab и GitHub](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=239253333)

Репозитории:

[Проекты devops направлений](https://git.postgrespro.ru/devops)

[Репозиторий тестов для Postgres Pro/PostgreSQL и скрипты для их запуска.](https://git.postgrespro.ru/automation/pg-tests)

[Проекты автоматизации тестирования](https://git.postgrespro.ru/test-automation)

> [tests-common](https://git.postgrespro.ru/test-automation/tests-common), видеообзор фреймворка - https://nextcloud.postgrespro.ru/f/1537660


[Инструменты автоматизации](https://git.postgrespro.ru/automation)

[Инструменты тестирования](https://git.postgrespro.ru/qa)

#### SSH Keygen

Get access to the GitLab repository

```
$ ssh-keygen -C "i.mikhaylovskiy gitlab" -f id-mikhaylovskiy-gitlab -t rsa -b 4096
```

add key pub ~/.ssh/id-mikhaylovskiy-gitlab.pub to https://git.postgrespro.ru/-/user_settings/ssh_keys push [Add new key], check:

```
$ ssh -i ~/.ssh/id-mikhaylovskiy-gitlab -T git@git.postgrespro.ru
Welcome to GitLab, @i.mikhaylovskiy!
```

Next, do:
```
$ (test -f ~/.ssh/config || touch ~/.ssh/config) && vi ~/.ssh/config
```
and add content to **~/.ssh/config**:

```text
Host git.postgrespro.ru
  Hostname git.postgrespro.ru
  IdentityFile ~/.ssh/id-mikhaylovskiy-gitlab
  IdentitiesOnly yes
```  
else error clone:
```
$ git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git

loning into 'postgrespro'...
(git@git.postgrespro.ru) Password: 
```

#### [https://qa.l.postgrespro.ru/vm/servers]

Info: Личные ключи из гитлаба раскладываются на фермы автоматом после добавление в группу qa ldap

```
$ ssh -i ~/.ssh/id-mikhaylovskiy-gitlab -T tester@el1

The authenticity of host 'el1 (192.168.24.132)' can't be established.
ED25519 key fingerprint is SHA256:RB9K5j+ZnqRDrHE4ttSCCYGTAihokatZC1N1jac0A6I.
This key is not known by any other names.
Are you sure you want to continue connecting (yes/no/[fingerprint])? yes
Warning: Permanently added 'el1' (ED25519) to the list of known hosts.
tester@el1's password: 
```

Не срабатывает по заявленному!!!

//ssh-keygen -y -f ~/.ssh/id-tester  > ~/.ssh/id-tester.pub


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

Выполнение одиночных команд без интерактивности.
Если необходимо выполнить команду и получить текстовый вывод, 
TTY не нужен и даже может мешать, поэтому используем ключ -T.

```bash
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
# Из ВМ можно запустить скрипт:
~/upload/pgpro-build.sh
```


#### Get pronode, proup.

Readme [pronode](https://git.postgrespro.ru/devops/public-tools/pronode/-/blob/main/README.md)
Readme [proup](https://git.postgrespro.ru/devops/public-tools/proup/-/blob/main/README.md)

[Настройка](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=235537074) proup и pronodе 
для быстрой установки продуктов на виртуальных машинах.

Для сборки утилит необходим Go.

```bash
# Проблема с доступом к репозиторию пакетов из-за блокировок.
# sudo dnf install go

# Удалить,если установлен gcc-go (Fedora, RHTL, REDOS)
# sudo dnf remove golang

# Скачать и установить официальный Go как пакет.
cd /tmp
wget https://go.dev/dl/go1.24.1.linux-amd64.tar.gz
sudo tar -C /usr/local -xzf go1.24.1.linux-amd64.tar.gz

# Добавить в PATH (для текущей сессии) и для постоянного использования добавьте в ~/.bashrc
export GOROOT=/usr/local/go >> ~/.bashrc
export PATH=$PATH:$GOROOT/bin >> ~/.bashrc

# Проверить версию
go version
```

Клонирование и сборка утилит:

```bash
export repo=~/repo
export hub=git.postgrespro.ru 
export project=devops/public-tools/pronode

cd ${repo} && (

  test -d ./${hub}/${project} || git clone git@${hub}:${project}.git ./${hub}/${project}
  
  cd ${hub}/${project} && (
    # ! Need UDP for: git fetch 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f origin/main
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    echo "install ..."
    make -sj$(nproc) all
    
    sudo cp pronode /usr/local/bin/

  )
)
```

```bash
export repo=~/repo
export hub=git.postgrespro.ru 
export project=devops/public-tools/proup

cd ${repo} && (

  test -d ./${hub}/${project} || git clone git@${hub}:${project}.git ./${hub}/${project}
  
  cd ${hub}/${project} && (
    # ! Need UDP for: git fetch 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f origin/main
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    echo "install ..."
    make -sj$(nproc) all
    
    sudo cp ./bin/proup /usr/local/bin/

  )
)
```


Pronode: https://git.postgrespro.ru/devops/pronode

Proup:   https://git.postgrespro.ru/devops/proup

[confluence build pronode](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=228096236)

```
$ cd && cd Development/Repo/git.postgrespro.ru

$ git clone git@git.postgrespro.ru:devops/public-tools/pronode.git ./devops/public-tools/pronode
$ git clone git@git.postgrespro.ru:devops/public-tools/proup.git ./devops/public-tools/proup
```

```
$ sudo dnf install go
```

```
$ cd && cd Development/Repo/git.postgrespro.ru/devops/public-tools/pronode
$ git tag --list
v1.15.0
v1.16.0
v1.17.0
v1.18.0
v1.19.0
v1.19.1
$ git checkout v1.19.1
$ git branch --list
* (HEAD detached at v1.19.1)
  main
$
$ make

clean /home/jomikk/Development/Repo/git.postgrespro.ru/devops/public-tools/pronode//bin
build pronode...
go build  -ldflags "-X git.postgrespro.ru/devops/pronode/internal/version.Version=v1.19.1" -o /home/jomikk/Development/Repo/git.postgrespro.ru/pronode//bin/pronode git.postgrespro.ru/devops/pronode/cmd/pronode
go: downloading github.com/spf13/cobra v1.8.0
go: downloading github.com/go-playground/validator v9.31.0+incompatible
<...>

$ cd bin
$ ll
-rwxr-xr-x 1 jomikk jomikk 14800053 Jul 18 16:06 pronode
$ ./pronode --version
pronode version v1.19.1
$ 
```

```
$ cd && cd Development/Repo/git.postgrespro.ru/devops/public-tools/proup
$ git tag --list
v0.1.0
v0.1.1
v0.2.0
v1.0.0
v1.1.0
v1.1.1
v2.0.0
v2.0.1
v2.1.0
v2.2.0

$ git checkout v2.2.0
$ make

clean /home/jomikk/Development/Repo/git.postgrespro.ru/devops/public-tools/proup//bin
build proup...
go build  -ldflags "-X git.postgrespro.ru/devops/proup/internal/version.Version=v2.2.0" -o /home/jomikk/Development/Repo/git.postgrespro.ru/devops/public-tools/proup//bin/proup git.postgrespro.ru/devops/proup/cmd/proup
go: downloading golang.org/x/exp v0.0.0-20240205201215-2c58cdc269a3
go: downloading github.com/c2h5oh/datasize v0.0.0-20231215233829-aa82cc1e6500
go: downloading golang.org/x/crypto v0.19.0
<...>

$ cd bin
$ ll
total 11744
-rwxr-xr-x 1 jomikk jomikk 12024054 Jul 21 09:50 proup

$ ./proup --version
proup version v2.2.0
$
```
Done!

```
$ git log --graph --decorate --oneline
* b597ae6cc12 (HEAD -> master, origin/master, origin/HEAD) Add a test harness for the binary heap code.
* daf9bdc47d1 Fix PQport to never return NULL unless the connection is NULL.
* b8926a5b4bb Remove assertion from PortalRunMulti
* 26cc96d4521 doc: Add note about how to use pg_overexplain.
* afa5c365ec5 Remove duplicate line
* 74a3fc36f31 Split regression tests for TOAST compression methods into two files
* a493e741d32 Fix inconsistent LWLock tranche names for MultiXact*
* f6ffbeda00e doc: Add example file for COPY
<...>
```

#### [pronode](git.postgrespro.ru/pronode)

Использование pronode для создания машинок в качестве тестовых стендов 
https://confluence.postgrespro.ru/pages/viewpage.action?pageId=228096236

 ```
$ cd ~/.ssh
```
Ключ для доступа к ВМ, который будем добавлять в ОС при создании.
 ```
$ ssh-keygen -C "i.mikhaylovskiy proxmox" -f id-mikhaylovskiy-proxmox -t rsa -b 4096
```

By file of redmi git.postgrespro.ru/devops/public-tools/pronode/README.org
 ```
$ cd && cd Development/Repo/git.postgrespro.ru/devops/public-tools/pronode/bin

$ ./pronode config generate >~/.config/pronode.yaml
```
$ kwrite ~/.config/pronode.yaml &

[Шаблоны машин для pronode](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=262100794)
 ```
$ ./pronode config check

No errors found in configuration
```
Если указать пользователя proxmox без домена, на момент написания заметки - @FreeIPA, будет:
 ```
$ ./pronode create jomikk_proxmox tplvm1=1
failed to initialize Proxmox client: 401 authentication failure
```
Need into config> user: "i.mikhaylovskiy@FreeIPA", then:
 ```
$ ./pronode create jomikk_proxmox tplvm1=1
New inventory: jomikk_proxmox-6tvqmhxzrfeugqeloeafhvdadgzamoen
time=2025-07-20T16:20:40.376+03:00 level=ERROR msg="Failed to create VM: all 3 attempts to create VM failed: failed to clone VM: vm 'id-23229491' not found" inventoryID=6tvqmhxzrfeugqeloeafhvdadgzamoen template=tplvm1 instanceID=1
failed to create VM: all 3 attempts to create VM failed: failed to clone VM: vm 'id-23229491' not found
No VMs created
failed to create some VMs

$ 
$ ./pronode list vms -p jomikk_proxmox -i jomikk_proxmox-6tvqmhxzrfeugqeloeafhvdadgzamoen
No VMs found
```

Ошибка была от указания параметра config:
 ```
  # в каком пуле создавать VM
  resource_pool: our_team_pool
```
```
$ ./pronode create jomikk_proxmox tplvm1=1
New inventory: jomikk_proxmox-d4on0anbutmnpfm35vjonyowgnotkrdo
time=2025-07-20T16:35:56.061+03:00 level=ERROR msg="Failed to create VM: all 3 attempts to create VM failed: failed to configure VM: 500 disk 'scsi0' does not exist" inventoryID=d4on0anbutmnpfm35vjonyowgnotkrdo template=tplvm1 instanceID=1
failed to create VM: all 3 attempts to create VM failed: failed to configure VM: 500 disk 'scsi0' does not exist
No VMs created
failed to create some VMs
$ 
```

Ошибка была от указания параметра config:
```
  # Имя устройства корневого диска со стороны Proxmox. Если не задано, по умолчанию используется virtio0
  # Параметр необходим для изменения размера диска под заданное значение
  device_name: scsi0
```
```
$ ./pronode create jomikk_proxmox tplvm1=1
New inventory: jomikk_proxmox-w8pveagjima28j8s2y8nd4ydko55pn3m
time=2025-07-20T16:41:12.158+03:00 level=ERROR msg="Failed to run operations: failed to read ssh key from file \"5675lktkrkjp6op6okjpop67\": open 5675lktkrkjp6op6okjpop67: no such file or directory" inventoryID=w8pveagjima28j8s2y8nd4ydko55pn3m template=tplvm1 instanceID=1 vmID=39156081
failed to run operations: failed to read ssh key from file "5675lktkrkjp6op6okjpop67": open 5675lktkrkjp6op6okjpop67: no such file or directory
PARTIALLY created 1 VMs:
 - VM "host-by-tplvm1-1" (VmID 39156081) has IPs: 10.5.53.6 (initialization failed) (Тест jomikk, pronode создает ВМ)

failed to create some VMs
$ 
```
update option:
```
  # Публичный SSH-ключ, который следует добавить пользователю
  ssh_key: "~/.ssh/id-mikhaylovskiy-proxmox.pub"
```

```
$ ./pronode create jomikk_proxmox tplvm1=1

New inventory: jomikk_proxmox-egrvdrvilqqglziv1dsll7bl6pukspwm
Successfully created 1 VMs:
 - VM "host-by-tplvm1-1" (VmID 34417251) has IPs: 10.5.51.96 (Тест jomikk, pronode создает ВМ)

$ ./pronode list vms -p jomikk_proxmox -i jomikk_proxmox-egrvdrvilqqglziv1dsll7bl6pukspwm

VMs:
 - VM "host-by-tplvm1-1" (VmID 34417251) has IPs: 10.5.51.96 (Тест jomikk, pronode создает ВМ)
```

```
$ ssh -i ~/.ssh/id-mikhaylovskiy-proxmox jomikk@10.5.51.96
The authenticity of host '10.5.51.96 (10.5.51.96)' can't be established.
ED25519 key fingerprint is SHA256:5ee9yvTHBGb0y650U55VJM1cAEQKNxKKnom2nV0KV8I.
This key is not known by any other names.
Are you sure you want to continue connecting (yes/no/[fingerprint])? yes
Warning: Permanently added '10.5.51.96' (ED25519) to the list of known hosts.
Welcome to Ubuntu 22.04.3 LTS (GNU/Linux 5.15.0-138-generic x86_64)

 * Documentation:  https://help.ubuntu.com
 * Management:     https://landscape.canonical.com
 * Support:        https://ubuntu.com/advantage

  System information as of Sun Jul 20 08:00:02 PM UTC 2025

  System load:  0.138671875        Processes:              175
  Usage of /:   14.9% of 49.04GB   Users logged in:        0
  Memory usage: 3%                 IPv4 address for ens18: 10.5.51.96
  Swap usage:   0%


Expanded Security Maintenance for Applications is not enabled.

101 updates can be applied immediately.
To see these additional updates run: apt list --upgradable

<...>

jomikk@host-by-tplvm1-1:~$ 
```

```
$ ./pronode list vms -p jomikk_proxmox -i jomikk_proxmox-egrvdrvilqqglziv1dsll7bl6pukspwm
$ ./pronode destroy -i jomikk_proxmox-egrvdrvilqqglziv1dsll7bl6pukspwm
```

```
$ ./pronode list vms -p jomikk_proxmox -i jomikk_proxmox-xbipzjrvbatyfelxe7fsvyhx4nuwtjjc
$ ./pronode destroy -i jomikk_proxmox-xbipzjrvbatyfelxe7fsvyhx4nuwtjjc
```

SHORT:

```
$ pn

$ ./pronode create jomikk_proxmox tplvm1=1

$ ./pronode list vms -p jomikk_proxmox -i jomikk_proxmox-egrvdrvilqqglziv1dsll7bl6pukspwm

$ ./pronode destroy -i jomikk_proxmox-egrvdrvilqqglziv1dsll7bl6pukspwm
```
найти и дропнуть jomikk@10.5.55.138

New inventory: jomikk_proxmox-fh1w5jwpiyngtzp6rc1tbojwthafgzqr
Successfully created 1 VMs:
 - VM "host-by-tplvm1-1" (VmID 22874729) has IPs: 10.5.53.90 (Тест jomikk, pronode создает ВМ)


#### [proup](git.postgrespro.ru/proup)

```
$ cd && cd Development/Repo/git.postgrespro.ru/devops/public-tools/proup/bin && ./proup --version
```

```
$ ./../../pronode list vms -p jomikk_proxmox -i jomikk_proxmox-xbipzjrvbatyfelxe7fsvyhx4nuwtjjc
 - VM "host-by-tplvm1-1" (VmID 23900857) has IPs: 10.5.51.132 (Тест jomikk, pronode создает ВМ)
```

```
$ cat ~/.config/proup.yaml
config_version: 2
ssh:
    timeout: 30s
    retry_count: "3"
    user: root
    password: ""
    private_key: "/home/jomikk/.ssh/id-mikhaylovskiy-proxmox"
log:
    level: DEBUG
    target: 'stderr:'
inventory:
    - node-1: "10.5.51.132"
product:
    vanilla:
        type: postgresql
        version: 16
setup:
    vanilla16:
        node*:
            roles: vanilla
            set_hosts: false
```

```
$ ./proup config check 

$ ./proup install -s vanilla16
```
```
$ ssh -i ~/.ssh/id-mikhaylovskiy-proxmox jomikk@10.5.53.90

jomikk@host-by-tplvm1-1:~$ psql -U postgres -W
Password: 
```


SHORT:

```
$ pn

$ ./pronode create jomikk_proxmox tplvm1=1

$ ./pronode list vms -p jomikk_proxmox -i jomikk_proxmox-egrvdrvilqqglziv1dsll7bl6pukspwm

$ pu

$ vi ~/.config/proup.yaml

$ ./proup config check 

$ ./proup install -s vanilla16

$ ssh -i ~/.ssh/id-mikhaylovskiy-proxmox jomikk@10.5.51.132
```

#### [pg-tests](https://git.postgrespro.ru/automation/pg-tests)

```
$ cd && cd Development/Repo/git.postgrespro.ru
$ git clone git@git.postgrespro.ru:automation/pg-tests.git ./automation/pg-tests
```

#### [tests-common](https://git.postgrespro.ru/test-automation/tests-common)

```
$ cd && cd Development/Repo/git.postgrespro.ru
$ git clone git@git.postgrespro.ru:test-automation/tests-common.git ./test-automation/tests-common
```

#### [PostgresPro](https://git.postgrespro.ru/pgpro-dev/postgrespro)

```
$ cd && cd Development/Repo/git.postgrespro.ru
$ git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ./pgpro-dev/postgrespro
```

Перенос репозитория для тестирования из-за ошибки связанной с проблемой длинных путей для сокетов, 

```text

t/002_pg_upgrade.pl ..... 15/?
#   Failed test 'pg_upgrade_output.d/ removed after pg_upgrade success'
#   at t/002_pg_upgrade.pl line 505.
t/002_pg_upgrade.pl ..... 20/? # Looks like you failed 2 tests of 21.
t/002_pg_upgrade.pl ..... Dubious, test returned 2 (wstat 512, 0x200)
Failed 2/21 subtests

2025-11-13 10:08:48.902 MSK [131610] LOG:  starting PostgreSQL 18devel on x86_64-pc-linux-gnu, compiled by gcc-15 (GCC) 15.2.1 20250808 (Red Hat 15.2.1-1), 64-bit
2025-11-13 10:08:48.902 MSK [131610] LOG:  Unix-domain socket path "/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/bin/pg_upgrade/tmp_check/.s.PGSQL.20343" is too long (maximum 107 bytes)
2025-11-13 10:08:48.902 MSK [131610] WARNING:  could not create Unix-domain socket in directory "/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/bin/pg_upgrade/tmp_check"

```

```bash
git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ~/pg
```


#### [qa / utils](https://git.postgrespro.ru/qa/utils)

```
$ cd && cd Development/Repo/git.postgrespro.ru
$ git clone git@git.postgrespro.ru:qa/utils.git ./qa/utils
```

#### [Стандартные сборочные файлы Posgres Professional](https://git.postgrespro.ru/pgpro-pkg/makefiles)

```
$ cd && cd Development/Repo/git.postgrespro.ru
$ git clone git@git.postgrespro.ru:pgpro-pkg/makefiles.git ./pgpro-pkg/makefiles
```

#### [PostgresPro](https://git.postgrespro.ru/pgpro-dev/postgrespro)

```
$ cd && cd Development/Repo/github.com/
$ git clone git@github.com:postgrespro/rum.git ./postgrespro/rum
```

## IDE and Env.

### tmux.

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
set -g history-limit 50000      # 50 тысяч строк истории
set -g mouse on                 # Включить мышь для скроллинга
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




### psql.

**\l** - список баз данный

**\set ECHO_HIDDEN on** - показывать запрос при выполнении управляющих команд


### iucar/rstudio 

[Link](https://copr.fedorainfracloud.org/coprs/iucar/rstudio/)

Description

RStudio is an integrated development environment (IDE) for R. It includes a console, 
syntax-highlighting editor that supports direct code execution, as well as tools for plotting, history, 
debugging and workspace management.

Installation Instructions

The official build in Fedora will be retired due to the upstream decision to drop Qt builds. 
Development will continue here with the Electron build. To install from here, as always:

```
$ sudo dnf copr enable iucar/rstudio # enables this repo
$ sudo dnf install rstudio-desktop   # for RStudio Desktop
$ sudo dnf install rstudio-server    # for RStudio Server
```

Note that these packages conflict with the ones provided by Posit.

### PyCharm

[Download](https://www.jetbrains.com/pycharm/download/) by VPN

Do untar to path ~/Development/JetBrains/PyCharm/ to folder version /pycharm-community-2025.1.3.1

Чтобы добавить ярлык для запуска приложения в Fedora, 
нужно создать .desktop файл в каталоге `/usr/share/applications` или `~/.local/share/applications`. 
Этот файл содержит информацию о приложении, такую как его имя, команда для запуска и иконка. 
Затем вы сможете найти приложение в меню или закрепить его на панели.

PyCharm.desktop файл:

```
[Desktop Entry]
Name=PyCharm
Comment=PyCharm
Exec=/home/jomikk/Development/JetBrains/PyCharm/pycharm-community-2025.1.3.1/bin/pycharm.sh
Icon=/home/jomikk/Development/JetBrains/PyCharm/pycharm-community-2025.1.3.1/bin/pycharm.svg
Terminal=true
Type=Application
Categories=Application;Development;
```

Попытка запуска скрипта в фоне гасит и ИДЕ (надо понять что исправить):
Exec=/home/jomikk/Development/JetBrains/PyCharm/pycharm-community-2025.1.3.1/bin/pycharm.sh > ~/.pycharm_output 2>&1 &

```
$ cd ~/Development/JetBrains/
$
$ sudo updatedb
$
$ sudo locate -c "*"
899827
$
$ sudo locate "*" > pgpro-fedora-pycharm-locate-db-before-set-trial.txt
$
$ wc -l pgpro-fedora-pycharm-locate-db-before-set-trial.txt
899824 pgpro-fedora-pycharm-locate-db-before-set-trial.txt
```

```
$ cd ~/Development/JetBrains/PyCharm/pycharm-community-2025.1.3.1/bin
$ ./pycharm.sh
<Launch PY and set trial period of 30 deys...>
```

```
$ sudo updatedb
$
$ sudo locate -c "*"
906850
$
$ sudo locate "*" > pgpro-fedora-pycharm-locate-db-after-set-trial.txt
$
$ wc -l pgpro-fedora-pycharm-locate-db-after-set-trial.txt
906847 pgpro-fedora-pycharm-locate-db-after-set-trial.txt
```

Note: Add "{installation home}/bin" to your PATH environment variable so that you can start PyCharm from any directory.
```
$ cd && vi .bashrc
```

Add content to tail:
```
export PATH=$HOME/Development/JetBrains/PyCharm/pycharm-community-2025.1.3.1/bin:$PATH
```

Reload **.bashrc** with 
```
source ~/.bashrc
```

So that you can start PyCharm from any directory:
```
$ nohup pycharm.sh &
```

### CLion

```
$ cd /usr/share/applications && sudo touch CLion.desktop && sudo vi CLion.desktop
```

CLion.desktop файл:

```
[Desktop Entry]
Name=CLion
Comment=CLion
Exec=nohup /home/jomikk/Development/JetBrains/CLion/clion-2025.1.3/bin/clion.sh &
Icon=/home/jomikk/Development/JetBrains/CLion/clion-2025.1.3/bin/clion.svg
Terminal=true
Type=Application
Categories=Application;Development;
```

Add content to tail:
```
export PATH=$HOME//Development/JetBrains/CLion/clion-2025.1.3/bin/:$PATH
```

Терминал будет отпущен, можно использовать или закрыть:
```
$ nohup clion.sh &
```

### VSCode.

We currently ship the stable 64-bit VS Code for RHEL, Fedora, or CentOS based distributions in a yum repository.

Install the key and yum repository by running the following script:
```
$ sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc

$ echo -e "[code]\nname=Visual Studio Code\nbaseurl=https://packages.microsoft.com/yumrepos/vscode\nenabled=1\nautorefresh=1\ntype=rpm-md\ngpgcheck=1\ngpgkey=https://packages.microsoft.com/keys/microsoft.asc" | sudo tee /etc/yum.repos.d/vscode.repo > /dev/null
```
Then update the package cache and install the package using dnf (Fedora 22 and above):
```
$ dnf check-update

$ sudo dnf install code # or code-insiders
```

Долго стартует на Fedora.

### Oracle

https://oracle-internals.com/blog/

https://www.oracle.com/database/free/ to button [Get the container image]

#### Using the Full image
Starting an Oracle Database 23ai Free container
The Oracle Database 23ai Free Container Image contains a pre-built database, so the startup time is very fast. 
Fast startup can be helpful in CI/CD scenarios. To start an Oracle Database Free container, 
run the following command where,<oracle-db> can be any custom name for the container:

```
$ sudo dnf -y install podman

$ podman pull container-registry.oracle.com/database/free:latest


$ podman image list
REPOSITORY                                   TAG         IMAGE ID      CREATED       SIZE
container-registry.oracle.com/database/free  latest      98201d89c4b3  3 months ago  9.65 GB

$ podman run --name oracle23i -p 1521:1521 -e ORACLE_PWD=123456 container-registry.oracle.com/database/free:latest

$ podman exec oracle23i ./setPassword.sh 123456

$ podman ps -a
CONTAINER ID  IMAGE                                               COMMAND               CREATED      STATUS                PORTS                   NAMES
f315710a5ec7  container-registry.oracle.com/database/free:latest  /bin/bash -c $ORA...  5 hours ago  Up 5 hours (healthy)  0.0.0.0:1521->1521/tcp  oracle23i

$ podman stop f315710a5ec7

$ podman start f315710a5ec7

$ podman rm oracle23i
```

For IDE to Connect

host localhost
SID FREE
Authentification SYSDBA
User SYS
Pass 123456

### MS Sql Server

```
$ podman pull mcr.microsoft.com/mssql/server:2025-latest
```


## Фермы в ППГ

[Интерфейс фабрики ВМ для тестирования](https://qa.l.postgrespro.ru/)

### SSH.

[Conf: Подключение и работа с фермами](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249666465)

Личные (публичные) ключи из GitLab раскладываются на фермы автоматически для всех пользователей из группы qa ldap.

Подключится к одной из ферм под общим юзером tester (<> = 1 | 3 | 4 | 5), 
свои ВМ - лучше на 4,5 и поднимаются виртуалки ежедневно для прогонов на Jenkins,
если подключение отсутвует, значит проблема с доменной политикой нет участия в qa ldap.

Надо сдублировать доступы в такую же группу openldap 
(сервисы, где это необходимо, еще не переехали на ипу)

Check:
```
$ ssh -i ~/.ssh/id-mikhaylovskiy-gitlab -T git@git.postgrespro.ru
Welcome to GitLab, @i.mikhaylovskiy!
$ 
$ ssh -i ~/.ssh/id-mikhaylovskiy-gitlab -T tester@tstfrm1.l.postgrespro.ru
Linux tstfrm1 6.1.0-31-amd64 #1 SMP PREEMPT_DYNAMIC Debian 6.1.128-1 (2025-02-07) x86_64

########################################################################
## NOTE: This server is under http://ansible.com/ control.
##       All your local changes will be reverted and lost!
##       For permanent modifications please contact:
##           mailto: admin@postgrespro.ru
########################################################################

The programs included with the Debian GNU/Linux system are free software;
the exact distribution terms for each program are described in the
individual files in /usr/share/doc/*/copyright.

Debian GNU/Linux comes with ABSOLUTELY NO WARRANTY, to the extent
permitted by applicable law.
```

Add content to **~/.ssh/config**:
```
Host tstfrm1
  Hostname tstfrm1.l.postgrespro.ru
  User tester
  IdentityFile ~/.ssh/id-mikhaylovskiy-gitlab
  IdentitiesOnly yes
  
Host tstfrm3
  Hostname tstfrm3.l.postgrespro.ru
  User tester
  IdentityFile ~/.ssh/id-mikhaylovskiy-gitlab
  IdentitiesOnly yes
 
Host tstfrm4
  Hostname tstfrm4.l.postgrespro.ru
  User tester
  IdentityFile ~/.ssh/id-mikhaylovskiy-gitlab
  IdentitiesOnly yes
 
Host tstfrm5
  Hostname tstfrm5.l.postgrespro.ru
  User tester
  IdentityFile ~/.ssh/id-mikhaylovskiy-gitlab
  IdentitiesOnly yes
```
Then connect is easy:
```
$ ssh tstfrm4
```

Забрать что-то с фермы:
```
$ export frmfile=/home/tester/pg-tests/reports/report-vardan--debian-12-10010_stub_test_2025-03-07-07-18-03.html
$ scp tstfrm5:$frmfile ~/Downloads 
report-vardan--debian-12-10010_stub_test_2025-03-07-07-18-03.html           100%   32KB 633.6KB/s   00:00    
``` 

Параметры фермы:
```
$ free --giga
$ cat /proc/cpuinfo | grep "physical id"
```

### Tunnel to VM on farm.

На ферме создаем туннель:
```
ssh -Nf -L 0.0.0.0:25069:127.0.0.1:22 test@<ip созданной на ферме ВМ>
```

Закрыть туннель:

```
$ ps aux | grep [2]5069
tester    637303  0.0  0.0  14184  3544 ?        Ss   23:12   0:00 ssh -Nf -L 0.0.0.0:25069:127.0.0.1:5432 test@192.168.122.155

$ kill -9 637303
```

На рабочем ноутбуке или в приложении, например dbeaver настроим доступ по ssh:
```
ssh -p 22069 test@tstfrm5.l.postgrespro.ru
```
Аутоидентификация по парлю без ключа: (User, Pass) = (test,TestPass1), 
**tstfrm5.l.postgrespro.ru** - общедоступное имя сервера фермы на которой создали туннель.

Можно установить sshpass

```bash
sudo dnf -y install sshpass
```


### Virsh.

Для управления виртуальными машинами на фермах использется утилита
**virsh** для командной строки Linux, предназначенная  и гипервизорами KVM и Xen.

[Man virsh](https://manpages.ubuntu.com/manpages/oracular/en/man1/virsh.1.html)

Часто используемые команды на ферме или кластере ВМ:
```
$ virsh list или $ vl - список ВМ

$ vssh <имя ВМ> - подключится к ВМ

$ virsh destroy <имя ВМ> или $ vd <имя ВМ> - "убить" ВМ
```

### User environment.

На любой ферме работать только из своей домашней директорию.

Создать личную директорию **/pgpro/<и.фамилия>**:
```
$ mkdir /pgpro/i.mikhaylovskiy
```

Перейти в личную директорию.
```
$ cd /pgpro/i.mikhaylovskiy
```
Склонировать репозиторий pg-tests из Gitlab по протоколу HTTP в личную директорию:
```
$ git clone https://git.postgrespro.ru/automation/pg-tests.git ./pg-tests
```

### Using the pg-tests.

```
$ cd /pgpro/i.mikhaylovskiy/pg-tests
```

#### Only VM

Команда, чтобы просто поднять ВМ (не пугаться, в конце вылезет ошибка т.к. не указаны ключевые флаги):
```
$ ./testrun.py --target <название ОС> --keep --vm_prefix=<имя ВМ>
```
Пример создания ВМ:
```
./testrun.py --target ubuntu-25.04 --keep --vm_prefix=jomikk-ubuntu-25.04
```

Посмотреть статус своих ВМ:
```
$ vl | grep jomikk
 127666   jomikk-ubuntu-25.04--ubuntu-25.04-16644   running
```
Зайти на созданную ВМ
```
vssh jomikk-ubuntu-25.04--ubuntu-25.04-16644
```
Разрушим ВМ:
```
$ virsh destroy jomikk-ubuntu-25.04--ubuntu-25.04-16644
```

Соберем ПГ на ВМ (не ферме)
```
test@ubuntu-2504:~/pgpro$ git clone https://git.postgrespro.ru/pgpro-dev/postgrespro.git
Cloning into 'postgrespro'...
Username for 'https://git.postgrespro.ru': i.mikhaylovskiy
Password for 'https://i.mikhaylovskiy@git.postgrespro.ru': 
remote: Enumerating objects: 2075279, done.
remote: Counting objects: 100% (2075276/2075276), done.
remote: Compressing objects: 100% (278020/278020), done.
remote: Total 2075279 (delta 1786426), reused 2074647 (delta 1785935), pack-reused 3 (from 1)
Receiving objects: 100% (2075279/2075279), 1.00 GiB | 47.31 MiB/s, done.
Resolving deltas: 100% (1786426/1786426), done.

test@ubuntu-2504:~/pgpro$ cd postgrespro/
test@ubuntu-2504:~/pgpro/postgrespro$ 

test@ubuntu-2504:~/pgpro/postgrespro$ git checkout -B std-17.5.1-release std-17.5.1-release
Switched to a new branch 'std-17.5.1-release'
test@ubuntu-2504:~/pgpro/postgrespro$ git branch --list
  master
* std-17.5.1-release
test@ubuntu-2504:~/pgpro/postgrespro$ 
test@ubuntu-2504:~/pgpro/postgrespro$ mkdir /home/test/pgpro/deploy
test@ubuntu-2504:~/pgpro/postgrespro$ mkdir build && cd build
test@ubuntu-2504:~/pgpro/postgrespro/build$ 

$ sudo apt install flex
$ sudo apt install bison 
sudo apt install make

$ ./../configure --prefix=/home/test/pgpro/deploy --without-readline --without-zlib --without-icu
<stdout process>

$ make
<stdout process>

запустить параллельное регрессионное тестирование после сборки, но до инсталляции
test@ubuntu-2504:~/pgpro/postgrespro/build$ make check
<stdout process>

# All 227 tests passed.
make[1]: Leaving directory '/home/test/pgpro/postgrespro/build/src/test/regress'
test@ubuntu-2504:~/pgpro/postgrespro/build$ 

$ make install

test@ubuntu-2504:~/pgpro/postgrespro/build$ cd ../../deploy/bin

Если установить так --auth=md5, а в конфиге pg_hba.conf не совпадает, то будет ошибка, лучше опустить. 
test@ubuntu-2504:~/pgpro/deploy/bin$ ./initdb -D /home/test/pgpro/data --username='test' --pwfile=".pgpass"

test@ubuntu-2504:~/pgpro/deploy/bin$ ./pg_ctl -D /home/test/pgpro/data -l logfile start
waiting for server to start.... done
server started

test@ubuntu-2504:~/pgpro/deploy/bin$ ps aux | grep "post"
test       16713  0.0  0.5 163844 19048 ?        Ss   14:00   0:00 /home/test/pgpro/deploy/bin/postgres -D /home/test/pgpro/data
test       16714  0.0  0.0 163980  3200 ?        Ss   14:00   0:00 postgres: checkpointer 
test       16715  0.0  0.1 163996  3920 ?        Ss   14:00   0:00 postgres: background writer 
test       16717  0.0  0.2 163844  7476 ?        Ss   14:00   0:00 postgres: walwriter 
test       16718  0.0  0.1 165416  6048 ?        Ss   14:00   0:00 postgres: autovacuum launcher 
test       16719  0.0  0.1 165424  5532 ?        Ss   14:00   0:00 postgres: logical replication launcher 
test       16727  0.0  0.0   6768  2580 pts/0    S+   14:01   0:00 grep --color=auto post

test@ubuntu-2504:~/pgpro/deploy/bin$  ./psql -U test -d postgres
psql (17.5)
Type "help" for help.

postgres=# select version();
                                             version                                              
--------------------------------------------------------------------------------------------------
 PostgreSQL 17.5 on x86_64-pc-linux-gnu, compiled by gcc (Ubuntu 14.2.0-19ubuntu2) 14.2.0, 64-bit
(1 row)

postgres=# \q
test@ubuntu-2504:~/pgpro/deploy/bin$ 
test@ubuntu-2504:~/pgpro/deploy/bin$  cd ../../postgrespro/build

test@ubuntu-2504:~/pgpro/postgrespro/build$ make installcheck
<stdout process>
# All 227 tests passed.
make[1]: Leaving directory '/home/test/pgpro/postgrespro/build/src/test/regress'
test@ubuntu-2504:~/pgpro/postgrespro/build$ 


Tap-tests

test@ubuntu-2504:~/pgpro/postgrespro/build$ sudo cpan IO::Pty
<stdout process>
 ./Build install  -- OK
test@ubuntu-2504:~/pgpro/postgrespro/build$ sudo cpan Test::More
test@ubuntu-2504:~/pgpro/postgrespro/build$ sudo cpan IPC::Run

test@ubuntu-2504:~/pgpro/postgrespro/build$ ./../configure --prefix=/home/test/pgpro/deploy --without-readline --without-zlib --without-icu --enable-tap-tests
<stdout process>

test@ubuntu-2504:~/pgpro/postgrespro/build$ make
<stdout process>

https://postgrespro.ru/docs/postgresql/17/regress-tap
test@ubuntu-2504:~/pgpro/postgrespro/build$ PG_TEST_NOCLEAN=1 make -C src/bin/pg_dump check
<stdout process>
# +++ tap check in src/bin/pg_dump +++
t/001_basic.pl .................. ok    
t/002_pg_dump.pl ................ ok      
t/003_pg_dump_with_server.pl .... ok   
t/004_pg_dump_parallel.pl ....... ok   
t/005_pg_dump_filterfile.pl ..... ok     
t/010_dump_connstr.pl ........... ok    
t/020_dump_pg_role_password.pl .. ok   
All tests successful.
Files=7, Tests=10039, 15 wallclock secs ( 0.26 usr  0.06 sys +  3.48 cusr  4.02 csys =  7.82 CPU)
Result: PASS
make: Leaving directory '/home/test/pgpro/postgrespro/build/src/bin/pg_dump'

https://postgrespro.ru/docs/postgresql/17/regress

```

```
CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=function -fno-sanitize=nonnull-attribute -fstack-protector" \
LDFLAGS='-fsanitize=address -fsanitize=undefined -static-libasan' \
./configure --enable-tap-tests --enable-debug --enable-cassert --quiet



export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1
export CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=nonnull-attribute -fstack-protector"
export CFLAGS="-fsanitize=address"
export LDFLAGS='-fsanitize=address -static-libasan -fsanitize=undefined -static-libasan'
export LIBS='-ldl'
./../configure --enable-tap-tests --enable-debug --enable-cassert --without-readline --without-zlib --without-icu >/dev/null 

LIBS='-ldl' make -j4 -s && make -j4 -s -C contrib && make check


chmod a+x ~/pgpro/utils/combinator.py
echo "fsync = off
client_min_messages = log
log_min_messages = notice
log_min_error_statement = log
log_connections = on
log_disconnections = on
log_line_prefix = '%m|%u|%d|%c|'
log_statement = 'all'
log_autovacuum_min_duration = 0" > /tmp/extra.conf

for i in $(seq 100); do
    echo "iteration $i"; date;
    rm /tmp/combinator/*;
    NO_TEMP_INSTALL=1 TEMP_CONFIG=/tmp/extra.conf EXTRA_REGRESS_OPTS="--launcher=~/pgpro/utils/combinator.py" make check > check.log 2>&1;
    sleep 3;
    if coredumpctl || grep '\(: runtime error:\|AddressSanitizer\)' -r src/test/regress/log/; then
        echo "FAIL"; break;
    fi;
done; echo -e "\007"



```

c



### + Test

$ ./testrun.py --target <название ОС> --test tests/stub_test.py --product_name postgrespro --product_version 16 --product_edition ent --product_milestone alpha --clean --keep --export --vm_prefix=<имя ВМ>
- полная команда для запуска машинки (обязательно посмотреть значение флагов )

./testrun.py --target ubuntu-25.04 \
             --product_name postgrespro \
             --product_version 13 \
             --product_edition ent \
             --product_milestone alpha \
             --clean --vm_prefix=artyom \
             --test tests/stub_test.py \
             --keep




./testrun.py --target ubuntu-25.04 --keep --vm_prefix=jomikk-ubuntu-25.04
Название ОС брать из директории /pgpro/templates (на всех фермах в одном месте)


Полезный ресурс, для быстрого просмотра статуса тестовых заданий http://bldfrm5.dev.postgrespro.ru/cgi-bin/teststatus



### Cанитайзеры UBSan, ASan

**UBSan** (Undefined Behavior Sanitizer) - санитайзер добавляемый на этапе компиляции, 
ловящий разного рода переполнения значений переменных и прочие моменты когда программы могут повести себя неопределенным образом.

Встроен в gcc и в clang

https://clang.llvm.org/docs/UndefinedBehaviorSanitizer.html

https://developers.redhat.com/blog/2014/10/16/gcc-undefined-behavior-sanitizer-ubsan/

Как использовать
При конфигурации указать -fsanitize=undefined в переменной окружения CFLAGS. 

Нюансы использования:

UBSan срабатывает на ситуацию, когда функциям memcpy и ей подобным передают NULL в качестве указателя, 
в том числе и в случаях когда помимо пустого указателя передается еще и нулевая длинна. 
Такое поведение происходит в  постгресе где-то в десятке мест. 

Вроде как в криминала в этом нету. В срабатывании [SDL-28](https://jira.postgrespro.ru/browse/SDL-28) - UBSan: print.c:927:4: 

runtime error: null pointer passed as argument 1, which is declared to never be null 

Сделать  можно найти патчи для 11й и 12й версией постгреса, которые эти срабатывания отключают. 

**ASan** AddressSanitizer https://github.com/google/sanitizers/wiki/AddressSanitizer. 

В современной нам ситуации входит в состав llvm и gcc.

Для того чтобы с ним собрать постгрес надо на этапе конфигурации установить переменную окружения CFLAGS="-fsanitize=address". 
После этого следует запустить собранный постгрес с какой-то нагрузкой (регрессионными тестами или фаззингом) 
и он сам упадет в тот момент, когда санитайзер чего-нибудь поймает.

По какой-то причине при сборке с ASan необходимо так же указать в переменной окружения LIBS='-ldl', 
только после этого оно согласилась собираться. Надо будет исследовать почему так. 

См. [SDL-43](https://jira.postgrespro.ru/browse/SDL-43) - неопределённая ссылка на символ «dlsym@@GLIBC_2.2.5» Сделать

Про запуски с ASan см.  [SDL-11](https://jira.postgrespro.ru/browse/SDL-11) - Анализ средствами ASan Сделать

**Sanitizers (Archived)** 

https://github.com/google/sanitizers

Попробовать как финал онбординга, как доп. инструмент утечек памяти.

### Valgrind.

[Веб сайт](https://valgrind.org/)

[Valgrind в Ванилле и в Постгрес Про](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=158728580)

Установка:
```
sudo apt install valgrind
```

Просим valgrind запустить программу /usr/bin/echo с параметром hi с "пустым" инструментом (--tool=none). 
Это равносильно обычному выполнению /usr/bin/echo hi, только немного медленнее. 
И ещё валгринд выдал диагностические сообщения до и после выполнения програмы. 
Здесь 69561 это pid запущенного процесса /usr/bin/echo.
```
test@ubuntu-2504:~$ valgrind --tool=none /usr/bin/echo hi
==69561== Nulgrind, the minimal Valgrind tool
==69561== Copyright (C) 2002-2024, and GNU GPL'd, by Nicholas Nethercote et al.
==69561== Using Valgrind-3.24.0 and LibVEX; rerun with -h for copyright info
==69561== Command: /usr/bin/echo hi
==69561== 
hi
==69561== 
test@ubuntu-2504:~$ 
```

Если не указывать никаких инструментов, то valgrind использует memcheck:
```
test@ubuntu-2504:~$ valgrind /usr/bin/echo hi
==69564== Memcheck, a memory error detector
==69564== Copyright (C) 2002-2024, and GNU GPL'd, by Julian Seward et al.
==69564== Using Valgrind-3.24.0 and LibVEX; rerun with -h for copyright info
==69564== Command: /usr/bin/echo hi
==69564== 
hi
==69564== 
==69564== HEAP SUMMARY:
==69564==     in use at exit: 0 bytes in 0 blocks
==69564==   total heap usage: 31 allocs, 31 frees, 5,017 bytes allocated
==69564== 
==69564== All heap blocks were freed -- no leaks are possible
==69564== 
==69564== For lists of detected and suppressed errors, rerun with: -s
==69564== ERROR SUMMARY: 0 errors from 0 contexts (suppressed: 0 from 0)
test@ubuntu-2504:~$
```

Есть и другие инструменты: cachegrind, callgrind, massif и проч. 
Каждый инструмент проверяет своё, но обычно, когда говорят "запустить под валгриндом", без уточнений, 
то имеют в виду именно запуск с инструментом memcheck.

Memcheck обнаруживает, как минимум, ошибки двух классов в подопечной программе:
> обращение к памяти, которая явно недоступна;
> 
> принятие решений (ветвление) на основе мусора, прочитанного из неинициализированной памяти.

```
test@ubuntu-2504:~/pgpro/deploy/bin$ valgrind ./psql -U test -d postgres
==69656== Memcheck, a memory error detector
==69656== Copyright (C) 2002-2024, and GNU GPL'd, by Julian Seward et al.
==69656== Using Valgrind-3.24.0 and LibVEX; rerun with -h for copyright info
==69656== Command: ./psql -U test -d postgres
==69656== 
psql (17.5)
Type "help" for help.

postgres=# select version();
                                             version                                              
--------------------------------------------------------------------------------------------------
 PostgreSQL 17.5 on x86_64-pc-linux-gnu, compiled by gcc (Ubuntu 14.2.0-19ubuntu2) 14.2.0, 64-bit
(1 row)

postgres=# 
postgres=# 
postgres=# 
postgres=# \q
==69656== 
==69656== HEAP SUMMARY:
==69656==     in use at exit: 2,538 bytes in 121 blocks
==69656==   total heap usage: 297 allocs, 176 frees, 59,517 bytes allocated
==69656== 
==69656== LEAK SUMMARY:
==69656==    definitely lost: 14 bytes in 2 blocks
==69656==    indirectly lost: 0 bytes in 0 blocks
==69656==      possibly lost: 0 bytes in 0 blocks
==69656==    still reachable: 2,524 bytes in 119 blocks
==69656==         suppressed: 0 bytes in 0 blocks
==69656== Rerun with --leak-check=full to see details of leaked memory
==69656== 
==69656== For lists of detected and suppressed errors, rerun with: -s
==69656== ERROR SUMMARY: 0 errors from 0 contexts (suppressed: 0 from 0)
test@ubuntu-2504:~/pgpro/deploy/bin$ 

```


<!-- ============================================================================================================== -->
<!-- ============================================================================================================== -->

## Linux.

[Respite from the OOM killer](https://lwn.net/Articles/104179/)

### Utils

#### moreutils
Для использования ts (из пакета moreutils)
```bash
sudo dnf install moreutils -y
```

#### htop

```bash
sudo dnf install htop -y
```

#### System info.

```bash
cat /etc/*release
```


### Bash

Информацию о дисковом пространстве в удобном для чтения формате (например, в мегабайтах или гигабайтах).
```
df -h
```

Отображает размер указанной папки или файла
```
du -sh
```


### Git.

Глобальные настройки git на акаунт ППГ, локально под проекты по необходимости.

```
$ git config --global user.name i.mikhaylovskiy
$ git config --global user.email i.mikhaylovskiy@postgrespro.ru
```
 

### Kaspersky.

Установка антивируса на fedora linux, по гайду:
https://confluence.postgrespro.ru/pages/viewpage.action?pageId=206218590 
не проходит, требуются доп действия:
https://support.kaspersky.com/KLMS/8.2/ru-RU/165993.htm

Отключение SELinux.

Для работы Kaspersky Security 8 для Linux Mail Server на операционных системах CentOS, 
Red Hat Enterprise Linux и Rocky Linux необходимо отключить SELinux.

Чтобы отключить SELinux, выполните следующие действия:

1. Проверьте параметры запуска SELinux при загрузке системы. Для этого выполните команду:
```bash
cat /etc/selinux/config
```

2. Если параметр SELINUX имеет значение enforcing, отключить запуск SELinux при загрузке системы. 
Для этого в файле /etc/selinux/config указываем SELINUX=disabled вместо SELINUX=enforcing.

3. Проверьте текущее состояние SELinux. Для этого выполните команду:
```bash
sestatus
```

4. Если параметр SELinux status имеет значение enabled, отключить SELinux. Для этого выполните команду:
```bash
setenforce 0
```

SELinux будет отключен.

### Vim


```vim
List  buffer
:ls

Close current buffer
: bd [<or number buffer>]

Save and close buffer
:wbd

Move next and close current buffer
:bn|bd #
```

Launch terminal, do [Ctrl+w],[w] to jamp buffer 

```vim
: term

: below term

: below vertical term
```

Execute bash command with CLI vim

```vim
:! <bash command>
```

Import result from file to current buffer

```vim
:r <file>
```

```vim
:.-<relation number by cursor>r ! <bash command>
```

```vim
[i] pwd [home] v jjj [shift+:]!bash
```


1. Выделите строки: V
2. Скопируйте: y
3. Выполните в tmux: :!tmux send-keys -t session:window '%register' Enter

### Neovim

Hyperextensible Vim-based text editor: https://neovim.io

$ sudo dnf install nvim

$ nvim .bashrc

Add content:

```
alias c='clear'
alias p='PS1="$ "'

alias pn='cd && cd Development/Repo/git.postgrespro.ru/devops/public-tools/pronode/bin && ./pronode --version'
alias pu='cd && cd Development/Repo/git.postgrespro.ru/devops/public-tools/proup/bin && ./pronup --version'

export PM_PASS='$my_secret'
```

### speedtest-cli

Для проверки скорости интернета в Bash можно использовать утилиту speedtest-cli. 

Установка:
```
$ sudo dnf install speedtest-cli
```

Запустить проверку скорости:
```
speedtest-cli
```

### .bashrc

Update settings the working environment.

```
$ source ~/.bashrc
```

Current settings the working environment.

```
# Prompt
# ---------------------------------------------------------------------------------------------------------------------
export PS1='\[\e]0;\u@\h: \w\a\]\[\033[01;32m\]\u@\h\[\033[00m\]:\[\033[01;34m\]\W\[\033[00m\]\$ '

# Functions
# ---------------------------------------------------------------------------------------------------------------------


# Export
# ---------------------------------------------------------------------------------------------------------------------
export PM_PASS='$EnterVPN123456'

export PATH=$HOME:$PATH
export PATH=$HOME/Development/JetBrains/PyCharm/pycharm-community-2025.1.3.1/bin:$PATH
export PATH=$HOME/Development/JetBrains/CLion/clion-2025.1.3/bin/:$PATH


# Alias
# ---------------------------------------------------------------------------------------------------------------------
alias c='clear'
alias p='PS1="$ "'

alias cl='nohup clion.sh &'
alias py='nohup pycharm.sh &'

alias frm='ssh tstfrm5'

# notes-by to git it is - add and commit all, push
alias ntg='cd && cd Development/Repo/github.com/jomikk/notes-by && git add -A && git commit -am  "add notes by onboarding qa" &&  git push'
alias ctg='cd && cd Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/.jomikk/ && cp -r *.* ~/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/tasks/'

alias pn='cd && cd Development/Repo/git.postgrespro.ru/devops/public-tools/pronode/bin && ./pronode --version'
alias pu='cd && cd Development/Repo/git.postgrespro.ru/devops/public-tools/proup/bin && ./proup --version'

alias pggit='cd && cd Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro'
alias pgpro='cd && cd Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro'
alias pgbld='cd && cd Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build'

alias pgbin='cd && cd Development/Postgres/${GIT_PG_VERSION}/Server/bin'
alias pgdat='cd && cd Development/Postgres/${GIT_PG_VERSION}/Data'

# Welcome
# ---------------------------------------------------------------------------------------------------------------------
cal; echo; date; echo;

# Git
# ---------------------------------------------------------------------------------------------------------------------
get_git_pg_version(){
  echo "Info: GIT_PG_VERSION=${GIT_PG_VERSION}"

  if [ -d ~/Development/Postgres/${GIT_PG_VERSION} ]
    then
        echo "Info: Directory by default postgres version is exist."
    else
        echo "Info: Directory by default postgres version is NOT exist."
    fi
}

# Method is work from build folder it is need launch after ./configure this not true
# git_pg_version(){
#
#   GIT_PG_VERSION="None"
#
#   PG_CONFIG=~/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/src/include/pg_config.h
#   if [ -f "${PG_CONFIG}" ]; then
#     GIT_PG_VERSION=$(sed -n -e 's/#define\s\+PG_VERSION\s\+\"//; t changed; b; :changed; ;s/\"//; p' ${PG_CONFIG})
#     GIT_PG_VERSION+="-build"
#   fi
#
#   export GIT_PG_VERSION
#   echo "Info: GIT_PG_VERSION=${GIT_PG_VERSION}"
# }

git_pg_version(){

  GIT_PG_VERSION="None"

  PG_CONFIGURE=~/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/configure
  if [ -f "${PG_CONFIGURE}" ]; then
    GIT_PG_VERSION=$(sed -n -e "s/^PACKAGE_VERSION='\(.*\)'$/\1/p"  ${PG_CONFIGURE})
    GIT_PG_VERSION+="-build"
  fi

  export GIT_PG_VERSION
  echo "[Info] GIT_PG_VERSION=${GIT_PG_VERSION}"
}


```

You should see file named .bashrc (perhaps you will see file named .zshrc insead - then replace .bashrc with .zshrc)
Type nano .bashrc
Add this line to the end of file: export PATH=/path/to/your/instalation/directory/android-studio/bin:$PATH
Press CTRL+s, then CTRL+x
Reload with source ~/.bashrc

<!-- ============================================================================================================== -->
<!-- ============================================================================================================== -->

## Jira.

Поиск задач в jire:

issue = 'PGPRO-3473'
issue = 'PGPRO-12287'

не работало - докинули группу jira-internal 

Вопросы

1) По PGPRO-11557 посмотрел, беглый взгляд говорит, что необходимо проверить описанный кейс воспроизведения, 
на собранном ПГ с фиксом из под задачи и кейс не должен повторяться, точнее должен отработать за конечное время. 
Это ккой тип ошибки? 

<!-- ============================================================================================================== -->
<!-- ============================================================================================================== -->

## SSL 

Fedora 42 + Chrome

```
$ wget https://ssl.postgrespro.ru/l.postgrespro.ru.ca.2025.crt
$ wget https://ssl.postgrespro.ru/l.postgrespro.ru.ca.2025.v2.crt

$ openssl x509 -in l.postgrespro.ru.ca.2025.crt -out l.postgrespro.ru.ca.2025.pem -outform PEM
$ openssl x509 -in l.postgrespro.ru.ca.2025.v2.crt -out l.postgrespro.ru.ca.2025.v2.pem -outform PEM

sudo mv l.postgrespro.ru.ca.2025.pem /etc/pki/ca-trust/source/anchors/
sudo mv l.postgrespro.ru.ca.2025.v2.pem /etc/pki/ca-trust/source/anchors/

sudo update-ca-trust
```

<!-- ============================================================================================================== -->
<!-- ============================================================================================================== -->

## Other.

Коллеги, работы завершены!

Теперь вход в:
  Jira,
  Confluence,
  кластера Proxmox: starship1, devci01, sdl
осуществляется с логином и паролем FreeIPA (как на VPN, но без второго фактора). 

Если у кого-то возникнут какие-либо проблемы с доступами к проектам в Jira 
или ВМ в кластерах, то пишите заявки в SOS или на почту helpdesk@postgrespro.ru.

<!-- -- ================================================================================================ -->
<!-- -- ================================================================================================ -->
<!-- -- ================================================================================================ -->

https://confluence.postgrespro.ru/pages/viewpage.action?pageId=222203230
/>
Во всех новых файлах с кодом должен быть copyright-комментарий

Пример комментария:

// Copyright (c) 2025, Postgres Professional
Добавлять их самостоятельно или через настройки IDE не обязательно:

В репозиториях есть команда make gen – она отвечает за генерацию, и в том числе вызывает make copyright, которая, в свою очередь, внесёт нужные изменения в файлы
В CI происходит проверка того, что copyright комментарии были добавлены


<!-- ============================================================================================================== -->
<!-- ============================================================================================================== -->

