

# Makefile for manager postgres
# cd ~/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/makefiles/Makefile-in-action

# What can you grow in gardens of open source? (Что можно вырастить в садах открытого исходного кода?)
# - source code tree
# - project build tree
# - install tree or packages binary tree
# - data tree


# Default repo thr PostgresPro
# ---------------------------------------------------------------------------------------------------------------------
HUB:=git.postgrespro.ru
PROJECT:=pgpro-dev/postgrespro

# Default repo the Vanilla
# ---------------------------------------------------------------------------------------------------------------------
# HUB:=github.com
# PROJECT:=postgres/postgres


# Default:
# ---------------------------------------------------------------------------------------------------------------------
# REPO:=$(shell echo ~)
# LINK:=$(HUB)/$(PROJECT)

# SOURCE_CODE_TREE:=$(REPO)/$(LINK)
# BUILD_TREE:=$(SOURCE_CODE_TREE)/build_tree
# INSTALL_TREE:=$(BUILD_TREE)/install_tree
# DATA_TREE:=$(INSTALL_TREE)/data_tree

# Makefile не раскрывает ~, поэтому так:
REPO:=$(shell echo ~)
LINK:=pgpro


NODE:=nodes/1

# c - cluster
SOURCE_CODE_TREE:=$(REPO)/$(LINK)

A_SOURCE_CODE_TREE:=$(REPO)/$(NODE)/a
BUILD_TREE:=$(REPO)/$(NODE)/build
INSTALL_TREE:=$(REPO)/$(NODE)/install
DATA_TREE:=$(REPO)/$(NODE)/pgdata

tree-ls-%:
	case "$*" in \
	  repo) echo "$(SOURCE_CODE_TREE)" ;; \
	  build) echo "$(BUILD_TREE)" ;; \
	  install) echo "$(INSTALL_TREE)" ;; \
	  pgdata) echo "$(DATA_TREE)" ;; \
	esac

tree-show-%:
	$(begin) \
	case "$*" in \
	  a) echo "build tree : $(SOURCE_CODE_TREE)" ;; \
	  b) echo "build tree : $(BUILD_TREE)" ;; \
	  c) echo "install tree : $(INSTALL_TREE)" ;; \
	  d) echo "data tree : $(DATA_TREE)" ;; \
	esac \
	$(end)

tree-show: tree-show-a tree-show-b tree-show-c tree-show-d

tree-delete-%:
	$(begin) echo "Goal Delete ($*):" && \
	case "$*" in \
	  b) echo "build tree : $(BUILD_TREE)" && test -d $(BUILD_TREE) && rm -rf $(BUILD_TREE) || : ;; \
	  c) echo "install tree : $(INSTALL_TREE)" && test -d $(INSTALL_TREE) && rm -rf $(INSTALL_TREE) || : ;; \
	  d) echo "data tree : $(DATA_TREE)" && test -d $(DATA_TREE) && rm -rf $(DATA_TREE) || : ;; \
	esac \
	$(end)

tree-delete: tree-delete-d tree-delete-c tree-delete-b

# Вычисляем в момент применения, поэтому =
#BUILD_TO_SOURCE=$(realpath --relative-to=$(BUILD_TREE) $(SOURCE_CODE_TREE))

# Default values configure
# ---------------------------------------------------------------------------------------------------------------------
CC_:=/usr/bin/gcc-15
CFLAGS_:="-std=gnu17 -O0"

# Makefile.global
# ---------------------------------------------------------------------------------------------------------------------
  # A makefile that includes this file needs to set the variable `subdir' to the relative path from the top to itself
  # and `top_builddir' to the relative path from itself to the top before including this file.
  # (The "top" is the parent directory of the directory this file is in.)
  #
  # override TAG_MG_PATH is переопределяются, /src/Makefile.global перезапгружаются раз при запуске этого makefile

subdir = $(realpath --relative-to=$(BUILD_TREE) $(pwd))
top_builddir = $(realpath --relative-to=$(pwd) $(BUILD_TREE))

-include $(BUILD_TREE)/src/Makefile.global


override TAG_MG_PATH:="$(BUILD_TREE)/src/Makefile.global"

ifneq ($(wildcard $(BUILD_TREE)/src/Makefile.global),)
    override TAG_MG_DATE := $(shell stat -c %y "$(BUILD_TREE)/src/Makefile.global")
else
    override TAG_MG_DATE := "is not exist as ${TAG_MG_PATH} "
