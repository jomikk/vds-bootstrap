

## Презентация

### Дисклеймер

Цель презентации носит методический, а не педагогический аспект, т.е. моя цель напомнить и показать свое применение.

Нахожусь в процессе изучения не считаю себя специалистом, интересна обратная связи кто то кастомизирует make под какие то свои задачи.

## Происхождеие Makefile

### Слайд 1

Корень склонированного репозитория содержит один небольшой Makefile и немного дополнительных файлов.

![autotools](./Makefile-in-action/images/root-cloned-repo.png)

исполние make требует провести настройку перед использованием утилиты make.

```text
$ make
You need to run the 'configure' program first. Please see
<https://www.postgresql.org/docs/devel/installation.html>
make: *** [Makefile:21: all] Error 1
```

### Речь к слайду 1

Корень склонированного репозитория содержит один небольшой Makefile, в преамбуле которого 
описано его предназначение:
> Файлы make для PostgreSQL используют возможности GNU make, которых нет в других make.
> 
> Пользователи часто совершают ошибку, пытаясь собрать Postgres с помощью другого make, 
> поэтому существует этот make-файл, который, как служба, ищет GNU make и вызывает его, или выводит
> сообщение об ошибке, если ничего не найдено.
>
> Если бы пользователь использовал GNU make, этот файл не использовался бы,
> поскольку GNU make использует make-файл с именем "GNUmakefile" вместо "Makefile", если он существует. 
> 
> PostgreSQL поставляется с "GNUmakefile", если пользователь ещё не запускал скрипт конфигурации,
> GNUmakefile ещё не существует, этот случай также отслеживается.

Make — это система сборки, которая читает инструкции из файла Makefile
и автоматически выполняет команды для компиляции программ, обработки файлов и других задач.

Большинство разработчиков понимают назначение утилиты make, но в чём смысл её настройки? 
Хотя системы Unix десятилетиями следовали стандартному интерфейсу ядра Unix, 
большинству программного обеспечения приходится выходить за эти рамки.
Изначально скрипты конфигурации представляли собой вручную написанные скрипты оболочки, 
предназначенные для установки переменных окружения в зависимости от характеристик платформы.

Они также позволяли пользователям настраивать параметры пакетов перед запуском make.
Этот подход хорошо работал, но по мере роста числа дистрибутивов Linux и Unix-подобных систем разнообразие функций, 
а также вариантов установки и настройки резко возросло, поэтому написать хороший переносимый скрипт конфигурации стало очень сложно. 

На самом деле, написать переносимый скрипт конфигурации было гораздо сложнее, чем создать make-файлы для нового проекта. 
Поэтому большинство людей просто создавали скрипты конфигурации для своих проектов, копируя и изменяя скрипт для аналогичного проекта. 
В начале 1990-х годов многим разработчикам программного обеспечения с открытым исходным кодом стало очевидно, 
что настройка проекта станет мучительной, если не предпринять меры по облегчению бремени написания огромных и сложных скриптов оболочки 
для управления параметрами конфигурации. Количество пакетов проектов GNU выросло до сотен, 
и поддержание согласованности между отдельными системами сборки стало более трудоемким, 
чем просто поддержка кода для этих проектов. Эти проблемы необходимо было решить.

Autoconf изменил эту парадигму практически в одночасье. 
Дэвид Маккензи (Дата рождения, 10 мая 1966) начал проект Autoconf в 1991 году.

Скрипты конфигурации были длинными и сложными, пользователям нужно было указать лишь несколько переменных при их выполнении. 
Большинство этих переменных представляли собой просто выбор компонентов, функций и опций, например:
«Где система сборки может найти библиотеки и заголовочные файлы?»; 
«Где я хочу установить готовые продукты?»; 
«Какие дополнительные компоненты я хочу встроить в свои продукты?».

Посмотрим на действие make на тольок склонированном репозитории


```bash
dolphin --new-window /home/jomikk/a/github.com/postgres/postgres/ &
```

запуситм из этой директории $ make

### Слайд 2

