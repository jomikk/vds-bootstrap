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

Созданим makefile с именем *mpg.mk* для управления postgres

```mpg.mk
# Makefile for manager postgres

```

Самая первая, необходимая, цель - проверить существование директории общего репозитория

```mpg.mk
# Makefile for manager postgres

REPO=~/Development/Repo
HUB=github.com
PROJECT=postgres/postgres

repo:
	echo "REPO: $(REPO)"
	test -d $(REPO)
```

Так как это первая, как и единственная цель в makefile, то она становится целью по умолчанию
и не требует указывать себя при вызове make.

```bash
$ REPO=~/ make -f mpg.mk -s
REPO: ~/Development/Repo/
$ REPO=~/ make -f mpg.mk -s -e
REPO: /home/jomikk/
$ REPO=~/not-exist make -f mpg.mk -s -e
REPO: /home/jomikk/not-exist
make: *** [mpg.mk:9: repo] Error 1
```

Следующая цель после проверки общего репозитория, клонирования целевого (target) проекта.

```mpg.mk
# Makefile for manager postgres

REPO=~/Development/Repo
HUB=github.com
PROJECT=postgres/postgres


clone: repo
	git clone git@$(HUB):$(PROJECT).git $(REPO)/$(HUB)/$(PROJECT)

repo:
	echo "REPO: $(REPO)"
	test -d $(REPO)	
```

```bash
$ make -f mpg.mk -s
REPO: ~/Development/Repo
fatal: destination path '/home/jomikk/Development/Repo/github.com/postgres/postgres' already exists and is not an empty directory.
make: *** [mpg.mk:10: clone] Error 128

$ REPO=~/ make -f mpg.mk -s -e
REPO: /home/jomikk/
Cloning into '/home/jomikk//github.com/postgres/postgres'...
remote: Enumerating objects: 1083884, done.
remote: Counting objects: 100% (277/277), done.
remote: Compressing objects: 100% (113/113), done.
remote: Total 1083884 (delta 211), reused 164 (delta 164), pack-reused 1083607 (from 3)
Receiving objects: 100% (1083884/1083884), 667.08 MiB | 8.69 MiB/s, done.
Resolving deltas: 100% (900834/900834), done.
$ REPO=~ make -f mpg.mk -s -e
REPO: /home/jomikk
fatal: destination path '/home/jomikk/github.com/postgres/postgres' already exists and is not an empty directory.
make: *** [mpg.mk:10: clone] Error 128

$ REPO=. make -f mpg.mk -s -e
# Удобно в мэйкфайле поставить директорию и подавать текущую директорию как короткую команду REPO=. с ключом -e
```

Далее нам необходимо клонировать репозиторий и избежать некоторых неприятностей,
типа таких как - в целевой директории для клона пректа размещен какой то другой репозиторий
и это считается ошибкой, может оказаться что в целевой директории уже находится необходимый репозиторий проекта
и это не считается ошибкой, так как клонирование не является конечной целью, а лишь необходимым звеном.

```mpg.mk
# Makefile for manager postgres

REPO=~/Development/Repo
HUB=github.com
PROJECT=postgres/postgres


clone: repo
    test -d $(REPO)/$(HUB)/$(PROJECT) \
    && (git -C $(REPO)/$(HUB)/$(PROJECT) remote -v | grep "git@$(HUB):$(PROJECT).git" || exit 1) \
	|| (git clone git@$(HUB):$(PROJECT).git $(REPO)/$(HUB)/$(PROJECT))

repo:
	echo "REPO: $(REPO)"
	test -d $(REPO)
	
	
```





















