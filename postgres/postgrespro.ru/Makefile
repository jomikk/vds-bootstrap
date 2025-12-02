

# Makefile for manager postgres
# cd ~/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/makefiles/Makefile-in-action

# What can you grow in gardens of open source? (Что можно вырастить в садах открытого исходного кода?)
# - source code tree
# - project build tree
# - install tree or packages binary tree
# - data tree


# Default values repo
# ---------------------------------------------------------------------------------------------------------------------
HUB:=git.postgrespro.ru
PROJECT:=pgpro-dev/postgrespro

# Default - source code tree
# ---------------------------------------------------------------------------------------------------------------------
# REPO:=$(shell echo ~)
# LINK:=$(HUB)/$(PROJECT)

# Makefile не раскрывает ~, поэтому так:
REPO:=$(shell echo ~)
LINK:=pgpro


# Default values configure
# ---------------------------------------------------------------------------------------------------------------------
CC:=/usr/bin/gcc-15
CFLAGS1:="-std=gnu15"

# Makefile.global
# ---------------------------------------------------------------------------------------------------------------------
  # A makefile that includes this file needs to set the variable `subdir' to the relative path from the top to itself
  # and `top_builddir' to the relative path from itself to the top before including this file.
  # (The "top" is the parent directory of the directory this file is in.)
  #
  # override TAG_MG_PATH is переопределяются, /src/Makefile.global перезапгружаются раз при запуске этого makefile

subdir = $(realpath --relative-to=$(REPO)/$(LINK) $(pwd))
top_builddir = $(realpath --relative-to=$(pwd) $(REPO)/$(LINK))

-include $(REPO)/$(LINK)/src/Makefile.global


override TAG_MG_PATH:="$(REPO)/$(LINK)/src/Makefile.global"

ifneq ($(wildcard $(REPO)/$(LINK)/src/Makefile.global),)
    override TAG_MG_DATE := $(shell stat -c %y "$(REPO)/$(LINK)/src/Makefile.global")
else
    override TAG_MG_DATE := "is not exist as ${TAG_MG_PATH} "
endif

# Cluster
# ---------------------------------------------------------------------------------------------------------------------
  # make -s start psql stop REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'  COMMAND="select version();"
  #

initdb:
	$(MAKE) -s cluster-initdb
#
#initdb: do-install
#	$(MAKE) -s cluster-initdb SWITCH=1 - это будем брать mk.global из установленной директории и HASH=$(shell коммит , в директории управляющего мейка будет файл с таким именем в нем путь к инсталяции по этому коммиту)

start:
	$(MAKE) -s cluster-start

restart:
	$(MAKE) -s cluster-restart

stop:
	$(MAKE) -s cluster-stop

status:
	$(MAKE) -s cluster-status

delete: stop
	$(MAKE) -s cluster-delete

psql:
	$(MAKE) -s cluster-psql

psql-f:
	$(MAKE) -s cluster-psql-f

test:
	$(MAKE) -s cluster-test


PGDATA:=${prefix}/data

FILENAME:=$(shell pwd)/.pgsql
DB:='postgres'

cluster-%:
	$(begin) echo "Goal Makefile by Cluster - $*" && cd ${bindir} && \
	case "$*" in \
	  config) \
	    ./pg_config $(end) ;; \
	  initdb) \
	    ./initdb -D "$(PGDATA)" $(INITDB_PARAMS) $(end) ;; \
	  start|stop|restart|status) \
	    ./pg_ctl "$*" -D "$(PGDATA)" -l "${bindir}/logfile" -t 120 $(continue) ;; \
	  psql) \
	    ./psql --pset=pager=off -d 'postgres' -c "$(COMMAND)" $(continue) ;; \
	  psql-f) \
	    ./psql --pset=pager=off -d $(DB) -f $(FILENAME) $(continue) ;; \
	  delete) \
	    test -d ${prefix} && rm -rf ${prefix} $(end) ;; \
	  test) \
	    echo "PGDATA : $(PGDATA)" ;; \
	esac

# Можно постоить исходя из данных pg_config

# Multiple launch
# ---------------------------------------------------------------------------------------------------------------------
  # make -s stack REPO=~ BRANCHES='REL_17_STABLE REL_18_STABLE'

.PHONY: $(BRANCHES)

stack: $(BRANCHES)