autoconf - генерирует скрипты оболочки Bourne для настройки пакетов исходного кода с использованием шаблонов и макроса `m4'.

autoheader - генерирует шаблон заголовочного файла, совместимый с C/C++, из различных конструкций в configure.ac. 

![autotools](./Makefile-in-action/images/autotools.png)

```bash
dolphin --new-window /home/jomikk/a/github.com/postgres/postgres/ &
```

позовем из этой директории терминал

```bash
./configure --version
```

```bash
cp configure configure.old
```

```bash
autoconf --version
 
```

```bash
autoconf
```
configure.ac:22: error: Autoconf version 2.69 is required.
Untested combinations of 'autoconf' and PostgreSQL versions are not
recommended.  You can remove the check from 'configure.ac' but it is then
your responsibility whether the result works or not.
configure.ac:22: the top level
autom4te: error: /usr/bin/m4 failed with exit status: 1

```bash
~/autoconf/autoconf-2.69/ac-install/bin/autoconf
```

теперь ок

сравним файлы

```bash
cp ~/a/github.com/postgres/postgres/configure* ~/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/makefiles/Makefile-in-action/
```



### Речь к слайду 2

[1, page 22]

Основная задача этого набора инструментов — создать скрипт конфигурации, 
который можно использовать для настройки каталога сборки проекта для целевой платформы (не обязательно локального хоста). 
Этот скрипт не использует сам Autotools; на самом деле, autoconf предназначен для создания скриптов конфигурации, 
которые будут работать на всех Unix-подобных платформах и в большинстве вариаций оболочки Bourne. 
Это означает, что вы можете создать скрипт конфигурации с помощью autoconf, 
а затем успешно запустить его на машине, на которой Autotools не установлен.
Собственно поэтому файл конфигурации для большинства nix систем прелагается в репозитории, считается что 
вариативность таких систем более менее учтена. 
Преамбула configure - Угадайте значения для системно-зависимых переменных и создайте Makefiles.

### Слайд 3

automake - генерирует стандартные шаблоны make-файлов (с именем Makefile.in) из файлов высокоуровневых спецификаций сборки (с именем Makefile.am).

libtool - разрешает проблемы собрки разделяемых библиотек на разных платформах *nix.

![autotools](./Makefile-in-action/images/automake.png)

![autotools](./Makefile-in-action/images/copyright.png)



### Речь к слайду 3

[1, page 25]

На слайде 3 показано взаимодействие между скриптами automake и libtool, 
а также входными файлами, используемыми для создания продуктов, 
которые настраивают и собирают ваши проекты.
Automake и Libtool — это стандартные подключаемые опции, которые можно добавить в configure.ac всего несколькими простыми вызовами макросов.

Как пример, заходим в только что склонированный  репозиторий и в файле configure.ac, ищем выражение AC_COPYRIGHT

### Слайд 4

![autotools](./Makefile-in-action/images/running-configure.png)

### Речь к слайду 4

[1, page 26]

После запуска Autotools у вас останется скрипт оболочки configure
и один или несколько файлов Makefile.in. Эти файлы предназначены для поставки
в составе дистрибутивов вашего проекта. 
Скрипт configure сгенерирует make-файлы (называемые Makefile) из шаблонов Makefile.in, созданных automake, и заголовочный файл config.h
из шаблона config.h.in, сгенерированного autoheader.
Automake генерирует шаблоны Makefile.in, а не make-файлы, потому что
без make-файлов ваши пользователи не смогут запустить make; 
вы же не хотите, чтобы они запускали make до тех пор, пока не запустят configure, и эта функция защищает их
от этого. 
Шаблоны Makefile.in или GNUMakefile.in практически идентичны make-файлам, которые вы можете
писать вручную, хотя вам это и не нужно.

Лицензия GPL также требует, чтобы файлы configure.ac и Makefile.am поставлялись вместе с вашим пакетом,
а Autotools гарантирует, что эти файлы находятся в дистрибутивном tar-архиве. 
Причина в том, что GPL требует, чтобы полный исходный код проекта распространялся в формате, доступном для редактирования.
Пользователь, получающий дистрибутивный tar-архив, не сможет ничего редактировать без базовых
исходных файлов для системы сборки. Однако конечным пользователям не нужно трогать или взаимодействовать с этими
файлами, если только они не хотят настраивать программу способом, не поддерживаемым параметрами конфигурации проекта.

Другая причина, по которой не поставляются готовые к запуску make-файлы, 
заключается в том, что это дает configure возможность вставлять характеристики платформы 
и указанные пользователем дополнительные функции непосредственно в make-файлы. 
Это делает их более подходящими для целевых платформ и предпочтений конечного пользователя сборки. 

Наконец, make-файлы также могут быть сгенерированы вне дерева исходного кода, 
что означает возможность создания пользовательских систем сборки в разных каталогах для одного и того же дерева исходного кода. 

### Слайд 5

![autotools](./Makefile-in-action/images/prefix-variables.png)

### Речь к слайду 5

[1, page 65]

Стандартные переменные

Переменные, которые можно поддерживать по своему усмотрению, перечислены в следующей таблице. 
Для обеспечения гибкости для конечного пользователя большинство этих переменных определены в терминах нескольких из них, 
и, в конечном счёте, только одной из них: prefix. 
За неимением более стандартного названия эти переменные называют префиксами.
Большинство из них можно классифицировать как переменные каталога установки, 
которые ссылаются на стандартные расположения, но есть несколько исключений, например, srcdir.
Эти переменные должны полностью определяться программой make, поэтому они определены в терминах переменных make, 
с использованием круглых скобок вместо фигурных. В таблице 3-1 перечислены эти переменные префикса и их значения по умолчанию.

Мы можем определить директорию для инсталяции нашего экземпляра кластера

```bash
./configure --prefix=$(pwd)/pg_install --quiet && make -s install
```

заглянув в src/Makefile.global можем увидеть, что 

```text
prefix := /home/jomikk/github.com/postgres/postgres/pg_install
exec_prefix := ${prefix}
datarootdir := ${prefix}/share
```

но запустив:

```bash
make prefix=~/pg_testing install
```
получим инсталяцию совершенно в другом месте.


### Слайд 6

![autotools](./Makefile-in-action/images/root-configure-repo.png)

![autotools](./Makefile-in-action/images/root-configure-repo2.png)

### Речь к слайду 6

src/Makefile.global сгенерированный при конфигурации из src/Makefile.global.in
Все make-файлы PostgreSQL включают этот файл и используют заданные им переменные, 
которые, в свою очередь, помещаются сюда скриптом configure. 

Пользователям не нужно редактировать этот файл - если это необходимо, то это ошибка.

Make-файл, включающий этот файл, должен установить переменную 'subdir' на относительный путь от корневой директории проекта к себе 
и 'top_builddir' на относительный путь от себя к корневой директории проекта перед включением этого файла. 
(«top» — это родительский каталог каталога, в котором находится этот файл.)
Как пример заглянем в src/Makefile и видим

```text
subdir = src
top_builddir = ..
include Makefile.global
```

Скрипт configure создает файл с именем `config.status', который описывает, 
какие параметры конфигурации были указаны при последней конфигурации пакета. 
Это файл является скриптом командного процессора, который при запуске воссоздает ту же самую настройку.

