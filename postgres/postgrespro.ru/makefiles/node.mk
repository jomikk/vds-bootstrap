
TIMEPOINT="$$(date +%s).$$(date +%9N)"
LOG=~/pg-test.log

# GNUmakefile
# -----------------------------------------------------------------------------
top_builddir = .
include $(wildcard $(top_builddir)/src/Makefile.global)

rm:
	rm -rf .jomikk && (echo "[Ok][${TIMEPOINT}] remote .jomikk" | tee -a ${LOG}) || (echo "[Skip][${TIMEPOINT}] remote .jomikk")

clean:
	make -i -s clean && (echo "[Ok][${TIMEPOINT}] make clean" | tee -a ${LOG} )|| (echo "[Skip][${TIMEPOINT}] make clean" | tee -a ${LOG})

all:
	make -s all \
	&& echo "[Ok][${TIMEPOINT}] make all" | tee -a ${LOG}

# .PHONY — это специальная цель в Makefile, которая указывает, что определённые имена целей не являются файлами, а являются псевдоцелями (phony targets).
.PHONY: check check-tests installcheck installcheck-parallel installcheck-tests

# Наследуем зависимости из GNUmakefile
check check-tests installcheck installcheck-parallel installcheck-tests: temp-install submake-generated-headers
# Передаем переменные
check check-tests installcheck installcheck-parallel installcheck-tests: CHECKPREP_TOP=src/test/regress

check:
	make -s check \
	&& echo "[Ok][${TIMEPOINT}] make check" | tee -a ${LOG}
#	$(MAKE) -C . $@

check-world:
	make -s check-world \
	&& echo "[Ok][${TIMEPOINT}] make check-world" | tee -a ${LOG}

.PHONY: contrib

contrib:
	make -s -C contrib \
	&& echo "[Ok][${TIMEPOINT}] make -C contrib" | tee -a ${LOG}

contrib-all:
	make -s -C contrib all \
	&& echo "[Ok][${TIMEPOINT}] make -C contrib all" | tee -a ${LOG}

contrib-check:
	make -s -C contrib check \
	&& echo "[Ok][${TIMEPOINT}] make -C contrib check" | tee -a ${LOG}

contrib-install:
	make -s -C contrib install \
	&& echo "[Ok][${TIMEPOINT}] make -C contrib install" | tee -a ${LOG}

.PHONY: install

install:
	make -s install \
	&& echo "[Ok][${TIMEPOINT}] make install" | tee -a ${LOG}

.PHONY: installcheck

installcheck:
	make -s installcheck \
	&& echo "[Ok][${TIMEPOINT}] make installcheck" | tee -a ${LOG}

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

delete:
	cd ${prefix}/.. \
	&& ls -la \
	&& test ! -f "${prefix}/../Data/postmaster.pid" \
	&& rm -rf ${prefix}/../Data ${prefix} \
	&& ls -la \
	&& (echo "[Ok][${TIMEPOINT}] make delete" | tee -a ${LOG}) || (echo "[Skip][${TIMEPOINT}] make delete" | tee -a ${LOG})

