
# Apply from repository root

# на что чекаут сделан, тем и управляем
# у такой концепции есть ограничение, так как в каждый момент времени можно сделать только одн чекаут

NODE_BUILD="build/$$(git rev-parse HEAD)/$$(cat .node)"
TIMEPOINT="$$(date +%s).$$(date +%9N)"
LOG=~/pg-test.log

null:
	echo "" > /dev/null

#
# -----------------------------------------------------------------------------
go-node: checkout checkout-node

up-node: fetch checkout gitignore gitstatus branch patch patch2 add-node configure-node commit

up: fetch checkout gitignore gitstatus branch patch add-node patch-node configure-node commit

# Git.
# -----------------------------------------------------------------------------
fetch:
	git fetch origin \
	&& echo "[Ok][${TIMEPOINT}] git fetch" | tee -a ${LOG}

checkout:
	COMMIT_HASH=$$(basename $$(sed -n "/^$(COMMIT):/p" .commits)) \
	&& git checkout -f -B build $${COMMIT_HASH} \
	&& echo "[Ok][${TIMEPOINT}] git checkout" | tee -a ${LOG}

mkdir-node:
	echo $(NODE) > .node \
	&& mkdir -p "${NODE_BUILD}/Code" \
	&& echo "[Ok][${TIMEPOINT}] mkdir-node" | tee -a ${LOG}

checkout-node:
	echo $(NODE) > .node \
	&& test -d "$$(pwd)/${NODE_BUILD}/Code" \
	&& rsync -a --delete ./node.mk  ${NODE_BUILD}/Code \
	&& rsync -a --delete ./.patches  ${NODE_BUILD}/Code \
	&& rsync -a --delete ./.ci  ${NODE_BUILD}/Code \
	&& echo "[Ok][${TIMEPOINT}] checkout-node" | tee -a ${LOG}

gitignore:
	echo "build/" >> .gitignore \
	&& echo "git.mk" >> .gitignore \
	&& echo "node.mk" >> .gitignore \
	&& echo ".commits" >> .gitignore \
	&& echo ".patches" >> .gitignore \
	&& echo ".node" >> .gitignore \
	&& echo ".pg_version" >> .gitignore \
	&& echo "[Ok][${TIMEPOINT}] gitignore" | tee -a ${LOG}

gitstatus:
	git --no-pager status \
	&& echo "[Ok][${TIMEPOINT}] gitstatus" | tee -a ${LOG}

base-url:
	echo $$(git --no-pager remote get-url origin | sed 's/:/\//' | sed 's/https\/\/\//https:\/\//' | sed 's/git@/https:\/\//' | sed 's/postgrespro.git/postgrespro/')'/-/commit/'

base-url-show: base-url
	echo "[Ok][${TIMEPOINT}] base-url" | tee -a ${LOG}

branch:
	git --no-pager branch -r --contains "$$(git rev-parse HEAD)" \
	&& echo "[Ok][${TIMEPOINT}] branch" | tee -a ${LOG}

commit:
	git --no-pager log "$$(git rev-parse HEAD)" -n 1 --pretty=format:"%H%n   --> %ad%n   --> %an:%n      --> %s" --date=iso \
	&& echo "[Ok][${TIMEPOINT}] commit: $$(git rev-parse HEAD)" | tee -a ${LOG}