```bash
./config.status --quiet
```

будут обновлены GNUmakefile, Makefile.global и факт повторног создания будет записан в config.log

### Слайд 7

О Makefile кратко

Цели, которые не представляют файлы, называются фиктивными целями.

неявные правила make -p


Макросы
Переменные подходят для хранения значений в виде одной строки текста, но что, если у нас есть многострочное значение, например, командный скрипт, который мы хотим выполнить в нескольких местах?

Вместо этого мы можем использовать «стандартную последовательность» GNU make, созданную директивой define. Термин «стандартная последовательность» немного неудобен, поэтому мы будем называть это макросом. Макрос — это просто ещё один способ определения переменной в make, который может содержать
встроенные символы переноса строк! В руководстве по GNU make слова «переменная» и
макрос, похоже, используются как взаимозаменяемые. В этой книге мы будем использовать слово «макрос» специально для обозначения
переменных, определённых с помощью директивы define, и «переменная» только при
присваивании.

### Слайд 8

#### Практика

```text

# Makefile for manager postgres

HUB=github.com
PROJECT=postgres/postgres

REPO:=~/Development/Repo
LINK:=$(HUB)/$(PROJECT)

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
REPO=~ make -sf mpg.mk 
```
```terminaloutput
REPO: ~/Development/Repo
``` 