$(BRANCHES):
	$(begin) echo "Into branch : $@" $(end)
	#$(begin) $(MAKE) -s log BRANCH=$@ $(end)

# Makefile by Repo
# ---------------------------------------------------------------------------------------------------------------------
  # make -s prefix go-all go-check go-prefix REPO=~
  # в таком вызове не происходит повторного вызова цели configure от  go-check и от go-prefix так как при выстраивании целей
  # в семанитчестком дереве исполняется только одна первая на пути исполнения целей какая-то одинаковая цель
  #
  # make -s clone git-reset prefix go-all go-check go-prefix initdb  REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
  # make -s go-install initdb REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
  #
  # make -s reset go-check REPO=~
  #
  # Комментарий к go-prefix:
  # Ошибка может быть двоякой с одной стороны Makefile.global не существует до configure поэтому мягкий include на
  # начальном этапе ничего не вставляет и переменная prefix не определена, перед инсталяцией обязателен чек.
  # Но мы не можем заранее знать какие директории заданы а какие уже могли быть в Env-айременте.

BUILD:=
EXTENSION1:=
EXT:=

# ? EXTENSION - занята
# err: make -s reset configure go-check REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
# ok: make -s reset configure go-check REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
# err: make -s go-check REPO=~  EXTENSION=contrib/postgres_fdw
# ok: make -sf Makefile -j$(nproc) -C  /home/jomikk/github.com/postgres/postgres/contrib/postgres_fdw check
# ok: make -s go-check REPO=~  EXTENSION=contrib/postgres_fdw

.PHONY: do-%

test1:
	echo "Location : $(REPO)/$(LINK)/$(BUILD)$(EXTENSION1)" && \
	make -sf Makefile -j$(nproc) -C  /home/jomikk/pgpro/contrib/postgres_fdw check MAKELEVEL=0

test2:
	echo "Location : $(REPO)/$(LINK)/$(BUILD)$(EXT)" && \
	make -sf Makefile -j$(nproc) -C  $(REPO)/$(LINK)/$(BUILD)$(EXT) check MAKELEVEL=0

test3:
	echo "Location : $(REPO)/$(LINK)/$(BUILD)$(EXT)" && \
	make -sf Makefile -j$(nproc) -C $(REPO)/$(LINK)/$(BUILD)$(EXT) MAKELEVEL=1

do-%:
	$(begin) \
	  echo "Goal Makefile by Repo - $*" && \
	  echo "Location : $(REPO)/$(LINK)/$(BUILD)$(EXT)" &&	\
	  echo $@" : Count: $(words $(MAKEFILE_LIST)), level: $(MAKELEVEL)" && \
	  $(MAKE) -sf Makefile -j1 -C $(REPO)/$(LINK)/$(BUILD)$(EXT) "$*" MAKELEVEL=0 \
	$(end)

do2-%:
	$(begin) \
	  echo "Goal Makefile by Repo - $*" && \
	  echo "Location : $(REPO)/$(LINK)/$(BUILD)$(EXT)" &&	\
	  $(MAKE) -sf Makefile -C $(REPO)/$(LINK)/$(BUILD)$(EXT) "$*" \
	$(end)

# MARK - если понадобится два сервера с одного коммита или как то их именовать
MARK:=
PREFIX:=$(REPO)/$(PROJECT)/$(MARK)

# Configure of build into directory clone
configure: log
	$(begin) \
	  cd $(REPO)/$(LINK)/$(BUILD) && \
	  echo "1. Location, cc, cflags, prefix : $$(pwd), $(CC), $(CFLAGS1), $(PREFIX)" && \
	  CC=$(CC) CPPFLAGS="$(CPPFLAGS)" CFLAGS="$(CFLAGS1)" LDFLAGS="$(LDFLAGS)" \
	  ./configure --prefix=$(PREFIX) $(CONFIGURE_PARAMS) --quiet \
	  echo "2. Location, cc, cflags, prefix : $$(pwd), $(CC), $(CFLAGS1), $(PREFIX)" && \
	$(end)

# # Configure of build в директории расположения этого файла, но файл дожен называться иначе или его перезатрет копирование
# configure: log
#	$(begin) \
#	  echo "Location : $$(pwd)" && \
#	  CC=$(CC) CPPFLAGS="$(CPPFLAGS)" CFLAGS="$(CFLAGS)" LDFLAGS="$(LDFLAGS)" \
#	  $(REPO)/$(LINK)/configure $(CONFIGURE_PARAMS) --quiet \
#	$(end)

