

REPO=~/Development/Repo
HUB=github.com
PROJECT=postgres/postgres

# Автоматическое определение текущего Makefile
# THIS_MAKEFILE := $(lastword $(MAKEFILE_LIST))
# MAKEFILE_DIR := $(dir $(abspath $(THIS_MAKEFILE)))

.PHONY: repo clone tag grep

checkout-%: grep-branch-%
	echo "$(lastword $(MAKEFILE_LIST))"
	echo grep-branch-'$*'
	cat .branches
	wc -l < .branches
	for version in '1' '2' '3'; do echo ${version} done;
#	    echo ${versoin} \
#	    branch=$$(sed -n ${version}p  .branches)     \
#	    echo -e "Create: version - ${version}; branch - \033[35m${branch}\033[0m" \
#	    git -C $(REPO)/$(HUB)/$(PRO ${branch} \JECT) --no-pager checkout
	#done;
#	git -C $(REPO)/$(HUB)/$(PROJECT) --no-pager checkout $$(@$(MAKE) -f $(lastword $(MAKEFILE_LIST)) -s grep-branch-'$*')

# источник множественности
grep-branch-%: clone
	echo "$(lastword $(MAKEFILE_LIST))"
	git -C $(REPO)/$(HUB)/$(PROJECT) --no-pager branch -a | grep '$*' | sed 's/^[[:space:]]*//; s/[[:space:]]*$$//' | tee .branches

grep-%:
	echo "$(lastword $(MAKEFILE_LIST))"
	@$(MAKE) -f $(lastword $(MAKEFILE_LIST)) -s tag | grep '$*'

branch: clone
	git -C $(REPO)/$(HUB)/$(PROJECT) --no-pager branch -a

tag: clone
	git -C $(REPO)/$(HUB)/$(PROJECT) --no-pager tag -n

log: clone
	git -C $(REPO)/$(HUB)/$(PROJECT) --no-pager log -n 20 --pretty=format:"%H %ad %an: %s" --date=iso && echo -e "\n\033[32m[Ok] log\033[0m" || echo -e "\n\033[31m[Err] log\033[0m"

clone: repo
	test -d $(REPO)/$(HUB)/$(PROJECT) \
	&& (git -C $(REPO)/$(HUB)/$(PROJECT) remote -v | grep "git@$(HUB):$(PROJECT).git" && echo -e "\033[35m[Skip] clone\033[0m" || exit 1) \
	|| (git clone git@$(HUB):$(PROJECT).git $(REPO)/$(HUB)/$(PROJECT) && echo -e "\033[32m[Ok] clone\033[0m" || echo -e "\033[31m[Err] clone\033[0m")

repo:
	echo "REPO: $(REPO)"
	test -d $(REPO)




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