```bash
REPO=~ make -sf mpg.mk -e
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

Добави между repo: и LINK:=$(HUB)/$(PROJECT)

```text

.PHONY: repo clone

clone: repo
	git clone git@$(HUB):$(PROJECT).git $(REPO)/$(LINK)
```

Добавим сложности в цель для упрощения использования 

```text
clone: repo
	echo "LINK: $(LINK)"
	test -d $(REPO)/$(LINK) \
	&& (git -C $(REPO)/$(LINK) remote -v | grep "git@$(HUB):$(PROJECT).git" && echo -e "\033[35m[Skip] clone\033[0m" || exit 1) \
	|| (git clone git@$(HUB):$(PROJECT).git $(REPO)/$(LINK) && echo -e "\033[32m[Ok] clone\033[0m" || echo -e "\033[31m[Err] clone\033[0m")
```

Теперь хотим что то узнать о точке репозитория

```text
# %ad - author date (дата создания), %cd - commit date (дата появления в ветке)

GITLOG_COUNT:=5

log: clone
	git -C $(REPO)/$(LINK) --no-pager log -n $(GITLOG_COUNT) \
	--pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso \
	&& echo -e "\n\033[32m[Ok] log\033[0m" || echo -e "\n\033[31m[Err] log\033[0m"
```

больше функциональности

```text

# источник множественности
grep-branch-%: clone
	echo "$(lastword $(MAKEFILE_LIST))"
	git -C $(REPO)/$(LINK) --no-pager branch -a | grep '$*' | sed 's/^[[:space:]]*//; s/[[:space:]]*$$//' | tee .branches

grep-tag-%: clone
	echo "$(lastword $(MAKEFILE_LIST))"
	@$(MAKE) -f $(lastword $(MAKEFILE_LIST)) -s tag | grep '$*'

branch: clone
	git -C $(REPO)/$(LINK) --no-pager branch -a

tag: clone
	git -C $(REPO)/$(LINK) --no-pager tag -n


```

сделаем конфигурацию

```text
conf: clone
	CC=$(CC) CPPFLAGS="$(CPPFLAGS)" CFLAGS="$(CFLAGS)" LDFLAGS="$(LDFLAGS)" $(REPO)/$(LINK)/configure $(CONFIGURE_PARAMS) --quiet \
	&& echo "[Ok] configure : ${CFLAGS}"
```

теперь добавим основной makefile Makefile.global


```text
subdir = $(realpath --relative-to=$(REPO)/$(LINK) $(pwd))
top_builddir = $(realpath --relative-to=$(pwd) $(REPO)/$(LINK))
-include $(REPO)/$(LINK)/src/Makefile.global

```

и что то для инсталяции

```text
inst:
	cd $(REPO)/$(LINK) && pwd && $(MAKE) -s install \
	&& echo "[Ok] make install"
```
 

 
 
 ```text
# Cluster
# -----------------------------------------------------------------------------
init:
	mkdir -p ${prefix}/../Data \
	&& cd ${prefix}/bin \
	&& echo "123456" > .init_pass \
	&& ./initdb -D "${prefix}/../Data" --username='test' --pwfile=".init_pass" $(INITDB_PARAMS) \
	&& rm -f .init_pass \
	&& echo "[Ok] make init"

start:
	cd ${prefix}/bin \
	&& ./pg_ctl start -D "${prefix}/../Data" -l "${prefix}/bin/postgres.log" -t 120 \
	&& echo "[Ok] make start"