delete-data:
	cd ${prefix}/.. \
	&& test ! -f "${prefix}/bin/postmaster.pid" \
	&& rm -rf ${prefix}/../Data/* \
	&& (echo "[Ok][${TIMEPOINT}] make delete Data" | tee -a ${LOG}) || (echo "[Skip][${TIMEPOINT}] make delete Data" | tee -a ${LOG})

get-conf:
	cd ${prefix}/../Data \
	&& sed -n -E "/^[#[:space:]]*$(PARAM)[[:space:]]*=[[:space:]]*([^[:space:]#]+|'[^']*'|\"[^\"]*\")/p" postgresql.conf \
	&& echo "[Ok][${TIMEPOINT}] make get-conf" | tee -a ${LOG}

check-conf:
	cd ${prefix}/../Data \
	&& sed -n -E "/^[#[:space:]]*$(PARAM)[[:space:]]*=[[:space:]]*([^[:space:]#]+|'[^']*'|\"[^\"]*\")/p" postgresql.conf \
	&& echo "[Ok][${TIMEPOINT}] make check-conf" | tee -a ${LOG}

set-conf: check-conf
	cd ${prefix}/../Data \
	&& sed -i -E "s/^[#[:space:]]*$(PARAM)[[:space:]]*=[[:space:]]*([^[:space:]#]+|'[^']*'|\"[^\"]*\")/$(PARAM) = $(VALUE)/" postgresql.conf \
	&& echo "[Ok][${TIMEPOINT}] make set-conf" | tee -a ${LOG}

conf: set-conf get-conf

item-conf:
	clean_line=$$(echo "$(ITEM)" | sed 's/#.*$$//' | xargs) \
	&& echo "[Item] -> $$clean_line" \
	&& param=$$(echo "$$clean_line" | cut -d'=' -f1 | xargs) \
	&& value=$$(echo "$$clean_line" | sed 's/^[^=]*=//' | sed 's/^[[:space:]]*//' ) \
	&& PARAM="$$param" VALUE="$$value" $(MAKE) -f node.mk -s conf \
	&& (echo "[Ok][${TIMEPOINT}] make item-conf" | tee -a ${LOG}) || (echo "[Err][${TIMEPOINT}] make item-conf" | tee -a ${LOG})

add-conf:
	cd ${prefix}/../Data \
	&& echo "$(ITEM)" >> postgresql.conf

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

replica:
	cd ${prefix}/bin \
	&& ./pg_basebackup -h 'localhost' -p $(MASTER_PORT) -D "${prefix}/../Data" -U 'replicator' -R -P -v -X stream \
	&& echo "[Ok][${TIMEPOINT}] make replica" | tee -a ${LOG}

# Env.
# -----------------------------------------------------------------------------
prefix:
	echo "[Info] --prefix=${prefix}"

# Params..
# -----------------------------------------------------------------------------
version:
	PG_CONFIG_H="src/include/pg_config.h" \
	&& test -f "$${PG_CONFIG_H}" \
	&& echo $$(sed -n -e 's/#define\s\+PG_VERSION\s\+\"//; t changed; b; :changed; ;s/\"//; p' "$$PG_CONFIG_H")  > .pg_version\
	&& echo $$(cat .pg_version)

version2:
	test -f configure \
	&& echo $$(sed -n -e "s/^PACKAGE_VERSION='\(.*\)'$$/\1-build/p" configure) > .pg_version \
	&& echo "[Ok][${TIMEPOINT}] version2 by configure : $$(cat .pg_version)" | tee -a ${LOG}

# Patch
# -----------------------------------------------------------------------------
# 1
patch:
	PATCH_DIR=$$(sed -n "s/^$(PATCH)://p" .patches) \
	&& PATCH_NAME=$$(basename $${PATCH_DIR}) \
	&& git --no-pager apply --check $${PATCH_DIR} \
	&& (git --no-pager apply $${PATCH_DIR} && echo "[Ok][${TIMEPOINT}] git apply patch: $${PATCH_NAME}" | tee -a ${LOG}) || (echo "[No][${TIMEPOINT}] git apply patch: $${PATCH_NAME}" | tee -a ${LOG})

unpatch:
	PATCH_DIR=$$(sed -n "s/^$(PATCH)://p" .patches) \
	&& PATCH_NAME=$$(basename $${PATCH_DIR}) \
	&& git --no-pager apply -R --check $${PATCH_DIR} \
	&& (git --no-pager apply -R $${PATCH_DIR} && echo "[Ok][${TIMEPOINT}] git apply reverse patch: $${PATCH_NAME}" | tee -a ${LOG}) || (echo "[No][${TIMEPOINT}] git apply reverse patch: $${PATCH_NAME}" | tee -a ${LOG})