endif

# Cluster
# ---------------------------------------------------------------------------------------------------------------------
  # make -s start psql stop REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'  COMMAND="select version();"
  #

initdb:
	$(MAKE) -s cluster-initdb

initdb-repeat: tree-delete-d initdb
#
#initdb: do-install
#	$(MAKE) -s cluster-initdb SWITCH=1 - это будем брать mk.global из установленной директории и HASH=$(shell коммит , в директории управляющего мейка будет файл с таким именем в нем путь к инсталяции по этому коммиту)

#.PHONY: config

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

psql-c:
	$(MAKE) -s cluster-psql

psql-f:
	$(MAKE) -s cluster-psql-f

test:
	$(MAKE) -s cluster-test

config2:
	$(MAKE) -s cluster-config

FILENAME:=$(shell pwd)/.pgsql
DB:='postgres'

.PHONY: cluster-%

cluster-%:
	$(begin) echo "Goal Makefile by Cluster - $*" && cd ${bindir} && \
	case "$*" in \
	  config) \
	    ./pg_config $(end) ;; \
	  initdb) \
	    ./initdb -D "$(DATA_TREE)" $(INITDB_PARAMS) $(end) ;; \
	  start|stop|restart|status) \
	    ./pg_ctl "$*" -D "$(DATA_TREE)" -l "${bindir}/logfile" -t 120 $(continue) ;; \
	  psql-c) \
	    ./psql --pset=pager=off -d 'postgres' -c "$(COMMAND)" $(continue) ;; \
	  psql-f) \
	    ./psql --pset=pager=off -d $(DB) -f $(FILENAME) $(continue) ;; \
	  delete) \
	    test -d ${prefix} && rm -rf ${prefix} $(end) ;; \
	  test) \
	    echo "DATA_TREE : $(DATA_TREE)" ;; \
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

EXT:=

# ? EXTENSION - занята
# err: make -s reset configure go-check REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
# ok: make -s reset configure go-check REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
# err: make -s go-check REPO=~  EXTENSION=contrib/postgres_fdw
# ok: make -sf Makefile -j$(nproc) -C  /home/jomikk/github.com/postgres/postgres/contrib/postgres_fdw check
# ok: make -s go-check REPO=~  EXTENSION=contrib/postgres_fdw

.PHONY: do-%

do-%:
	$(begin) \
	  echo "Goal Makefile by Repo - $*" && \
	  echo "Location : $(BUILD_TREE)/$(EXT)" &&	\
	  echo $@" : count: $(words $(MAKEFILE_LIST)), level: $(MAKELEVEL)" && \
	  $(MAKE) -sf Makefile -j1 -C $(BUILD_TREE)/$(EXT) "$*" MAKELEVEL=0 \
	$(end)

do2-%:
	$(begin) \
	  echo "Goal Makefile by Repo - $*" && \
	  echo "Location : $(BUILD_TREE)/$(EXT)" &&	\
	  $(MAKE) -sf Makefile -C $(BUILD_TREE)/$(EXT) "$*" \
	$(end)

# # Configure of build в директории расположения этого файла, но файл дожен называться иначе или его перезатрет копирование
# configure: log
#	$(begin) \
#	  echo "Location : $$(pwd)" && \
#	  CC=$(CC) CPPFLAGS="$(CPPFLAGS)" CFLAGS="$(CFLAGS)" LDFLAGS="$(LDFLAGS)" \
#	  $(SOURCE_CODE_TREE)/configure $(CONFIGURE_PARAMS) --quiet \
#	$(end)

go-prefix:
	$(MAKE) -s prefix

prefix:
	$(begin) ps -p $$PPID -o ppid,pid && echo "File, date, value  --prefix : ${TAG_MG_PATH}, ${TAG_MG_DATE}, ${prefix}" $(end)

show:
	@echo "--prefix=${prefix}, --bindir=${bindir} --datadir=${datadir}"


# Configure - Management the Build tree
# ---------------------------------------------------------------------------------------------------------------------
.PHONY: configure, configure-help

configure-help:
	$(begin) cd $(SOURCE_CODE_TREE) && ./configure --help $(end)

# Configure of build into directory clone
# NOTE: Если не удалять дерево сборки, изменение переменных CFLAGS инициирует пересборку, но не меяет прежние настройки
configure1: log delete-b configure2
	$(begin) : $(end)