restart:
	cd ${prefix}/bin \
	&& ./pg_ctl restart -D "${prefix}/../Data" -l "${prefix}/bin/postgres.log" -t 120 \
	&& echo "[Ok] make restart"

stop:
	cd ${prefix}/bin \
	&& ./pg_ctl stop -D "${prefix}/../Data" \
	&& (echo "[Ok] make stop" ) || (echo "[Skip] make stop" )

status:
	cd ${prefix}/bin \
	&& ./pg_ctl status -D "${prefix}/../Data"

```
 
еще 
 
```text
psql:
	cd ${prefix}/bin \
	&& echo $$(pwd) \
	&& ./psql --pset=pager=off -U 'test' -d 'postgres' -c "$(COMMAND)" \
	&& (echo "[Ok] make psql" }) || (echo "[Err] make psql" })

psql-run:
	cd ${prefix}/bin \
	&& echo $$(pwd) \
	&& ./psql --pset=pager=off -U 'test' -d 'postgres' \
	&& echo "[Ok] psql-run" }

psql-f:
	cd ${prefix}/bin \
	&& echo "[Info] psql: $$(pwd | sed 's|.*\(build/.*\)|\1|')" \
	&& ./psql --pset=pager=off -U 'test' -d 'postgres' -f $(FILENAME) \
	&& (echo "[Ok] make psql" }) || (echo "[Err] make psql" })

psql-x:
	cd ${prefix}/bin \
	&& echo "[Info] psql: $$(pwd | sed 's|.*\(build/.*\)|\1|')" \
	&& ./psql --pset=pager=off -U 'test' -d 'postgres' -x -c "$(COMMAND)" \
	&& (echo "[Ok] make psql" }) || (echo "[Err] make psql" })
```
 
 
 
 
 
 
 
### Help 

```bash
dolphin --new-window /home/jomikk/github.com/postgres/postgres/ &
```
 запускаем тут терминал и показывам

```bash
./config.status --help
```

```bash
./configure --help
```

```bash
make help
```
make: *** No rule to make target 'help'.  Stop.


```bash
dolphin --new-window ~/Development/Repo/github.com/torvalds/linux &
```

```bash
make help
```
!!!!


вопрос
попробуйте написать правила для сборки проекта, 
когда версия определяется после клонирования чтением файла из клонированного проекта. 
и эта версия например должна тстать именем результироущего тарбола. 


про отладку надо



Узнать что то полезное - номер версии Autoconf, которая была использована при создании скрипта configure, создавшего файл `config.status'

```text
$ ./config.status --version
PostgreSQL config.status 19devel
configured by ./configure, generated by GNU Autoconf 2.69,
  with options "'--prefix=/home/jomikk/github.com/postgres/postgres/pg_install'"

Copyright (C) 2012 Free Software Foundation, Inc.
This config.status script is free software; the Free Software Foundation
gives unlimited permission to copy, distribute and modify it.

$ autoconf --version
autoconf (GNU Autoconf) 2.72
Copyright (C) 2023 Free Software Foundation, Inc.
License GPLv3+/Autoconf: GNU GPL version 3 or later
<https://gnu.org/licenses/gpl.html>, <https://gnu.org/licenses/exceptions.html>
This is free software: you are free to change and redistribute it.
There is NO WARRANTY, to the extent permitted by law.

Written by David J. MacKenzie and Akim Demaille.
```

Про help у linux kernel 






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
-include $(top_srcdir)/src/Makefile.custom


# Настройка
Сюда входят ваши локальные настройки, если Makefile.custom присутствует в исходном каталоге. 
Этот файл отсутствует в исходном дистрибутиве, чтобы не перезаписываться при обновлении.
# ПРИМЕЧАНИЕ: 
Makefile.custom появился ещё до появления Autoconf в PostgreSQL. 
Вы рискуете навредить себе, если будете использовать его, не зная точно, что делаете. 
Предпочтительный (и более надёжный) метод — сообщить скрипту конфигурации, что вы хотите сделать, и не трогать make-файлы.