add-node: mkdir-node
	rsync -a --delete --exclude='build/' ./*  ${NODE_BUILD}/Code \
	&& echo "[Ok][${TIMEPOINT}] add-node: ${NODE_BUILD}"

pwd-node:
	echo "NODE_BUILD: ${NODE_BUILD}" \
	&& echo "[Ok][${TIMEPOINT}] pwd-node" | tee -a ${LOG}

pwd-node2:
	echo "NODE_BUILD: ${NODE_BUILD}" \
	&& echo "[Ok][${TIMEPOINT}] pwd-node" | tee -a ${LOG}

# Configure
# -----------------------------------------------------------------------------
configure-node:
	GIT=$$(pwd) \
	&& cd "${NODE_BUILD}/Code" \
	&& CC=$(CC) CPPFLAGS="$(CPPFLAGS)" CFLAGS="$(CFLAGS)" LDFLAGS="$(LDFLAGS)" ./configure $(CONFIGURE_PARAMS) --prefix=$$(pwd)/../Server --with-pgport=$(PORT) --quiet \
	&& echo "[Ok][${TIMEPOINT}] configure : ${CFLAGS}" | tee -a ${LOG}

# Patch
# -----------------------------------------------------------------------------
# 1
patch:
	PATCH_DIR=$$(sed -n "s/^$(PATCH)://p" .patches) \
	&& PATCH_NAME=$$(basename $${PATCH_DIR}) \
	&& git apply --check $${PATCH_DIR} \
	&& (git apply $${PATCH_DIR} && echo "[Ok][${TIMEPOINT}] git apply patch: $${PATCH_NAME}" | tee -a ${LOG}) || (echo "[No] git apply patch: $${PATCH_NAME}" | tee -a ${LOG})

unpatch:
	PATCH_DIR=$$(sed -n "s/^$(PATCH)://p" .patches) \
	&& PATCH_NAME=$$(basename $${PATCH_DIR}) \
	&& git apply -R --check $${PATCH_DIR} \
	&& (git apply -R $${PATCH_DIR} && echo "[Ok][${TIMEPOINT}] git apply reverse patch: $${PATCH_NAME}" | tee -a ${LOG}) || (echo "[No] git apply reverse patch: $${PATCH_NAME}" | tee -a ${LOG})

# 2
patch2:
	PATCH_DIR=$$(sed -n "s/^$(PATCH2)://p" .patches) \
	&& PATCH_NAME=$$(basename $${PATCH_DIR}) \
	&& git apply --check $${PATCH_DIR} \
	&& (git apply $${PATCH_DIR} && echo "[Ok][${TIMEPOINT}] git apply patch2: $${PATCH_NAME}") || echo "[No] git apply patch2: $${PATCH_NAME}"

unpatch2:
	PATCH_DIR=$$(sed -n "s/^$(PATCH2)://p" .patches) \
	&& PATCH_NAME=$$(basename $${PATCH_DIR}) \
	&& git apply -R --check $${PATCH_DIR} \
	&& (git apply -R $${PATCH_DIR} && echo "[Ok][${TIMEPOINT}] git apply reverse patch2: $${PATCH_NAME}") || echo "[No] git apply reverse patch2: $${PATCH_NAME}"

# 3
patch3:
	PATCH_DIR=$$(sed -n "s/^$(PATCH3)://p" .patches) \
	&& PATCH_NAME=$$(basename $${PATCH_DIR}) \
	&& git apply --check $${PATCH_DIR} \
	&& (git apply $${PATCH_DIR} && echo "[Ok][${TIMEPOINT}] git apply patch3: $${PATCH_NAME}") || echo "[No] git apply patch3: $${PATCH_NAME}"

unpatch3:
	PATCH_DIR=$$(sed -n "s/^$(PATCH3)://p" .patches) \
	&& PATCH_NAME=$$(basename $${PATCH_DIR}) \
	&& git apply -R --check $${PATCH_DIR} \
	&& (git apply -R $${PATCH_DIR} && echo "[Ok][${TIMEPOINT}] git apply reverse patch3: $${PATCH_NAME}") || echo "[No] git apply reverse patch3: $${PATCH_NAME}"

# Since some patches are only applicable after configuration (for example Makefile)
patch-node:
	PATCH_DIR=$$(sed -n "s/^$(PATCH_NODE)://p" .patches) \
	&& PATCH_NAME=$$(basename $${PATCH_DIR}) \
	&& cd "${NODE_BUILD}/Code" \
	&& git --no-pager apply --check $${PATCH_DIR} \
	&& (git --no-pager apply $${PATCH_DIR} && echo "[Ok][${TIMEPOINT}] git apply patch: $${PATCH_NAME}" | tee -a ${LOG}) || (echo "[No][${TIMEPOINT}] git apply patch: $${PATCH_NAME}" | tee -a ${LOG})

unpatch-node:
	PATCH_DIR=$$(sed -n "s/^$(PATCH_NODE)://p" .patches) \
	&& PATCH_NAME=$$(basename $${PATCH_DIR}) \
	&& cd "${NODE_BUILD}/Code" \
	&& git --no-pager apply -R --check $${PATCH_DIR} \
	&& (git --no-pager apply -R $${PATCH_DIR} && echo "[Ok][${TIMEPOINT}] git apply reverse patch: $${PATCH_NAME}" | tee -a ${LOG}) || (echo "[No][${TIMEPOINT}] git apply reverse patch: $${PATCH_NAME}" | tee -a ${LOG})


# Other
# -----------------------------------------------------------------------------

os:
	echo "OS: $(OS)"

