### Posgres Professional

В компании Postges Professional используется единообразная схема
пакетировочных файлов, позволяющая с минимальным дублированием кода
собирать RPM и DEB пакеты для многих разных дистрибутивов Linux.

[Стандартные сборочные файлы Posgres Professional](https://git.postgrespro.ru/pgpro-pkg/makefiles)

### Linux kernel

```bash
cd && cd Development/Repo/github.com/ && git clone git@github.com:torvalds/linux.git ./torvalds/linux
```

```terminaloutput
Thu Oct 30 02:54:14 PM MSK 2025

Cloning into '.torvalds/linux'...
remote: Enumerating objects: 11152741, done.
remote: Total 11152741 (delta 0), reused 0 (delta 0), pack-reused 11152741 (from 1)
Receiving objects: 100% (11152741/11152741), 5.44 GiB | 1.37 MiB/s, done.
Resolving deltas: 100% (9080917/9080917), done.
Updating files: 100% (91156/91156), done.

Thu Oct 30 04:05:26 PM MSK 2025
```

```bash
cd && cd Development/Repo/github.com/torvalds/linux && make help
```

```terminaloutput
Cleaning targets:
  clean           - Remove most generated files but keep the config and
                    enough build support to build external modules
  mrproper        - Remove all generated files + config + various backup files
  distclean       - mrproper + remove editor backup and patch files

Configuration targets:
  config          - Update current config utilising a line-oriented program
  nconfig         - Update current config utilising a ncurses menu based program
  menuconfig      - Update current config utilising a menu based program
  xconfig         - Update current config utilising a Qt based front-end
  gconfig         - Update current config utilising a GTK+ based front-end
  oldconfig       - Update current config utilising a provided .config as base
  localmodconfig  - Update current config disabling modules not loaded
                    except those preserved by LMC_KEEP environment variable
  localyesconfig  - Update current config converting local mods to core
                    except those preserved by LMC_KEEP environment variable
  defconfig       - New config with default from ARCH supplied defconfig
```

### src/Makefile.global

```text
##########################################################################
#
# Customization
#
# This includes your local customizations if Makefile.custom exists
# in the source directory.  This file doesn't exist in the original
# distribution so that it doesn't get overwritten when you upgrade.
#
# NOTE:  Makefile.custom is from the pre-Autoconf days of PostgreSQL.
# You are liable to shoot yourself in the foot if you use it without
# knowing exactly what you're doing.  The preferred (and more
# reliable) method is to communicate what you want to do to the
# configure script, and leave the makefiles alone.
#
#-include $(top_srcdir)/src/Makefile.custom


# Настройка
Сюда входят ваши локальные настройки, если Makefile.custom присутствует в исходном каталоге. 
Этот файл отсутствует в исходном дистрибутиве, чтобы не перезаписываться при обновлении.
# ПРИМЕЧАНИЕ: 
Makefile.custom появился ещё до появления Autoconf в PostgreSQL. 
Вы рискуете навредить себе, если будете использовать его, не зная точно, что делаете. 
Предпочтительный (и более надёжный) метод — сообщить скрипту конфигурации, что вы хотите сделать, и не трогать make-файлы.

```

```bash
cd ~/Development/Repo/github.com/postgres/postgres/src/

# @formatter:off

cat > Makefile.custom <<\EOF
repo:
	echo "REPO: $(REPO)"
	test -d $(REPO)
EOF

# @formatter:on

cd ..


make -f Makefile.custom --dry-run  # проверит синтаксис

```

### mpg.mk

```bash
cd postgres/postgrespro.ru/makefiles
```

Созданим makefile с именем *mpg.mk* для управления postgres

```mpg.mk
# Makefile for manager postgres
```

Самая первая, необходимая, цель - проверить существование директории общего репозитория

```mpg.mk
# Makefile for manager postgres

# Remote source
# Исходный код на некотором хабе может быть организован как проект или репозиторий
# некоторого конкретного или обобщенного пользователя (акаунт).
# Для удаленного источника исходного кода, выделим - хаб хранения, которым выступает некоторый выдеоленный домен
# и целевой проект клонирования, который включает группу пользователей репозитория и т.п..

HUB=github.com
PROJECT=postgres/postgres

# Local or home source
# Для локального размещения исходного кода используем два понятия - локальный репозиторий и какой то путь - ссылка на
# исходный код внутри локального или домашнего репозитория

REPO?=~/Development/Repo
LINK?=$(HUB)/$(PROJECT)

.PHONY: repo 

repo:
	echo "REPO: $(REPO)"
	test -d $(REPO)
```

Так как это первая, как и единственная цель в makefile, то она становится целью по умолчанию
и не требует указывать себя при вызове make.


```bash
make -sf mpg.mk
```
```terminaloutput
REPO: ~/Development/Repo/
```

```bash
make -sf mpg.mk REPO=~ 
```
```terminaloutput
REPO: /home/jomikk
```

```bash
make -sf mpg.mk REPO=~/not-exist
```
```terminaloutput
REPO: /home/jomikk/not-exist
make: *** [mpg.mk:21: repo] Error 1
``` 

Note: Если для присвоения не используется `?=` то для переопределения переменной необходим ключ ` -e`


Следующая цель после проверки общего репозитория, клонирования целевого (target) проекта.

```mpg.mk
# Makefile for manager postgres

# Remote source
# Исходный код на некотором хабе может быть организован как проект или репозиторий
# некоторого конкретного или обобщенного пользователя (акаунт).
# Для удаленного источника исходного кода, выделим - хаб хранения, которым выступает некоторый выдеоленный домен
# и целевой проект клонирования, который включает группу пользователей репозитория и т.п..

HUB=github.com
PROJECT=postgres/postgres

# Local or home source
# Для локального размещения исходного кода используем два понятия - локальный репозиторий и какой то путь - ссылка на
# исходный код внутри локального или домашнего репозитория

REPO?=~/Development/Repo
LINK?=$(HUB)/$(PROJECT)

.PHONY: repo clone

clone: repo
	git clone git@$(HUB):$(PROJECT).git $(REPO)/$(LINK)

repo:
	echo "REPO: $(REPO)"
	test -d $(REPO)
```

```bash
make -sf mpg.mk
```
```terminaloutput
REPO: ~/Development/Repo
fatal: destination path '/home/jomikk/Development/Repo/github.com/postgres/postgres' already exists and is not an empty directory.
make: *** [mpg.mk:10: clone] Error 128
```

```bash
make -sf mpg.mk REPO=~ 
```
```terminaloutput
REPO: /home/jomikk
Cloning into '/home/jomikk/github.com/postgres/postgres'...
remote: Enumerating objects: 1083884, done.
remote: Counting objects: 100% (277/277), done.
remote: Compressing objects: 100% (113/113), done.
remote: Total 1083884 (delta 211), reused 164 (delta 164), pack-reused 1083607 (from 3)
Receiving objects: 100% (1083884/1083884), 667.08 MiB | 8.69 MiB/s, done.
Resolving deltas: 100% (900834/900834), done.
```

```bash
make -sf mpg.mk REPO=~ 
```
```terminaloutput
REPO: /home/jomikk
fatal: destination path '/home/jomikk/github.com/postgres/postgres' already exists and is not an empty directory.
make: *** [mpg.mk:10: clone] Error 128
```

Далее нам необходимо клонировать репозиторий и избежать некоторых неприятностей,
типа таких как - в целевой директории для клона пректа размещен какой то другой репозиторий
и это считается ошибкой, может оказаться что в целевой директории уже находится необходимый репозиторий проекта
и это не считается ошибкой, так как клонирование не является конечной целью, а лишь необходимым звеном.

```mpg.mk
# Makefile for manager postgres

# Remote source
# Исходный код на некотором хабе может быть организован как проект или репозиторий
# некоторого конкретного или обобщенного пользователя (акаунт).
# Для удаленного источника исходного кода, выделим - хаб хранения, которым выступает некоторый выдеоленный домен
# и целевой проект клонирования, который включает группу пользователей репозитория и т.п..
HUB=github.com
PROJECT=postgres/postgres

# Local or home source
# Для локального размещения исходного кода используем два понятия - локальный репозиторий и какой то путь - ссылка на
# исходный код внутри локального или домашнего репозитория
REPO?=~/Development/Repo
LINK?=$(HUB)/$(PROJECT)

.PHONY: repo clone tag grep

clone: repo
	test -d $(REPO)/$(LINK) \
	&& (git -C $(REPO)/$(LINK) remote -v | grep "git@$(HUB):$(PROJECT).git" && echo -e "\033[35m[Skip] clone\033[0m" || exit 1) \
	|| (git clone git@$(HUB):$(PROJECT).git $(REPO)/$(LINK) && echo -e "\033[32m[Ok] clone\033[0m" || echo -e "\033[31m[Err] clone\033[0m")

repo:
	echo "REPO: $(REPO)"
	test -d $(REPO)	
```

Note: Допустимо использовать `exit 1` так как каждая команда выполняется в подоболочке 
и этой командой мы говорим - заверши выполнение в подоболочке т.к. это ошибочно.

Кроме всего добавлено цветовое выделение.

```bash
make -sf mpg.mk REPO=~
```
```terminaloutput
REPO: /home/jomikk
origin  git@github.com:postgres/postgres.git (fetch)
origin  git@github.com:postgres/postgres.git (push)
[Skip] clone
```

Note: Можно добавить `aliaa` в виде токена `make -sf mpg.mk` или ссылку на `mpg.mk` на выполнение управления 
из любого места.

```bash
make -sf mpg.mk REPO=~/qa LINK=vanilla 
```

Note: Короткие имена путей важны, пример падения теста из-за длинных путей:

```terminaloutput
t/002_pg_upgrade.pl ..... 15/?
#   Failed test 'pg_upgrade_output.d/ removed after pg_upgrade success'
#   at t/002_pg_upgrade.pl line 505.
t/002_pg_upgrade.pl ..... 20/? # Looks like you failed 2 tests of 21.
t/002_pg_upgrade.pl ..... Dubious, test returned 2 (wstat 512, 0x200)
Failed 2/21 subtests

LOG:  starting PostgreSQL 18devel on x86_64-pc-linux-gnu, compiled by gcc-15 (GCC) 15.2.1 20250808 (Red Hat 15.2.1-1), 64-bit
LOG:  Unix-domain socket path "/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/bin/pg_upgrade/tmp_check/.s.PGSQL.20343" is too long (maximum 107 bytes)
WARNING:  could not create Unix-domain socket in directory "/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/bin/pg_upgrade/tmp_check"
```
```bash
echo "/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/bin/pg_upgrade/tmp_check/.s.PGSQL.20343" | python3 -c "import sys; print(len(sys.stdin.read().strip()))"
```
```terminaloutput
114
```




Литература 

[1] Autotools : a practitioner's guide to GNU Autoconf, Automake, and Libtool / by John Calcote. 2020

[2] 

Происхождеие Makefile

![autotools](./Makefile-in-action/images/root-cloned-repo.png)

Корень склонированного репозитория, в котором Makefile 

![autotools](./Makefile-in-action/images/autotools.png)

[1, page 22]

Основная задача этого набора инструментов — создать скрипт конфигурации, 
который можно использовать для настройки каталога сборки проекта для целевой платформы (не обязательно локального хоста). 
Этот скрипт не использует сам Autotools; на самом деле, autoconf предназначен для создания скриптов конфигурации, 
которые будут работать на всех Unix-подобных платформах и в большинстве вариаций оболочки Bourne. 
Это означает, что вы можете создать скрипт конфигурации с помощью autoconf, 
а затем успешно запустить его на машине, на которой Autotools не установлен.

images/automake.png
[1, page 25]
На рисунке 2-4 показано взаимодействие между скриптами automake и libtool, а также входными файлами, используемыми для создания продуктов, которые настраивают и собирают ваши проекты.
Automake и Libtool — это стандартные подключаемые опции, которые можно добавить в configure.ac всего несколькими простыми вызовами макросов.

как пример, заходим в только что склонированный  репозиторий и в файле configure.ac, ищем выражение AC_COPYRIGHT



images/Running-configure.png
[1, page 26]
После запуска Autotools у вас останется скрипт оболочки configure
и один или несколько файлов Makefile.in. Эти файлы предназначены для поставки
в составе дистрибутивов вашего проекта. 11 Ваши пользователи будут загружать
эти пакеты, распаковывать их и вводить ./configure && make из каталога проекта верхнего уровня. Скрипт configure сгенерирует make-файлы (называемые
Makefile) из шаблонов Makefile.in, созданных automake, и заголовочный файл config.h
из шаблона config.h.in, сгенерированного autoheader.
Automake генерирует шаблоны Makefile.in, а не make-файлы, потому что
без make-файлов ваши пользователи не смогут запустить make; вы же не хотите, чтобы они запускали make
до тех пор, пока не запустят configure, и эта функция защищает их
от этого. 
Шаблоны Makefile.in или GNUMakefile.in практически идентичны make-файлам, которые вы можете
    Лицензия GPL также требует, чтобы файлы configure.ac и Makefile.am поставлялись вместе с вашим пакетом,
    а Autotools гарантирует, что эти файлы находятся в дистрибутивном tar-архиве. Причина в том, что
    GPL требует, чтобы полный исходный код проекта распространялся в формате, доступном для редактирования.
    Пользователь, получающий дистрибутивный tar-архив, не сможет ничего редактировать без базовых
    исходных файлов для системы сборки. Однако конечным пользователям не нужно трогать или взаимодействовать с этими
    файлами, если только они не хотят настраивать программу способом, не поддерживаемым параметрами конфигурации проекта.

писать вручную, хотя вам это и не нужно. Они также делают гораздо больше, чем
большинство людей готовы написать вручную. Другая причина, по которой не поставляются готовые к запуску make-файлы, 
заключается в том, что это дает configure возможность вставлять характеристики платформы и указанные пользователем дополнительные функции непосредственно в make-файлы. 
Это делает их более подходящими для целевых платформ и предпочтений конечного пользователя сборки. 
Наконец, make-файлы также могут быть сгенерированы вне
    дерева исходного кода, что означает возможность создания пользовательских систем сборки в разных каталогах для одного и того же дерева исходного кода. Я рассмотрю эту тему более подробно в разделе «Сборка вне исходного каталога» на странице 28.
    На рисунке 2-5 показано взаимодействие между configure и скриптами, которые он
    выполняет в процессе настройки для создания make-файлов
    и заголовочного файла config.h.


images/prefix-variables.png
[1, page 65]
Стандартные переменные
Переменные, которые вы можете поддерживать по своему усмотрению, перечислены в следующей таблице. Для обеспечения гибкости для конечного пользователя большинство этих переменных
определены в терминах нескольких из них, и, в конечном счёте, только одной из них: префикса. За неимением более стандартного названия я называю эти переменные префиксами.
Большинство из них можно классифицировать как переменные каталога установки, которые ссылаются на
стандартные расположения, но есть несколько исключений, например, srcdir.
Эти переменные должны полностью определяться программой make, поэтому они
определены в терминах переменных make, с использованием круглых скобок вместо фигурных. В таблице 3-1 перечислены эти переменные префикса и их значения по умолчанию.

Мы можем определить директорию для инсталяции нашего экземпляра кластера

/configure --prefix=$(pwd)/pg_install

затем инсталировать

make -s install

заглянув в src/Makefile.global можем увидеть, что 

prefix := /home/jomikk/github.com/postgres/postgres/pg_install
exec_prefix := ${prefix}
datarootdir := ${prefix}/share

но запустив так, получим инсталяцию совершенно в другом месте: 

make prefix=~/pg_testing install



