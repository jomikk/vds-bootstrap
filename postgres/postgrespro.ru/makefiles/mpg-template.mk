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
REPO:=~/Development/Repo
LINK:=$(HUB)/$(PROJECT)

GITLOG_COUNT:=5

TIMEPOINT="$$(date +%s).$$(date +%9N)"
LOG=~/pg-test.log


# Без указания subdirб top_builddir будет ошибка
# $ make -sf mpg.mk REPO=~ prefix
# /home/jomikk/github.com/postgres/postgres/src/Makefile.global:573: /src/Makefile.port: No such file or directory
# make: *** No rule to make target '/src/Makefile.port'.  Stop.
subdir = $(realpath --relative-to=$(REPO)/$(LINK) $(pwd))
top_builddir = $(realpath --relative-to=$(pwd) $(REPO)/$(LINK))
-include $(REPO)/$(LINK)/src/Makefile.global


# GNUmakefile
# -----------------------------------------------------------------------------
.PHONY:  check1 installcheck1

check1:
	cd $(REPO)/$(LINK) && pwd && $(MAKE) -s check \
	&& echo "[Ok][${TIMEPOINT}] make check" | tee -a ${LOG}

check2:
	$(MAKE) -C $(REPO)/$(LINK)  -s check \
	&& echo "[Ok][${TIMEPOINT}] make check" | tee -a ${LOG}
#	$(MAKE) -C . $@


installcheck1: start
	cd $(REPO)/$(LINK) && pwd && $(MAKE) -s installcheck \
	&& echo "[Ok][${TIMEPOINT}] make installcheck" | tee -a ${LOG}

.PHONY: repo clone log tag branch grep custom init start stop socket

# Env.
# -----------------------------------------------------------------------------
prefix:
	echo "[Info] --prefix=${prefix}"

# Cluster
# -----------------------------------------------------------------------------
init:
	mkdir -p ${prefix}/../Data \
	&& cd ${prefix}/bin \
	&& echo "123456" > .init_pass \
	&& ./initdb -D "${prefix}/../Data" --username='test' --pwfile=".init_pass" $(INITDB_PARAMS) \
	&& rm -f .init_pass \
	&& echo "[Ok][${TIMEPOINT}] make init" | tee -a ${LOG}

start:
	cd ${prefix}/bin \
	&& ./pg_ctl start -D "${prefix}/../Data" -l "${prefix}/bin/postgres.log" -t 120 \
	&& echo "[Ok][${TIMEPOINT}] make start" | tee -a ${LOG}

restart:
	cd ${prefix}/bin \
	&& ./pg_ctl restart -D "${prefix}/../Data" -l "${prefix}/bin/postgres.log" -t 120 \
	&& echo "[Ok][${TIMEPOINT}] make restart" | tee -a ${LOG}

stop:
	cd ${prefix}/bin \
	&& ./pg_ctl stop -D "${prefix}/../Data" \
	&& (echo "[Ok][${TIMEPOINT}] make stop" | tee -a ${LOG}) || (echo "[Skip][${TIMEPOINT}] make stop" | tee -a ${LOG})

status:
	cd ${prefix}/bin \
	&& ./pg_ctl status -D "${prefix}/../Data"

socket:
	echo $$(ss -xlp | grep '.s.PGSQL.')

open:
	 $$(dolphin --new-window $(REPO)/$(LINK))&


## Усди хотим переносить в репозиторий, но это не так интересно, ведь этот маке управляет клонированием, т.е. репозитория еще нет
#custom:
#	cp -f $(lastword $(MAKEFILE_LIST)) $(REPO)/$(LINK)/src/Makefile.custom

psql:
	cd ${prefix}/bin \
	&& echo $$(pwd) \
	&& ./psql --pset=pager=off -U 'test' -d 'postgres' -c "$(COMMAND)" \
	&& (echo "[Ok][${TIMEPOINT}] make psql" | tee -a ${LOG}) || (echo "[Err][${TIMEPOINT}] make psql" | tee -a ${LOG})

