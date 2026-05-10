

# Makefile for manager postgres

HUB=github.com
PROJECT=postgres/postgres

REPO:=~/Development/Repo
LINK:=$(HUB)/$(PROJECT)

CC='/usr/bin/gcc-15'

subdir = $(realpath --relative-to=$(REPO)/$(LINK) $(pwd))
top_builddir = $(realpath --relative-to=$(pwd) $(REPO)/$(LINK))
-include $(REPO)/$(LINK)/src/Makefile.global

psql:
	cd ${prefix}/bin \
	&& echo $$(pwd) \
	&& ./psql --pset=pager=off -U 'test' -d 'postgres' -c "$(COMMAND)" \
	&& (echo "[Ok] make psql" }) || (echo "[Err] make psql" })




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
	&& ./pg_ctl status -D "${prefix}/data"

# Build
# example: make -sf mpg.mk inst REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
#          mpg.mk -> Makefile
#          make -s inst REPO=~ CONFIGURE_PARAMS='--prefix=/home/jomikk/pg_install'
# -----------------------------------------------------------------------------
inst:
	cd $(REPO)/$(LINK) && pwd \
	&& $(MAKE) -s install \
	&& echo "[Ok] make install"

conf: log
	cd $(REPO)/$(LINK) && pwd \
	&& CC=$(CC) CPPFLAGS="$(CPPFLAGS)" CFLAGS="$(CFLAGS)" LDFLAGS="$(LDFLAGS)" ./configure $(CONFIGURE_PARAMS) --quiet \
	&& echo -e "\n\033[32m[Ok] configure\033[0m" || echo -e "\n\033[31m[Err] configure\033[0m"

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