include config.mk
# Если config.mk не существует - make завершится с ошибкой (строгий)

-include config.mk  
# Если config.mk не существует - make продолжит выполнение (мягкий)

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

[3] Autoconf (This manual (4 December 2023) is for GNU Autoconf (version 2.72)), 
    1992–1996, 1998–2017, 2020–2023 Free Software Foundation, Inc., 
    https://www.gnu.org/savannah-checkouts/gnu/autoconf/manual/autoconf-2.72/autoconf.pdf

## Презентация

### Дисклеймер

Цель презентации носит методический, а не педагогический аспект, т.е. моя цель напомнить и показать свое применение.

Нахожусь в процессе изучения  не считаю себя специалистом, жду обратной связи кто то кастомизирует make под какие то свои задачи.

## Происхождеие Makefile

### Слайд 1

Корень склонированного репозитория содержит один небольшой Makefile и немного дополнительных файлов.

![autotools](./Makefile-in-action/images/root-cloned-repo.png)

исполние make требует провести настройку перед использованием утилиты make.

```text
$ make
You need to run the 'configure' program first. Please see
<https://www.postgresql.org/docs/devel/installation.html>
make: *** [Makefile:21: all] Error 1
```

### Речь к слайду 1

Корень склонированного репозитория содержит один небольшой Makefile, в преамбуле которого 
описано его предназначение:
> Файлы make для PostgreSQL используют возможности GNU make, которых нет в других make.
> 
> Пользователи часто совершают ошибку, пытаясь собрать Postgres с помощью другого make, 
> поэтому существует этот make-файл, который, как служба, ищет GNU make и вызывает его, или выводит
> сообщение об ошибке, если ничего не найдено.
>
> Если бы пользователь использовал GNU make, этот файл не использовался бы,
> поскольку GNU make использует make-файл с именем "GNUmakefile" вместо "Makefile", если он существует. 
> 
> PostgreSQL поставляется с "GNUmakefile", если пользователь ещё не запускал скрипт конфигурации,
> GNUmakefile ещё не существует, этот случай также отслеживается.

Make — это система сборки, которая читает инструкции из файла Makefile
и автоматически выполняет команды для компиляции программ, обработки файлов и других задач.

Большинство разработчиков понимают назначение утилиты make, но в чём смысл её настройки? 
Хотя системы Unix десятилетиями следовали стандартному интерфейсу ядра Unix, 
большинству программного обеспечения приходится выходить за эти рамки.
Изначально скрипты конфигурации представляли собой вручную написанные скрипты оболочки, 
предназначенные для установки переменных окружения в зависимости от характеристик платформы.

Они также позволяли пользователям настраивать параметры пакетов перед запуском make.
Этот подход хорошо работал, но по мере роста числа дистрибутивов Linux и Unix-подобных систем разнообразие функций, 
а также вариантов установки и настройки резко возросло, поэтому написать хороший переносимый скрипт конфигурации стало очень сложно. 

На самом деле, написать переносимый скрипт конфигурации было гораздо сложнее, чем создать make-файлы для нового проекта. 
Поэтому большинство людей просто создавали скрипты конфигурации для своих проектов, копируя и изменяя скрипт для аналогичного проекта. 
В начале 1990-х годов многим разработчикам программного обеспечения с открытым исходным кодом стало очевидно, 
что настройка проекта станет мучительной, если не предпринять меры по облегчению бремени написания огромных и сложных скриптов оболочки 
для управления параметрами конфигурации. Количество пакетов проектов GNU выросло до сотен, 
и поддержание согласованности между отдельными системами сборки стало более трудоемким, 
чем просто поддержка кода для этих проектов. Эти проблемы необходимо было решить.

Autoconf изменил эту парадигму практически в одночасье. 
Дэвид Маккензи (Дата рождения, 10 мая 1966) начал проект Autoconf в 1991 году.