configure2: log
	$(begin) \
	  mkdir -p $(BUILD_TREE) && \
	  cd $(BUILD_TREE) && \
	  echo "Location, cc, cflags : $$(pwd), $(CC_), $(CFLAGS_)" && \
	  CC=$(CC_) CFLAGS="$(CFLAGS_)" \
	  $(SOURCE_CODE_TREE)/configure --prefix=$(INSTALL_TREE) $(CONFIGURE_PARAMS) --quiet \
	$(end)

configure-repeat: do-clean configure2 ;	$(begin) : $(end)

# Self
# ---------------------------------------------------------------------------------------------------------------------
list-mk:
	@echo "Count mk files : $(words $(MAKEFILE_LIST))"
	@echo "Order of upload :"
	@$(foreach n,$(shell seq 1 $(words $(MAKEFILE_LIST))), echo "$(n). $(word $(n),$(MAKEFILE_LIST))";)

# Git - Management the Source code tree
# ---------------------------------------------------------------------------------------------------------------------
  # make -s branch log REPO=~
  # branch требует checkout и он будет выполнен вплоть от repo, но цель log, хоть и требует commit,
  # выполнятся которая не будет

grep-branch-%: commit
	echo "$(lastword $(MAKEFILE_LIST))"
	git -C $(SOURCE_CODE_TREE) --no-pager branch -a | grep '$*' | sed 's/^[[:space:]]*//; s/[[:space:]]*$$//'

grep-tag-%: commit
	echo "$(lastword $(MAKEFILE_LIST))"
	@$(MAKE) -f $(lastword $(MAKEFILE_LIST)) -s tag | grep '$*'

# git-branch: commit
#	git -C $(SOURCE_CODE_TREE) --no-pager branch -a
#
# git-tag: commit
#	git -C $(SOURCE_CODE_TREE) --no-pager tag -n

GITLOG_COUNT:=5

log: commit
	$(begin) git -C $(SOURCE_CODE_TREE) --no-pager log -n $(GITLOG_COUNT) --pretty=format:$(log-format) --date=iso $(end)

reset: commit
	$(begin) echo "LINK: $(LINK)" && git -C $(SOURCE_CODE_TREE) clean -dfxq && git -C $(SOURCE_CODE_TREE) reset --hard  $(end)

branch: checkout
	$(begin) echo -e "\033[92m Origin branch : $$(git -C $(SOURCE_CODE_TREE) branch -vv) \033[0m" $(end)

commit: checkout
	$(begin) echo -e "\033[92mCurrent commit : $$(git -C $(SOURCE_CODE_TREE) rev-parse HEAD) \033[0m" $(end)

BRANCH:=

checkout: fetch
	$(begin) test "${BRANCH}" = "" && ( : $(end-skip)) || (git -C $(SOURCE_CODE_TREE) checkout ${BRANCH} $(end))

checkout-%: fetch
	$(begin) test "$*" = "" && ( : $(end-skip)) || (git -C $(SOURCE_CODE_TREE) checkout "$*" $(end))

fetch: clone
	$(begin) git -C $(SOURCE_CODE_TREE) fetch --all $(end)

remote-branch: clone
	@test -d $(SOURCE_CODE_TREE) \
	  && ( git -C $(SOURCE_CODE_TREE) remote -v | grep "git@$(HUB):$(PROJECT).git" >/dev/null && echo $(SOURCE_CODE_TREE) )

copy-clone: repo
	$(begin) echo "LINK: $(A_SOURCE_CODE_TREE)"
	test -d $(A_SOURCE_CODE_TREE) \
	     && ( git -C $(A_SOURCE_CODE_TREE) remote -v | grep "git@$(HUB):$(PROJECT).git" $(end-skip) ) \
	     || ( git clone file://$(SOURCE_CODE_TREE) $(A_SOURCE_CODE_TREE)                 $(end)  )

clone: repo
	$(begin) echo "LINK: $(SOURCE_CODE_TREE)"
	test -d $(SOURCE_CODE_TREE) \
	     && ( git -C $(SOURCE_CODE_TREE) remote -v | grep "git@$(HUB):$(PROJECT).git" $(end-skip) ) \
	     || ( git clone git@$(HUB):$(PROJECT).git $(SOURCE_CODE_TREE)                 $(end)  )

repo:
	$(begin) echo "REPO: $(REPO)" && test -d $(REPO) $(end)

# Other
# ---------------------------------------------------------------------------------------------------------------------
uuid: ; @cat /proc/sys/kernel/random/uuid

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


