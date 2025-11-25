

# Makefile for manager postgres
# cd ~/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/makefiles/Makefile-in-action

HUB=github.com
PROJECT=postgres/postgres

REPO:=~/Development/Repo
LINK:=$(HUB)/$(PROJECT)

CC='/usr/bin/gcc-15'

subdir = $(realpath --relative-to=$(REPO)/$(LINK) $(pwd))
top_builddir = $(realpath --relative-to=$(pwd) $(REPO)/$(LINK))

-include $(REPO)/$(LINK)/src/Makefile.global


# Переменные переопределяются, скрипты перезапускаются всякий раз при запуске этого makefile
override TAG_MG_PATH:="$(REPO)/$(LINK)/src/Makefile.global"

ifneq ($(wildcard $(REPO)/$(LINK)/src/Makefile.global),)
    override TAG_MG_DATE := $(shell stat -c %y "$(REPO)/$(LINK)/src/Makefile.global")
else
    override TAG_MG_DATE := "is not exist as ${TAG_MG_PATH} "
endif

#  make -s start psql stop REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'  COMMAND="select version();"
#  make -s start psql stop REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'  COMMAND="select version();"
#  make -s start psql stop REPO=~ COMMAND="select version();"
#psql:
#	$(begin) cd ${prefix}/bin && ./psql --pset=pager=off -d 'postgres' -c "$(COMMAND)" $(continue)

# Cluster
# -----------------------------------------------------------------------------
initdb: go-install
	$(MAKE) -s cluster-initdb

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

cluster-%:
	$(begin) echo "Goal Makefile by Cluster - $*" && cd ${prefix}/bin && \
	case "$*" in \
	  initdb) \
	    ./initdb -D "${prefix}/data" $(INITDB_PARAMS) $(end) ;; \
	  start|stop|restart|status) \
	    ./pg_ctl "$*" -D "${prefix}/data" -l "${prefix}/bin/logfile" -t 120 $(continue) ;; \
	  psql) \
	    ./psql --pset=pager=off -d 'postgres' -c "$(COMMAND)" $(continue) ;; \
	  delete) \
	    rm -rf ${prefix}/bin ${prefix}/data ;; \
	esac


# Makefile
# -----------------------------------------------------------------------------
# example: make -sf mpg.mk inst REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
#          mpg.mk -> Makefile
#          make -s git-reset conf inst REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
#make -C $(REPO)/$(LINK) -sj$(proc) all
# -----------------------------------------------------------------------------
#  make -s go-check REPO=~
BUILD:=

go-%: configure
	$(begin) echo "Goal Makefile by Repo - $*" && echo "Location : $(REPO)/$(LINK)/$(BUILD)" &&	$(MAKE) -C $(REPO)/$(LINK)/$(BUILD) -sf Makefile -j$(proc) "$*" $(end)

#  make -s prefix go-all go-check go-prefix REPO=~
# в таком вызове не происходит повторного вызова цели configure от  go-check и от go-prefix так как при выстраивании целей
# в семанитчестком дереве исполняется только одна первая на пути исполнения целей какая-то одинаковая цель

# make -s clone git-reset prefix go-all go-check go-prefix initdb  REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
# make -s go-install initdb REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'

# Сконфигурировать под сборку в директории клона
configure: log
	$(begin) \
	  cd $(REPO)/$(LINK)/$(BUILD) && \
	  echo "Location : $$(pwd)" && \
	  CC=$(CC) CPPFLAGS="$(CPPFLAGS)" CFLAGS="$(CFLAGS)" LDFLAGS="$(LDFLAGS)" \
	  ./configure $(CONFIGURE_PARAMS) --quiet \
	$(end)


## Собрать в  в директории расположения этого файла
#inst:
#	echo -e "\033[36m[Run] inst\033[0m"
#	pwd \
#	&& $(MAKE) -sf Makefile -j$(proc) \
#	&& echo "[Ok] make install"

## Сконфигурировать под сборку в директории расположения этого файла, но файл дожен называться иначе или его перезатрет копирование
#conf: log
#	echo -e "\033[36m[Run] conf\033[0m"
#	CC=$(CC) CPPFLAGS="$(CPPFLAGS)" CFLAGS="$(CFLAGS)" LDFLAGS="$(LDFLAGS)" $(REPO)/$(LINK)/configure $(CONFIGURE_PARAMS) --quiet \
#	&& echo -e "\033[32m[Ok] configure\033[0m" || echo -e "\033[31m[Err] configure\033[0m"

go-prefix:
	$(MAKE) -s prefix

#Ошибка может быть двоякой с одной стороны Makefile.global не существует до configure поэтому мягкий include на
#начальном этапе ничего не вставляет и переменная prefix не определена, перед инсталяцией обязателен чек.
#Но мы не можем заранее знать какие директории заданы а какие уже могли быть в Env-айременте.

prefix:
	$(begin) ps -p $$PPID -o ppid,pid && echo "File, date, value  --prefix : ${TAG_MG_PATH}, ${TAG_MG_DATE}, ${prefix}" $(end)

# Self
# -----------------------------------------------------------------------------
list-all-makefiles:
	@echo "Всего файлов: $(words $(MAKEFILE_LIST))"
	@echo ""
	@echo "Порядок загрузки:"
	@$(foreach n,$(shell seq 1 $(words $(MAKEFILE_LIST))),\
	echo "$(n). $(word $(n),$(MAKEFILE_LIST))";)

# Git
# -----------------------------------------------------------------------------


grep-branch-%: commit
	echo "$(lastword $(MAKEFILE_LIST))"
	git -C $(REPO)/$(LINK) --no-pager branch -a | grep '$*' | sed 's/^[[:space:]]*//; s/[[:space:]]*$$//'

grep-tag-%: commit
	echo "$(lastword $(MAKEFILE_LIST))"
	@$(MAKE) -f $(lastword $(MAKEFILE_LIST)) -s tag | grep '$*'

#branch: commit
#	git -C $(REPO)/$(LINK) --no-pager branch -a
#
#tag: commit
#	git -C $(REPO)/$(LINK) --no-pager tag -n

# make -s branch log REPO=~
# branch требует checkout и он будет выполнен вплоть от repo, но цель log, хоть и требует commit,
# выполнятся которая не будет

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

fetch: clone
	$(begin) git -C $(REPO)/$(LINK) fetch --all $(end)

clone: repo
	$(begin) echo "LINK: $(LINK)"
	test -d $(REPO)/$(LINK) \
	     && ( git -C $(REPO)/$(LINK) remote -v | grep "git@$(HUB):$(PROJECT).git" $(end-skip) ) \
	     || ( git clone git@$(HUB):$(PROJECT).git $(REPO)/$(LINK)                 $(end)  )

repo:
	$(begin) echo "REPO: $(REPO)" && test -d $(REPO) $(end)

# Macros
# -----------------------------------------------------------------------------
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
