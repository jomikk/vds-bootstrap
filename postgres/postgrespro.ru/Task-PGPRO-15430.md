
```bash
ss -xlp | grep .s.PGSQL.
```

```bash
cat /proc/sys/kernel/random/uuid
```

```bash
# Vanilla branches on pgpro 
pgpro-git; go-git; 
git --no-pager branch -r | grep origin/REL_[0-9][0-9]_STABLE$ > ~/.branch
git --no-pager branch -r | grep origin/ent-1[0-9]$ >> ~/.branch
git --no-pager branch -r | grep origin/std-1[0-9]$ >> ~/.branch
cat ~/.branch

# git --no-pager tag -n | grep \\[REL\\]
```

```bash
pgpro-git; go-git;

for branch in $(cat ~/.branch); do
  echo; echo "branch: ${branch}"
  
  git clean -dfxq
  git reset --hard
  git checkout -f -B build ${branch}

  echo "commit $(git rev-parse HEAD)"
  
  cd contrib && rm -rf rum
  git clone git@github.com:postgrespro/rum.git rum && cd rum && git checkout upd_pg18 && cd ../..
  
  make -s -i distclean
  
  CC='/usr/bin/gcc' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
  --enable-debug \
  --enable-tap-tests \
  --enable-cassert \
  --with-perl \
  --with-python \
  --with-libxml \
  --with-libxslt \
  --with-ldap \
  --with-zstd \
  --with-lz4 \
  --enable-tap-tests \
  --with-ssl=openssl \
  --with-libxml \
  --quiet \
  --prefix=$(pwd)/build
  
  make -sj$(nproc) install
  make -sj$(nproc) -C contrib/rum install

  make -s -C contrib/rum check 
  
done
```



### Base test.

```bash
pgpro-git; go-git; 

git clean -dfxq
git reset --hard
git checkout -f -B build std-17.6.1-release

test -d build && rm -rf build

cd contrib && rm -rf rum

git clone git@github.com:postgrespro/rum.git rum && cd rum && git checkout upd_pg18 && cd ../..

CC='/usr/bin/gcc' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
  --enable-debug \
  --enable-tap-tests \
  --quiet \
  --prefix=$(pwd)/build
  
make -sj$(nproc) install
make -sj$(nproc) -C contrib/rum install

./build/bin/initdb -D ./build/data -k --no-locale

./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile

make -s -C contrib/rum check installcheck

./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile

```

### 2. Запуск под Valgrind (только стандартные regress тесты)


```bash
pgpro-git; go-git; 

git clean -dfxq
git reset --hard
git checkout -f -B build std-17.6.1-release

test -d build && rm -rf build

cd contrib && rm -rf rum

git clone git@github.com:postgrespro/rum.git rum && cd rum && git checkout upd_pg18 && cd ../..

# !!! error: corrupt patch at line 36
git --no-pager apply ${PPG_NOTES}/patches/valgrind/valgrind-by-test-regress.patch

CC='/usr/bin/gcc' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og"  ./configure \
  --enable-debug \
  --enable-tap-tests \
  --quiet \
  --prefix=$(pwd)/build
  
make -sj$(nproc)
make -sj$(nproc) -C contrib/rum 

make -s check USE_VALGRIND=1
make -s -C contrib/rum check USE_VALGRIND=1

grep VALGRINDERROR ci_base/postmaster.log
```


### 2.1 Запуск Valgrind используя CI скрипты

Не делаем make install прежде тестов CI с Valgrind, в случае, когда необходимо прлучить артефакты 
от запущенного кластера ПГ, необходимо после их получения, перед началом тестов CI - удалить установленный ПГ.

```bash
pgpro-git; go-git; 

git clean -dfxq
git reset --hard
git checkout -f -B build std-17.6.1-release

test -d build && rm -rf build

cd contrib && rm -rf rum

git clone git@github.com:postgrespro/rum.git rum && cd rum && git checkout upd_pg18 && cd ../..

CC='/usr/bin/gcc' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og"  ./configure \
  --enable-debug \
  --enable-tap-tests \
  --quiet \
  --prefix=$(pwd)/build
  
make -sj$(nproc)
make -sj$(nproc) -C contrib/rum 

PYTHONMALLOC=malloc .ci/run_install_check --valgrind contrib/rum

grep VALGRINDERROR ci_base/postmaster.log
```

```bash
pgpro-git; go-git; 
grep VALGRINDERROR ci_base/postmaster.log
```


### 3. Запуск с санитайзерами (gcc12)