psql-run:
	cd ${prefix}/bin \
	&& echo $$(pwd) \
	&& ./psql --pset=pager=off -U 'test' -d 'postgres' \
	&& echo "[Ok][${TIMEPOINT}] psql-run" | tee -a ${LOG}

psql-f:
	cd ${prefix}/bin \
	&& echo "[Info] psql: $$(pwd | sed 's|.*\(build/.*\)|\1|')" \
	&& ./psql --pset=pager=off -U 'test' -d 'postgres' -f $(FILENAME) \
	&& (echo "[Ok][${TIMEPOINT}] make psql" | tee -a ${LOG}) || (echo "[Err][${TIMEPOINT}] make psql" | tee -a ${LOG})

psql-x:
	cd ${prefix}/bin \
	&& echo "[Info] psql: $$(pwd | sed 's|.*\(build/.*\)|\1|')" \
	&& ./psql --pset=pager=off -U 'test' -d 'postgres' -x -c "$(COMMAND)" \
	&& (echo "[Ok][${TIMEPOINT}] make psql" | tee -a ${LOG}) || (echo "[Err][${TIMEPOINT}] make psql" | tee -a ${LOG})


git-reset: repo
	echo "LINK: $(LINK)"
	git -C $(REPO)/$(LINK) clean -dfxq && git -C $(REPO)/$(LINK) reset --hard && echo -e "\n\033[32m[Ok] log\033[0m" || echo -e "\n\033[31m[Err] log\033[0m"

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

# %ad - author date (дата создания), %cd - commit date (дата появления в ветке)
log: clone
	git -C $(REPO)/$(LINK) --no-pager log -n $(GITLOG_COUNT) \
	--pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso \
	&& echo -e "\n\033[32m[Ok] log\033[0m" || echo -e "\n\033[31m[Err] log\033[0m"

clone: repo
	echo "LINK: $(LINK)"
	test -d $(REPO)/$(LINK) \
	&& (git -C $(REPO)/$(LINK) remote -v | grep "git@$(HUB):$(PROJECT).git" && echo -e "\033[35m[Skip] clone\033[0m" || exit 1) \
	|| (git clone git@$(HUB):$(PROJECT).git $(REPO)/$(LINK) && echo -e "\033[32m[Ok] clone\033[0m" || echo -e "\033[31m[Err] clone\033[0m")

# На такой цели ошибка выведет строку где произошла ошибка make: *** [Makefile:106: repo] Error 1
repo:
	echo "REPO: $(REPO)"
	test -d $(REPO)
# Так при ошибке будет сообщение [Err] clone
#repo:
#	echo "REPO: $(REPO)"
#	test -d $(REPO) && echo -e "\033[32m[Ok] clone\033[0m" || echo -e "\033[31m[Err] clone\033[0m"

checkout-%: grep-branch-%
	echo "$(lastword $(MAKEFILE_LIST))"
	echo grep-branch-'$*'
	cat .branches
	wc -l < .branches
	for version in '1' '2' '3'; do echo $(version) done;
#	    echo ${versoin} \
#	    branch=$$(sed -n ${version}p  .branches)     \
#	    echo -e "Create: version - ${version}; branch - \033[35m${branch}\033[0m" \
#	    git -C $(REPO)/$(HUB)/$(PRO ${branch} \JECT) --no-pager checkout
	#done;
#	git -C $(REPO)/$(LINK) --no-pager checkout $$(@$(MAKE) -f $(lastword $(MAKEFILE_LIST)) -s grep-branch-'$*')

#
## Выполнится перед любой целью
#$(VERBOSE).SILENT:
#
#%::
#	@echo "hello 123"
#	@$(MAKE) $@
#
#


# Автоматическое определение текущего Makefile
# THIS_MAKEFILE := $(lastword $(MAKEFILE_LIST))
# MAKEFILE_DIR := $(dir $(abspath $(THIS_MAKEFILE)))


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