Скрипты конфигурации были длинными и сложными, пользователям нужно было указать лишь несколько переменных при их выполнении. 
Большинство этих переменных представляли собой просто выбор компонентов, функций и опций, например:
«Где система сборки может найти библиотеки и заголовочные файлы?»; 
«Где я хочу установить готовые продукты?»; 
«Какие дополнительные компоненты я хочу встроить в свои продукты?».


### Слайд 2

autoconf - генерирует скрипты оболочки Bourne для настройки пакетов исходного кода с использованием шаблонов и макроса `m4'.

autoheader - генерирует шаблон заголовочного файла, совместимый с C/C++, из различных конструкций в configure.ac. 

![autotools](./Makefile-in-action/images/autotools.png)

### Речь к слайду 2

[1, page 22]

Основная задача этого набора инструментов — создать скрипт конфигурации, 
который можно использовать для настройки каталога сборки проекта для целевой платформы (не обязательно локального хоста). 
Этот скрипт не использует сам Autotools; на самом деле, autoconf предназначен для создания скриптов конфигурации, 
которые будут работать на всех Unix-подобных платформах и в большинстве вариаций оболочки Bourne. 
Это означает, что вы можете создать скрипт конфигурации с помощью autoconf, 
а затем успешно запустить его на машине, на которой Autotools не установлен.
Собственно поэтому файл конфигурации для большинства nix систем прелагается в репозитории, считается что 
вариативность таких систем более менее учтена. 
Преамбула configure - Угадайте значения для системно-зависимых переменных и создайте Makefiles.

### Слайд 3

automake - генерирует стандартные шаблоны make-файлов (с именем Makefile.in) из файлов высокоуровневых спецификаций сборки (с именем Makefile.am).

libtool - разрешает проблемы собрки разделяемых библиотек на разных платформах *nix.

![autotools](./Makefile-in-action/images/automake.png)

![autotools](./Makefile-in-action/images/copyright.png)



### Речь к слайду 3

[1, page 25]

На слайде 3 показано взаимодействие между скриптами automake и libtool, 
а также входными файлами, используемыми для создания продуктов, 
которые настраивают и собирают ваши проекты.
Automake и Libtool — это стандартные подключаемые опции, которые можно добавить в configure.ac всего несколькими простыми вызовами макросов.

Как пример, заходим в только что склонированный  репозиторий и в файле configure.ac, ищем выражение AC_COPYRIGHT

### Слайд 4

![autotools](./Makefile-in-action/images/running-configure.png)

### Речь к слайду 4

[1, page 26]

После запуска Autotools у вас останется скрипт оболочки configure
и один или несколько файлов Makefile.in. Эти файлы предназначены для поставки
в составе дистрибутивов вашего проекта. 
Скрипт configure сгенерирует make-файлы (называемые Makefile) из шаблонов Makefile.in, созданных automake, и заголовочный файл config.h
из шаблона config.h.in, сгенерированного autoheader.
Automake генерирует шаблоны Makefile.in, а не make-файлы, потому что
без make-файлов ваши пользователи не смогут запустить make; 
вы же не хотите, чтобы они запускали make до тех пор, пока не запустят configure, и эта функция защищает их
от этого. 
Шаблоны Makefile.in или GNUMakefile.in практически идентичны make-файлам, которые вы можете
писать вручную, хотя вам это и не нужно.

Лицензия GPL также требует, чтобы файлы configure.ac и Makefile.am поставлялись вместе с вашим пакетом,
а Autotools гарантирует, что эти файлы находятся в дистрибутивном tar-архиве. 
Причина в том, что GPL требует, чтобы полный исходный код проекта распространялся в формате, доступном для редактирования.
Пользователь, получающий дистрибутивный tar-архив, не сможет ничего редактировать без базовых
исходных файлов для системы сборки. Однако конечным пользователям не нужно трогать или взаимодействовать с этими
файлами, если только они не хотят настраивать программу способом, не поддерживаемым параметрами конфигурации проекта.

Другая причина, по которой не поставляются готовые к запуску make-файлы, 
заключается в том, что это дает configure возможность вставлять характеристики платформы 
и указанные пользователем дополнительные функции непосредственно в make-файлы. 
Это делает их более подходящими для целевых платформ и предпочтений конечного пользователя сборки. 

Наконец, make-файлы также могут быть сгенерированы вне дерева исходного кода, 
что означает возможность создания пользовательских систем сборки в разных каталогах для одного и того же дерева исходного кода. 

### Слайд 5

![autotools](./Makefile-in-action/images/prefix-variables.png)

### Речь к слайду 5

[1, page 65]

Стандартные переменные

Переменные, которые можно поддерживать по своему усмотрению, перечислены в следующей таблице. 
Для обеспечения гибкости для конечного пользователя большинство этих переменных определены в терминах нескольких из них, 
и, в конечном счёте, только одной из них: prefix. 
За неимением более стандартного названия эти переменные называют префиксами.
Большинство из них можно классифицировать как переменные каталога установки, 
которые ссылаются на стандартные расположения, но есть несколько исключений, например, srcdir.
Эти переменные должны полностью определяться программой make, поэтому они определены в терминах переменных make, 
с использованием круглых скобок вместо фигурных. В таблице 3-1 перечислены эти переменные префикса и их значения по умолчанию.

Мы можем определить директорию для инсталяции нашего экземпляра кластера

```bash
./configure --prefix=$(pwd)/pg_install --quiet && make -s install
```

заглянув в src/Makefile.global можем увидеть, что 

```text
prefix := /home/jomikk/github.com/postgres/postgres/pg_install
exec_prefix := ${prefix}
datarootdir := ${prefix}/share
```

но запустив:

```bash
make prefix=~/pg_testing install
```
получим инсталяцию совершенно в другом месте.


### Слайд 6

![autotools](./Makefile-in-action/images/root-configure-repo.png)

![autotools](./Makefile-in-action/images/root-configure-repo2.png)

### Речь к слайду 6

src/Makefile.global сгенерированный при конфигурации из src/Makefile.global.in
Все make-файлы PostgreSQL включают этот файл и используют заданные им переменные, 
которые, в свою очередь, помещаются сюда скриптом configure. 

Пользователям не нужно редактировать этот файл - если это необходимо, то это ошибка.

Make-файл, включающий этот файл, должен установить переменную 'subdir' на относительный путь от корневой директории проекта к себе 
и 'top_builddir' на относительный путь от себя к корневой директории проекта перед включением этого файла. 
(«top» — это родительский каталог каталога, в котором находится этот файл.)
Как пример заглянем в src/Makefile и видим

```text
subdir = src
top_builddir = ..
include Makefile.global
```

Скрипт configure создает файл с именем `config.status', который описывает, 
какие параметры конфигурации были указаны при последней конфигурации пакета. 
Это файл является скриптом командного процессора, который при запуске воссоздает ту же самую настройку.

```bash
./config.status --quiet
```

будут обновлены GNUmakefile, Makefile.global и факт повторног создания будет записан в config.log



### Help 

```bash
./config.status --help
```

Узнать что то полезное - номер версии Autoconf, которая была использована при создании скрипта configure, создавшего файл `config.status'

```text
$ ./config.status --version
PostgreSQL config.status 19devel
configured by ./configure, generated by GNU Autoconf 2.69,
  with options "'--prefix=/home/jomikk/github.com/postgres/postgres/pg_install'"

Copyright (C) 2012 Free Software Foundation, Inc.
This config.status script is free software; the Free Software Foundation
gives unlimited permission to copy, distribute and modify it.

$ autoconf --version
autoconf (GNU Autoconf) 2.72
Copyright (C) 2023 Free Software Foundation, Inc.
License GPLv3+/Autoconf: GNU GPL version 3 or later
<https://gnu.org/licenses/gpl.html>, <https://gnu.org/licenses/exceptions.html>
This is free software: you are free to change and redistribute it.
There is NO WARRANTY, to the extent permitted by law.

Written by David J. MacKenzie and Akim Demaille.
```

Про help у linux kernel 


