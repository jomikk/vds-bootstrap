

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
psql:
	echo -e "\033[36m[Run] $@\033[0m"
	echo $$(pwd) \
	&& ${prefix}/bin/psql --pset=pager=off -U 'test' -d 'postgres' -c "$(COMMAND)" \
	&& echo -e "\033[32m[Ok] $@\033[0m" || echo -e "\033[35m[Skip] $@\033[0m"

# Cluster
# -----------------------------------------------------------------------------
init: inst
	echo -e "\033[36m[Run] $@\033[0m"
	mkdir -p ${prefix}/data \
	&& cd ${prefix}/bin \
	&& echo "123456" > .init_pass \
	&& ./initdb -D "${prefix}/data" --username='test' --pwfile=".init_pass" $(INITDB_PARAMS) \
	&& rm -f .init_pass \
	&& echo -e "\033[32m[Ok] $@\033[0m" || (echo -e "\033[31m[Err] $@\033[0m" && exit 1)

start: init
	echo -e "\033[36m[Run] $@\033[0m"
	cd ${prefix}/bin \
	&& ./pg_ctl start -D "${prefix}/data" -l "${prefix}/bin/logfile" -t 120 \
	&& echo -e "\033[32m[Ok] $@\033[0m" || echo -e "\033[35m[Skip] $@\033[0m"

restart:
	echo -e "\033[36m[Run] $@\033[0m"
	cd ${prefix}/bin \
	&& ./pg_ctl restart -D "${prefix}/data" -l "${prefix}/bin/logfile" -t 120 \
	&& echo -e "\033[32m[Ok] $@\033[0m" || echo -e "\033[35m[Skip] $@\033[0m"

stop:
	echo -e "\033[36m[Run] $@\033[0m"
	cd ${prefix}/bin \
	&& ./pg_ctl stop -D "${prefix}/data" \
	&& echo -e "\033[32m[Ok] $@\033[0m" || echo -e "\033[35m[Skip] $@\033[0m"

status:
	echo -e "\033[36m[Run] $@\033[0m"
	cd ${prefix}/bin \
	&& ./pg_ctl status -D "${prefix}/data" \
	&& echo -e "\033[32m[Ok] $@\033[0m" || echo -e "\033[35m[Skip] $@\033[0m"

# Build
# example: make -sf mpg.mk inst REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
#          mpg.mk -> Makefile
#          make -s git-reset conf inst REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
#make -C $(REPO)/$(LINK) -sj$(proc) all
# -----------------------------------------------------------------------------
# Собрать в директории клона
inst: prefix build
	echo -e "\033[36m[Run] $@\033[0m"
	echo "Get Prefix"
	$(MAKE) -s prefix
	$(MAKE) -C $(REPO)/$(LINK)/$(INTERNAL) -sf Makefile install \
	&& echo -e "\033[32m[Ok] $@\033[0m" || (echo -e "\033[31m[Err] $@\033[0m" && exit 1)

#Ошибка может быть двоякой с одной стороны Makefile.global не существует до configure поэтому мягкий include на
#начальном этапе ничего не вставляет и переменная prefix не определена, перед инсталяцией обязателен чек.
#Но мы не можем заранее знать какие директории заданы а какие уже могли быть в Env-айременте.

prefix:
	echo -e "\033[36m[Run] $@\033[0m" \
	&& ps -p $$PPID -o ppid,pid \
	&& echo "File  --prefix : ${TAG_MG_PATH}" \
	&& echo "Date  --prefix : ${TAG_MG_DATE}" \
	&& echo "Value --prefix : ${prefix}" \
	&& echo -e "\033[32m[Ok] $@\033[0m" || (echo -e "\033[31m[Err] $@\033[0m" && exit 1)

# make -s git-reset conf build REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
INTERNAL:=

build: conf
	echo -e "\033[36m[Run] $@\033[0m"
	echo "Build path: $(REPO)/$(LINK)/$(INTERNAL)"
	$(MAKE) -C $(REPO)/$(LINK)/$(INTERNAL) -sf Makefile -j$(proc) \
	&& echo -e "\033[32m[Ok] $@\033[0m" || (echo -e "\033[31m[Err] $@\033[0m" && exit 1)

# Сконфигурировать под сборку в директории клона
conf: log
	echo -e "\033[36m[Run] $@\033[0m"
	cd $(REPO)/$(LINK) && pwd \
	&& CC=$(CC) CPPFLAGS="$(CPPFLAGS)" CFLAGS="$(CFLAGS)" LDFLAGS="$(LDFLAGS)" ./configure $(CONFIGURE_PARAMS) --quiet \
	&& echo -e "\033[32m[Ok] $@\033[0m" || (echo -e "\033[31m[Err] $@\033[0m" && exit 1)

# В Makefile
list-all-makefiles:
	@echo "Всего файлов: $(words $(MAKEFILE_LIST))"
	@echo ""
	@echo "Порядок загрузки:"
	@$(foreach n,$(shell seq 1 $(words $(MAKEFILE_LIST))),\
	echo "$(n). $(word $(n),$(MAKEFILE_LIST))";)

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

# Git
# -----------------------------------------------------------------------------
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

GITLOG_COUNT:=5

log: clone
	echo -e "\033[36m[Run] log\033[0m"
	git -C $(REPO)/$(LINK) --no-pager log -n $(GITLOG_COUNT) \
	--pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso \
	&& echo -e "\033[32m[Ok] log\033[0m" || echo -e "\033[31m[Err] log\033[0m"

git-reset: repo
	echo -e "\033[36m[Run] git-reset\033[0m"
	echo "LINK: $(LINK)"
	git -C $(REPO)/$(LINK) clean -dfxq && git -C $(REPO)/$(LINK) reset --hard \
	&& echo -e "\033[32m[Ok] git-reset\033[0m" || echo -e "\033[31m[Err] git-reset\033[0m"

clone: repo
	echo -e "\033[36m[Run] clone\033[0m"
	echo "LINK: $(LINK)"
	test -d $(REPO)/$(LINK) \
	&& (git -C $(REPO)/$(LINK) remote -v | grep "git@$(HUB):$(PROJECT).git" && echo -e "\033[35m[Skip] clone\033[0m" || exit 1) \
	|| (git clone git@$(HUB):$(PROJECT).git $(REPO)/$(LINK) && echo -e "\033[32m[Ok] clone\033[0m" || echo -e "\033[31m[Err] clone\033[0m")

repo:
	$(begin) : $(end)
	$(begin) echo "REPO: $(REPO)" && test -d $(REPO) $(end)
	$(begin) \
	echo "REPO: $(REPO)" &&\
	test -d $(REPO) \
	$(end)


define begin
	echo -e "\033[36m[Run] $@\033[0m" &&
endef

define end
 	&& echo -e "\033[32m[Ok] $@\033[0m" || (echo -e "\033[31m[Err] $@\033[0m" && exit 1)
endef