```bash
pgpro-git; go-git; 

git clean -dfxq
git reset --hard
git checkout -f -B build std-17.6.1-release

test -d build && rm -rf build

cd contrib && rm -rf rum

git clone git@github.com:postgrespro/rum.git rum && cd rum && git checkout upd_pg18 && cd ../..

CC='/usr/bin/gcc' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-Og \
-fsanitize=address \
-fsanitize=undefined \
-fno-sanitize-recover=all \
-fno-sanitize=nonnull-attribute \
-fstack-protector" \
LDFLAGS="-fsanitize=address -fsanitize=undefined -static-libasan"  \
./configure \
  --enable-debug \
  --enable-tap-tests --enable-cassert \
  --quiet \
  --prefix=$(pwd)/build
  
make -sj$(nproc)
make -sj$(nproc) -C contrib/rum 


ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0 \
make -s -k -C contrib/rum  check;

```


```text
# not ok 293   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
# parallel group (2 tests):  oidjoins event_trigger

sudo coredumpctl list | grep 2025-10-10

coredumpctl gdb 42641
bt

Enable debuginfod for this session? (y or [n]) y
Debuginfod has been enabled.
To make this setting permanent, add 'set debuginfod enabled on' to .gdbinit.
[Thread debugging using libthread_db enabled]
Using host libthread_db library "/lib64/libthread_db.so.1".
Core was generated by `/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/42a18590e80c411c6698c7ef8dee53953786008e/ref-sched-last/Code/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/42a18590e80c411c6698c7ef8dee53953786008e/ref-sched-last/Code/../Server/bin/postgres '' '' '' '' '' '' '''.
Program terminated with signal SIGSEGV, Segmentation fault.
#0  0x0000000000c23bf4 in WriteCrashQueries (fd=86) at crash_queries.c:265
265             crash_write1(queryDesc->sourceText);
(gdb) bt
#0  0x0000000000c23bf4 in WriteCrashQueries (fd=86) at crash_queries.c:265
#1  0x0000000000c21580 in onCrash (fd=86) at crash_info.c:154
#2  0x0000000000c2086e in CrashInfoSignalHandler (sig_num=11, info=0x2bd5a170, ptr=0x2bd5a040) at crash_handler.c:575

```







make -s distclean
--enable-cassert \
#  --with-perl \
#  --with-python \
#  --with-libxml \
#  --with-libxslt \
#  --with-ldap \
#  --with-zstd \
#  --with-lz4 \
#  --enable-tap-tests \
#  --with-ssl=openssl \
#  --with-libxml \


```bash
vanilla-git; go-git; 

git --no-pager tag -n | grep _STABLE
```









## Env

### .bashrc

```bash
cp -f ${PPG_NOTES}/bash/.bashrc_postgres ~/.bashrc_postgres 
grep -qxF "source .bashrc_postgres" ~/.bashrc || echo "source .bashrc_postgres" >> ~/.bashrc
source ~/.bashrc
```

## Git

```bash
cd && cd Development/Repo/github.com/postgrespro/rum

# git clone git@github.com:postgrespro/rum.git ./postgrespro/rum

# git --no-pager log -n 10

git --no-pager log origin/upd_pg18 -n 10 \
    --pretty=format:"%H %ad %n   --> %an: %s%n   --> ${base_url}%H%n" \
    --date=iso           
```


```bash
# cd && cd Development/Repo/github.com/postgrespro/rum
# git --no-pager log origin/upd_pg18 -n 10 \
#    --pretty=format:"%H %ad %n   --> %an: %s%n   --> ${base_url}%H%n" \
#    --date=iso
#
# 10dd35368c662c8097ff272df3d05e038e60af47 2025-10-09 15:57:49 +0300 
#   --> Ekaterina Sokolova: Update RUM to PostgreSQL 18
#   --> 10dd35368c662c8097ff272df3d05e038e60af47
# Then -> 

pgpro-git; go-git; copy-mk;

do-git fetch;

# Основной способ - поиск по всем веткам
git --no-pager branch -a --contains 10dd35368c662c8097ff272df3d05e038e60af47
```


```bash
pgpro-git; go-git; copy-mk;

do-git fetch;
# git --no-pager branch -r --contains "$(git rev-parse HEAD)" 
# git --no-pager branch -r --contains 71863c536cde5bfd9c3932e86ea9e4528e927d95

count=5

base_url=$(do-git base-url);

echo; echo "$(date +%s).$(date +%9N)"; do-git base-url-show\
&&  for branch in '15430-master' 'ent-master' 'ent-17' ; 
    do
        echo;
        echo '--------------------------------------------------------------------------------'; 
        echo "Branch: ${branch}" 
        echo '>'
        git --no-pager log origin/${branch} -n ${count} \
            --pretty=format:"%H %ad %n   --> %an: %s%n   --> ${base_url}%H%n" \
            --date=iso 
    done \
&&  echo; echo "$(date +%s).$(date +%9N)"; date; echo "> $(id -un)"; echo;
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
pgpro-git; c
go-git; 

make -s clean distclean;

git clean -dfxq;
git reset --hard;

cat > .commits << EOF
ent-18:https://git.postgrespro.ru/pgpro-dev/postgrespro/-/commit/0329af002d2248ed053f2c510e368aade7c568da

rum-task:https://git.postgrespro.ru/pgpro-dev/postgrespro/commit/c2d42cf5d78ddb9eb9a0c1d15752909af6d66c69

15430-master:https://git.postgrespro.ru/pgpro-dev/postgrespro/-/commit/a6e72955ec619d646c16cf0a316ffdeef8db8b99

18-mst:https://git.postgrespro.ru/pgpro-dev/postgrespro/-/commit/0329af002d2248ed053f2c510e368aade7c568da
rum2:https://git.postgrespro.ru/pgpro-dev/postgrespro/-/commit/43e00f7f3f391f75ee710c9246d29a07630d5652
EOF

cat > .patches << EOF
prep:/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/vanilla/0001-Improve-prep_buildtree.patch
EOF

copy-mk;

do-git up COMMIT='ent-18' NODE=ent-18 \
          PORT=15430 \
          PATCH='prep' \
          CC='/usr/bin/gcc' \
          CFLAGS='-std=gnu17' \
          CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'

# Base server 
do-node stop delete all prefix check install

### Extensions of server
#do-make -C contrib all check install
#
### Launch
#do-node init start status installcheck PGUSER=test


echo; echo "> $(id -un)"; echo;
```





```bash
pgpro-git; go-git; copy-mk

go-node COMMIT='ent-18' NODE=ent-18
do-node stop delete all prefix

cd contrib && rm -rf rum

git clone git@github.com:postgrespro/rum.git rum

cd rum

git checkout upd_pg18

cd ../..

make -j10 -C contrib/rum -s



#make PG_CONFIG=../Server/bin/pg_config  -s -C contrib/rum check
#
##do-node add-conf ITEM="log_min_messages = DEBUG5 "
#
## do-node prefix restart 
#
#do-node stop start psql-x COMMAND="select version(); \
#                                   select * from pg_extension; \
#                                   create extension rum; \
#                                   select * from pg_extension; \
#                                   ;"
```


make -s -C contrib/rum check






--enable-crash-info --with-libunwind

```text
  origin/15570-std-master-2
configure : -std=gnu17
43e00f7f3f391f75ee710c9246d29a07630d5652
   --> 2025-10-21 11:06:12 +0300
   --> Svetlana Derevyanko:
      --> [PGPRO-15570] Since _mdfd_segpath now returns path by value, do not free it[Ok][1761047437.313653601] commit: 43e00f7f3f391f75ee710c9246d29a07630d5652
# Base server 
make -k all check install
usr/bin/ld: access/hash/hashsort.o: in function `_h_indexbuild':
/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/backend/access/hash/hashsort.c:152:(.text+0x146): undefined reference to `limit_process_priority'
/usr/bin/ld: access/transam/xlogfuncs.o: in function `pg_promote':
/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/backend/access/transam/xlogfuncs.c:726:(.text+0x10c8): undefined reference to `limit_process_priority'
/usr/bin/ld: backup/basebackup_throttle.o: in function `throttle':
/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/backend/backup/basebackup_throttle.c:181:(.text+0x52): undefined reference to `limit_process_priority'
/usr/bin/ld: /home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/backend/backup/basebackup_throttle.c:169:(.text+0x86): undefined reference to `limit_process_priority'
/usr/bin/ld: bootstrap/bootparse.o: in function `do_end':
/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/backend/bootstrap/bootparse.y:67:(.text+0x91): undefined reference to `limit_process_priority'
/usr/bin/ld: executor/execSRF.o:/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/backend/executor/execSRF.c:218: more undefined references to `limit_process_priority' follow
/usr/bin/ld: storage/ipc/pmsignal.o: in function `PostmasterDeathSignalInit':
/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/backend/storage/ipc/pmsignal.c:413:(.text+0x4b8): undefined reference to `pqsignal'
/usr/bin/ld: storage/ipc/shm_mq.o: in function `shm_mq_receive_bytes':
...
make[3]: *** [Makefile:82: postgres] Error 1
make[2]: *** [Makefile:42: all-backend-recurse] Error 2
make[1]: *** [GNUmakefile:11: all-src-recurse] Error 2
make: *** [node.mk:17: all] Error 2

$ make -C contrib all check install
postprocessing.c: In function ‘aqo_postprocessing_init’:
postprocessing.c:1237:41: error: assignment to ‘ExecutorStart_hook_type’ {aka ‘_Bool (*)(QueryDesc *, int)’} from incompatible pointer type ‘void (*)(QueryDesc *, int)’ [-Wincompatible-pointer-types]
 1237 |         ExecutorStart_hook              = aqo_ExecutorStart;
      |                                         ^
make[1]: *** [<builtin>: postprocessing.o] Error 1
make: *** [Makefile:125: all-aqo-recurse] Error 2

```