go-prefix:
	$(MAKE) -s prefix

prefix:
	$(begin) ps -p $$PPID -o ppid,pid && echo "File, date, value  --prefix : ${TAG_MG_PATH}, ${TAG_MG_DATE}, ${prefix}" $(end)

# Self
# ---------------------------------------------------------------------------------------------------------------------
list-mk:
	@echo "Всего файлов: $(words $(MAKEFILE_LIST))"
	@echo ""
	@echo "Порядок загрузки:"
	@$(foreach n,$(shell seq 1 $(words $(MAKEFILE_LIST))),\
	echo "$(n). $(word $(n),$(MAKEFILE_LIST))";)

# Git
# ---------------------------------------------------------------------------------------------------------------------
  # make -s branch log REPO=~
  # branch требует checkout и он будет выполнен вплоть от repo, но цель log, хоть и требует commit,
  # выполнятся которая не будет

grep-branch-%: commit
	echo "$(lastword $(MAKEFILE_LIST))"
	git -C $(REPO)/$(LINK) --no-pager branch -a | grep '$*' | sed 's/^[[:space:]]*//; s/[[:space:]]*$$//'

grep-tag-%: commit
	echo "$(lastword $(MAKEFILE_LIST))"
	@$(MAKE) -f $(lastword $(MAKEFILE_LIST)) -s tag | grep '$*'

# git-branch: commit
#	git -C $(REPO)/$(LINK) --no-pager branch -a
#
# git-tag: commit
#	git -C $(REPO)/$(LINK) --no-pager tag -n

GITLOG_COUNT:=5

log: commit
	$(begin) git -C $(REPO)/$(LINK) --no-pager log -n $(GITLOG_COUNT) --pretty=format:$(log-format) --date=iso $(end)

reset: commit
	$(begin) echo "LINK: $(LINK)" && git -C $(REPO)/$(LINK) clean -dfxq && git -C $(REPO)/$(LINK) reset --hard  $(end)

branch: checkout
	$(begin) echo -e "\033[92m Origin branch : $$(git -C $(REPO)/$(LINK) branch -vv) \033[0m" $(end)

commit: checkout
	$(begin) echo -e "\033[92mCurrent commit : $$(git -C $(REPO)/$(LINK) rev-parse HEAD) \033[0m" $(end)

BRANCH:=

checkout: fetch
	$(begin) test "${BRANCH}" = "" && ( : $(end-skip)) || (git -C $(REPO)/$(LINK) checkout ${BRANCH} $(end))

checkout-%: fetch
	$(begin) test "$*" = "" && ( : $(end-skip)) || (git -C $(REPO)/$(LINK) checkout "$*" $(end))

fetch: clone
	$(begin) git -C $(REPO)/$(LINK) fetch --all $(end)

clone: repo
	$(begin) echo "LINK: $(LINK)"
	test -d $(REPO)/$(LINK) \
	     && ( git -C $(REPO)/$(LINK) remote -v | grep "git@$(HUB):$(PROJECT).git" $(end-skip) ) \
	     || ( git clone git@$(HUB):$(PROJECT).git $(REPO)/$(LINK)                 $(end)  )

repo:
	$(begin) echo "REPO: $(REPO)" && test -d $(REPO) $(end)

source:
	@test -d $(REPO)/$(LINK) \
	  && ( git -C $(REPO)/$(LINK) remote -v | grep "git@$(HUB):$(PROJECT).git" >/dev/null && echo $(REPO)/$(LINK) )

show:
	@echo "--prefix=${prefix}, --datadir=${datadir}"

# Macros
# ---------------------------------------------------------------------------------------------------------------------
define begin
  echo -e "\033[36m[Run] $@\033[0m" &&
endef

define end
  && echo -e "\033[32m[Ok] $@\033[0m" || (echo -e "\033[31m[Err] $@\033[0m" && exit 1)
endef

define end-skip
  && echo -e "\033[35m[Skip] $@\033[0m" || (echo -e "\033[31m[Err] $@\033[0m" && exit 1)
endef

define continue
  && echo -e "\033[32m[Ok] $@\033[0m" || echo -e "\033[35m[Skip] $@\033[0m"
endef

define log-format
"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
endef

define test
  $(MAKE) -s go-check && echo "Test end ... "
endef


