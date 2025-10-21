


## Env

### .bashrc

```bash
cp -f ${PPG_NOTES}/bash/.bashrc_postgres ~/.bashrc_postgres 
grep -qxF "source .bashrc_postgres" ~/.bashrc || echo "source .bashrc_postgres" >> ~/.bashrc
source ~/.bashrc
```

## Git

```bash
pgpro-git; go-git; copy-mk;

do-git fetch;

# Основной способ - поиск по всем веткам
git --no-pager branch -a --contains 9fd651149f439a1a9297d7e25848e339a649079b | grep 11599
```

## Build

### Commits

```bash
pgpro-git
  go-git
    cat > .commits << EOF
    
rum:https://github.com/postgrespro/rum/commit/9fd651149f439a1a9297d7e25848e339a649079b

EOF
```

### Patches

```bash
pgpro-git
  go-git
    cat > .patches << EOF
prep:/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/vanilla/0001-Improve-prep_buildtree.patch

tab-upg:/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/tasks/pgpro-13400/t_002_pg_upgrade.patch

vlg:/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/valgrind/valgrind_ent-17.patch
vlg-ent:/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/valgrind/valgrind-ent-17-corrected.patch
vlg-reg:/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/valgrind/valgrind-by-test-regress.patch

EOF
```


### Sockets

```bash
ss -xlp | grep .s.PGSQL.
```

```bash
ss -tulpn | grep :14886
```

### Guid

```bash
cat /proc/sys/kernel/random/uuid
```

### Postgres


```bash
# Link f68f9152-47a3-4b83-9e60-582c950edb6c

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git up COMMIT='ref-last' NODE=ref-sched-last \
          PORT=11599 \
          PATCH='prep' \
          CC='/usr/bin/gcc' \
          CFLAGS='-std=gnu17' \
          CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-cassert --with-icu --enable-crash-info --with-libunwind'

do-node prefix stop delete all check

make -s -k check

# Base server 
do-node prefix stop delete all check install

# Extensions of server
do-make -C contrib all check install

# Launch
do-node init start status installcheck PGUSER=test


echo; echo "> $(id -un)"; echo;
```


### 0. Base

```bash
# Link 

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git up COMMIT='ref' NODE=13785-ent-master \
          PORT=13785 \
          PATCH='prep' \
          PATCH2='vlg-ent' \
          CC='/usr/bin/gcc' \
          CFLAGS='-std=gnu17' \
          CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-cassert --with-icu --enable-crash-info --with-libunwind'

do-node prefix stop delete all contrib-all

BEGIN="$(date +%s).$(date +%9N)"

do-make check-world

END="$(date +%s).$(date +%9N)"

echo; echo "> $(id -un); ${BEGIN}; ${END}"; echo ;
# > jomikk; 1759396380.081618420; 1759397224.126166792

```


### 1. Запуск под Valgrind (все тесты)

```bash
# Link b1bb1c0b-142f-45b0-aafe-554f78046cfa

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git up COMMIT='ref' NODE=13785-ent-master \
          PORT=13785 \
          PATCH='prep' \
          PATCH_NODE='vlg-ent' \
          CC='/usr/bin/gcc' \
          CFLAGS='-std=gnu17' \
          CPPFLAGS="-DUSE_VALGRIND -Og" \
          CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-cassert --with-icu --enable-crash-info --with-libunwind'

do-node prefix stop delete all contrib-all

BEGIN="$(date +%s).$(date +%9N)"

do-make check-world

END="$(date +%s).$(date +%9N)"

echo; echo "> $(id -un); ${BEGIN}; ${END}"; echo ;
```


```bash
pgpro-git; go-git; copy-mk; 

# go-node COMMIT='ref' NODE=13785-ent-master
do-node prefix install contrib-install \
        init start status psql stop delete \
                          COMMAND="select version(); select * from pg_config;"
```


### 2. Запуск под Valgrind (только стандартные regress тесты)

```bash
# Link 45c693fc-158e-4f7c-a3b5-44e5344cc643

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git up COMMIT='ref' NODE=vlg-reg \
          PORT=13785 \
          PATCH='prep' \
          PATCH_NODE='vlg-reg' \
          CC='/usr/bin/gcc' \
          CFLAGS='-std=gnu17' \
          CPPFLAGS="-DUSE_VALGRIND -Og" \
          CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-cassert --with-icu --enable-crash-info --with-libunwind'

do-node prefix stop delete all contrib-all

BEGIN="$(date +%s).$(date +%9N)"

do-make check USE_VALGRIND=1

END="$(date +%s).$(date +%9N)"

echo; echo "> $(id -un); ${BEGIN}; ${END}"; echo ;
```


```bash
pgpro-git; go-git; copy-mk; 

# go-node COMMIT='ref' NODE=13785-ent-master
do-node prefix install contrib-install \
        init start status psql stop delete \
                          COMMAND="select version(); select * from pg_config;"
```



