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

GITLOG_COUNT?=5

.PHONY: repo clone log tag branch grep

git-reset:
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

repo:
	echo "REPO: $(REPO)"
	test -d $(REPO)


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
