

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

### Git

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

```bash
pgpro-git; go-git; 

BRANCHES=.br11599

{
git --no-pager branch -r | grep -E 'origin/REL9_6_STABLE$';
git --no-pager branch -r | grep -E 'origin/REL_[1-9]?[0-9]_STABLE$';
git --no-pager branch -r | grep -E 'origin/std-9.6$';
git --no-pager branch -r | grep -E 'origin/std-[1-9]?[0-9]$';
git --no-pager branch -r | grep -E 'origin/ent-9.6$';
git --no-pager branch -r | grep -E 'origin/ent-[1-9]?[0-9]$';
git --no-pager branch -r | grep -E 'origin/ent-master$';
} | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | tee ~/${BRANCHES}

```

```bash
pgpro-git; go-git; 

git clean -dfxq
git reset --hard
git checkout -f -B build std-17.6.1-release

echo "commit $(git rev-parse HEAD)"

test -d build && rm -rf build

cd contrib && rm -rf rum

git clone git@github.com:arseny114/rum.git rum  && cd rum && git checkout PGPRO-11599_bitmap

git log -n 20 --pretty=format:"%H %ad %an: %s" --date=iso
```

### Base test.

```bash
# Простая сборка, ПГ и расширения.
pgpro-git; go-git; 

git clean -dfxq
git reset --hard
git checkout -f -B build std-17.6.1-release

echo "commit $(git rev-parse HEAD)"

test -d build && rm -rf build

cd contrib && rm -rf rum

git clone git@github.com:arseny114/rum.git rum  && cd rum && git checkout PGPRO-11599_bitmap && cd ../..

# CC='/usr/bin/gcc' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
  --enable-debug \
  --enable-tap-tests \
  --quiet \
  --prefix=$(pwd)/build
  
echo 'make -sj$(nproc) install -> '; make -sj$(nproc) install
echo 'make -sj$(nproc) -C contrib/rum install -> '; make -sj$(nproc) -C contrib/rum install

./build/bin/initdb -D ./build/data -k --no-locale

./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile

make -s -C contrib/rum check installcheck

./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile
```

```bash
# Link 04d12cac-f904-4842-8ec1-c692c56b1f2c

pgpro-git; go-git;
# <Launch from repo git.postgrespro.ru/pgpro-dev/postgrespro>

cat > ~/.branch << EOF
origin/ent-master
EOF

for branch in $(cat ~/.branch); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f -B local/${branch#origin/} ${branch}

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  
  cd contrib && rm -rf rum
  git clone git@github.com:arseny114/rum.git rum  && cd rum \
  && git checkout PGPRO-11599_bitmap \
  && echo -e "\033[92m commit contrib/rum: $(git rev-parse HEAD) \033[0m" \
  && git --no-pager log -n 1 --pretty=format:"%H %ad %an: %s" --date=iso\
  && cd ../..
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
      --enable-debug \
      --enable-tap-tests \
      --quiet \
      --prefix=$(pwd)/build
      
echo 'make -sj$(nproc) install -> '
(make -sj$(nproc) install && echo -e "make -sj$(nproc) install -> result \033[92m Ok \033[0m" || echo -e "make -sj$(nproc) install -> \033[91m Err \033[0m" )

echo 'make -sj$(nproc) -C contrib/rum install -> '
(make -sj$(nproc) -C contrib/rum install && echo -e "make -sj$(nproc) -C contrib/rum install -> result \033[92m Ok \033[0m" || echo -e "make -sj$(nproc) -C contrib/rum install -> result \033[91m Err \033[0m" ) 
# echo 'make -sj$(nproc) -C contrib/rum install -> '; make -sj$(nproc) -C contrib/rum install
  
  ./build/bin/initdb -D ./build/data -k --no-locale
   
  ./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile
    
  make -s -C contrib/rum check installcheck
    
  ./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile
  
done
```

```bash
# Link 

# ssh tstfrm5
# cd /pgpro/i.mikhaylovskiy/pg-tests

#ssh tstfrm5
#
#cd /pgpro/i.mikhaylovskiy/pg-tests
#
#./testrun.py \
#     --target altlinux-10 \
#     --vm_prefix=jomikk \
#     --vm_ram 8092 \
#     --keep
#
# vssh jomikk--altlinux-10-14584
# cd && cd pgpro/postgrespro/ 
# git rev-parse HEAD

# cp from laptop to tstfrm5
# scp ${MAKEFILES2}/*.mk tstfrm5:/pgpro/i.mikhaylovskiy/pg-tests/upload/

# cp from tstfrm5 to VM and (User, Pass) = (test,TestPass1)
# scp ./*.mk tstfrm5:upload/ test@192.168.122.191:/home/test/pgpro/postgrespro/

# Простая сборка и чек 
# -----------------------------------------------------------------------------
cd ~/pgpro/postgrespro/ && rm -rf build

cat > ~/.branch << EOF
origin/ent-master
EOF

for branch in $(cat ~/.branch); do
  echo; echo "branch: ${branch}"
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f -B build ${branch}

  echo "commit $(git rev-parse HEAD)"
  
  cd contrib && rm -rf rum
  # git clone git@github.com:postgrespro/rum.git rum && cd rum && git checkout upd_pg18 && cd ../..
  git clone https://github.com/postgrespro/rum.git rum && cd rum && git checkout upd_pg18 && cd ../..
  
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
  
done
```


#### Report

##### Launch 04d12cac-f904-4842-8ec1-c692c56b1f2c

До версии 13 после сборки была запись в output: PostgreSQL installation complete.

```text
branch: origin/std-12
HEAD is now at 3b293356dc3 Merge remote-tracking branch 'origin/1c-11' into std-11
branch 'local/std-12' set up to track 'origin/std-12'.
Switched to and reset branch 'local/std-12'
Your branch is up to date with 'origin/std-12'.
commit 54b2c4c4515bfc45e30fb49f0d853406ea6abfe1
Cloning into 'rum'...
remote: Enumerating objects: 3505, done.
remote: Counting objects: 100% (432/432), done.
remote: Compressing objects: 100% (173/173), done.
remote: Total 3505 (delta 313), reused 309 (delta 259), pack-reused 3073 (from 3)
Receiving objects: 100% (3505/3505), 3.40 MiB | 1.12 MiB/s, done.
Resolving deltas: 100% (2490/2490), done.
branch 'PGPRO-11599_bitmap' set up to track 'origin/PGPRO-11599_bitmap'.
Switched to a new branch 'PGPRO-11599_bitmap'
egrep: warning: egrep is obsolescent; using grep -E
egrep: warning: egrep is obsolescent; using grep -E
make -sj$(nproc) install -> 
PostgreSQL installation complete.
make -sj$(nproc) -C contrib/rum install -> 
The files belonging to this database system will be owned by user "jomikk".
This user must also own the server process.
```

##### Launch 04d12cac-f904-4842-8ec1-c692c56b1f2c

```bash
cat > ~/.branch << EOF
origin/REL_12_STABLE
origin/std-12
origin/ent-12
EOF

# Run 278572cb-b823-44a4-b181-430297167cf9
# Ожидаемая ошибка на 12 на 22-10-2025
```
```text
============= creating temporary instance            ==============
============== initializing database system           ==============
============== starting postmaster                    ==============
running on port 54486 with PID 131171
============== creating database "isolation_regression" ==============
CREATE DATABASE
ALTER DATABASE
============== installing rum                         ==============
CREATE EXTENSION
============== running regression test queries        ==============
test predicate-rum                ... FAILED     6880 ms
test predicate-rum-2              ... ok         8105 ms
============== shutting down postmaster               ==============

======================
 1 of 2 tests failed. 
======================
```

##### Launch 04d12cac-f904-4842-8ec1-c692c56b1f2c

```bash
cat > ~/.branch << EOF
origin/ent-master
EOF

# Run 278572cb-b823-44a4-b181-430297167cf9
```
```text
 branch: origin/ent-master 
remote: Enumerating objects: 11, done.
remote: Counting objects: 100% (11/11), done.
remote: Compressing objects: 100% (6/6), done.
remote: Total 6 (delta 4), reused 0 (delta 0), pack-reused 0 (from 0)
Unpacking objects: 100% (6/6), 584 bytes | 584.00 KiB/s, done.
From git.postgrespro.ru:pgpro-dev/postgrespro
   7f9109b9c30..29918df85a5  ent-master -> origin/ent-master
HEAD is now at 7f9109b9c30 Merge remote-tracking branch 'origin/std-master' into ent-master
branch 'local/ent-master' set up to track 'origin/ent-master'.
Reset branch 'local/ent-master'
Your branch is up to date with 'origin/ent-master'.
 commit: 29918df85a5fb3002d34f682bc4a05c8a043a6a9 
Cloning into 'rum'...
remote: Enumerating objects: 3505, done.
remote: Counting objects: 100% (432/432), done.
remote: Compressing objects: 100% (175/175), done.
remote: Total 3505 (delta 313), reused 307 (delta 257), pack-reused 3073 (from 3)
Receiving objects: 100% (3505/3505), 3.40 MiB | 929.00 KiB/s, done.
Resolving deltas: 100% (2490/2490), done.
branch 'PGPRO-11599_bitmap' set up to track 'origin/PGPRO-11599_bitmap'.
Switched to a new branch 'PGPRO-11599_bitmap'
 commit contrib/rum: 99d52bba45e8bd288fef5911873c0d65d5e11f7b 
99d52bba45e8bd288fef5911873c0d65d5e11f7b 2025-10-27 18:31:01 +0300 Arseny Kositsyn: [PGPRO-11599] Fixed CI crashes on version 18 of PostgreSQL at hardcore level. Tags: rum
make -sj$(nproc) install -> 
make -sj8 install -> result  Ok 
make -sj$(nproc) -C contrib/rum install -> 
In file included from ../../src/include/postgres.h:45,
                 from src/rumtidbitmap.h:17,
                 from src/rumtidbitmap.c:15:
src/tidbitmap/tidbitmap18.c:73:27: error: ‘TBM_MAX_TUPLES_PER_PAGE’ undeclared here (not in a function)
   73 | #define WORDS_PER_PAGE  ((TBM_MAX_TUPLES_PER_PAGE - 1) / BITS_PER_BITMAPWORD + 1)
      |                           ^~~~~~~~~~~~~~~~~~~~~~~
../../src/include/c.h:1003:35: note: in definition of macro ‘Max’
 1003 | #define Max(x, y)               ((x) > (y) ? (x) : (y))
      |                                   ^
src/tidbitmap/tidbitmap18.c:97:35: note: in expansion of macro ‘WORDS_PER_PAGE’
   97 |         bitmapword      words[Max(WORDS_PER_PAGE, WORDS_PER_CHUNK)];
      |                                   ^~~~~~~~~~~~~~
...

make: *** [<builtin>: src/rumtidbitmap.o] Error 1
make: *** Waiting for unfinished jobs....
make -sj8 -C contrib/rum install -> result  Err 
```


### 2. Запуск под Valgrind (только стандартные regress тесты)


```bash
pgpro-git; go-git; 

git clean -dfxq
git reset --hard
git checkout -f -B build std-17.6.1-release

test -d build && rm -rf build

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  
  cd contrib && rm -rf rum
  git clone git@github.com:arseny114/rum.git rum  && cd rum \
  && git checkout PGPRO-11599_bitmap \
  && echo -e "\033[92m commit contrib/rum: $(git rev-parse HEAD) \033[0m" \
  && git log -n 1 --pretty=format:"%H %ad %an: %s" --date=iso\
  && cd ../.. 
  
# !!! error: corrupt patch at line 36
git --no-pager apply ${PPG_NOTES}/patches/valgrind/valgrind-by-test-regress.patch

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og"  ./configure \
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

git clone git@github.com:arseny114/rum.git rum  && cd rum && git checkout PGPRO-11599_bitmap 
echo -e "\033[92m commit contrib/rum: $(git rev-parse HEAD) \033[0m" && git --no-pager log -n 1 --pretty=format:"%H %ad %an: %s" --date=iso && cd ../..

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og"  ./configure \
  --enable-debug \
  --enable-tap-tests \
  --quiet \
  --prefix=$(pwd)/build
  
make -sj$(nproc)
make -sj$(nproc) -C contrib/rum 

PYTHONMALLOC=malloc .ci/run_install_check --valgrind contrib/rum
#PYTHONMALLOC=malloc .ci/run_install_check src/test/regress

grep VALGRINDERROR ci_base/postmaster.log
```

```bash
# Link 
pgpro-git; go-git;
# <Launch from repo git.postgrespro.ru/pgpro-dev/postgrespro>

export PG_TEST_EXTRA=big_values

date | tee -a ~/valgrind.log

for branch in $(cat ~/.branch); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  {
    echo "branch: ${branch}"
    date
  } | tee -a ~/valgrind.log
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f -B local/${branch#origin/} ${branch}

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  
  cd contrib && rm -rf rum
  # git clone git@github.com:postgrespro/rum.git rum && cd rum && git checkout upd_pg18 && cd ../..
  git clone git@github.com:arseny114/rum.git rum && cd rum && git checkout PGPRO-11599_bitmap
  echo -e "\033[92m commit contrib/rum: $(git rev-parse HEAD) \033[0m" && git --no-pager log -n 1 --pretty=format:"%H %ad %an: %s" --date=iso && cd ../..
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og"  ./configure \
    --enable-debug \
    --enable-tap-tests \
    --quiet \
    --prefix=$(pwd)/build
  
  make -sj$(nproc)
  make -sj$(nproc) -C contrib/rum 
  
  {
    echo "build"
    date
  } | tee -a ~/valgrind.log

  PYTHONMALLOC=malloc .ci/run_install_check --valgrind contrib/rum

  {
    echo "ci_base/postmaster.log: $(date)"
    grep VALGRINDERROR ci_base/postmaster.log
  } | tee -a ~/valgrind.log

done
```


```bash
pgpro-git; go-git; 
grep VALGRINDERROR ci_base/postmaster.log
```


### 3. Запуск с санитайзерами GCC

```bash
# Clone to postgrespro-sanitize

cd ~/Development/Repo/git.postgrespro.ru
rm -rf pgpro-dev/postgrespro-sanitize
git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ./pgpro-dev/postgrespro-sanitize
cd pgpro-dev/postgrespro-sanitize
```


```bash
# На собранном /usr/bin/gcc недостает библиотек,, либо ссылок на библиотеки, собираем на /usr/bin/gcc-15
cd ~/pgpro

BRANCHES=~/.br11599
LOGFILE=~/combinator11599.log

cat > ${BRANCHES} << EOF
origin/ent-master
EOF


export QA_UTILS=~/Development/Repo/git.postgrespro.ru/qa/utils/

chmod a+x ${QA_UTILS}/combinator.py
    
cd ~/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize

export PG_TEST_EXTRA=big_values

for branch in $(cat ${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  {
    echo "branch: ${branch}"
    date
  } | tee -a ${LOGFILE}
  
  git clean -dfxq
  git reset --hard
  git checkout -f -B build ${branch}

  test -d build && rm -rf build

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"

  cd contrib && rm -rf rum
  
  git clone git@github.com:arseny114/rum.git rum && cd rum && git checkout PGPRO-11599_bitmap
  echo -e "\033[92m commit contrib/rum: $(git rev-parse HEAD) \033[0m" && git --no-pager log -n 1 --pretty=format:"%H %ad %an: %s" --date=iso && cd ../..

  export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0
   
  CC='/usr/bin/gcc-15' \
  CFLAGS="-std=gnu17 -O0 -Wall" \
  CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=nonnull-attribute -fstack-protector" \
  LDFLAGS="-fsanitize=address -fsanitize=undefined -static-libasan"  \
    ./configure \
      --enable-debug \
      --enable-tap-tests --enable-cassert \
      --quiet \
      --prefix=$(pwd)/build
     
  {
    echo
    echo "configure"
    date
  } | tee -a ${LOGFILE}

      
  make -sj$(nproc)
  make -sj$(nproc) -C contrib/rum
  
  {
    echo "build"
    date
  } | tee -a ${LOGFILE}

  make -s -k -C contrib/rum  check;
  
  {
    echo "contrib/rum  check"
    date
  } | tee -a ${LOGFILE}
  
  LABEL=$(echo ${branch} | sed -n 's/origin\///p')
    
    for i in $(seq 10); do
      IDATE=$(date +"%Y%m%d_%H%M%S_%3N")
           
      echo -e "\033[31mIteration ${i}\033[0m";
      echo "date: ${IDATE}"
    
      COMB_DIR=${QA_UTILS}/${LABEL}/comb_${IDATE}
      mkdir -p ${COMB_DIR}
      mkdir -p ${COMB_DIR}/log
      
#      # Makefile.global
#      NO_TEMP_INSTALL=1 \
#      TEMP_CONFIG=${QA_UTILS}/extra.conf \
#      EXTRA_REGRESS_OPTS="--launcher=${QA_UTILS}/combinator.py"
#      # combinator.py
#      COMBINATOR_HISTORY_DIR=${QA_UTILS}/${LABEL}/comb_${IDATE}
             
#      NO_TEMP_INSTALL=1 \
#      TEMP_CONFIG=${QA_UTILS}/extra.conf \
#      EXTRA_REGRESS_OPTS="--launcher=${QA_UTILS}/combinator.py" \
#      COMBINATOR_HISTORY_DIR=${COMB_DIR} \
#      make check > ${QA_UTILS}/check_${IDATE}.log 2>&1;
      
#      echo "combinator + make check"
    
      NO_TEMP_INSTALL=1 \
      TEMP_CONFIG=${QA_UTILS}/extra.conf \
      EXTRA_REGRESS_OPTS="--launcher=${QA_UTILS}/combinator.py" \
      COMBINATOR_HISTORY_DIR=${COMB_DIR} \
      make -C contrib/rum check > ${QA_UTILS}/check_${IDATE}_e.log 2>&1;
      
      echo "combinator + contrib/rum check"
        
      cp -f src/test/regress/log/* ${COMB_DIR}/log/
      
      sleep 3;
    
#      if coredumpctl --no-pager --since=2025-11-11 | grep -E "$(seq -s ':|' 9 23):" || grep '\(: runtime error:\|AddressSanitizer\)' -r src/test/regress/log/; 
#      then
#        echo "FAIL"; break;
#      fi;
    done;
done
```


```bash
cat ~/.br11599 | sed -n 's/origin\///p'

```
 



```text
# not ok 293   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
# parallel group (2 tests):  oidjoins event_trigger

sudo coredumpctl list | grep 2025-11-12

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

### Combinator

```bash
for i in $(seq 2); do
  echo "i = ${i}"
done
```

```bash
pgpro-git; go-git; 

git clean -dfxq
git reset --hard
git checkout -f -B build std-17.6.1-release

test -d build && rm -rf build

cd contrib && rm -rf rum

git clone git@github.com:arseny114/rum.git rum  && cd rum && git checkout PGPRO-11599_bitmap 
echo -e "\033[92m commit contrib/rum: $(git rev-parse HEAD) \033[0m" && git --no-pager log -n 1 --pretty=format:"%H %ad %an: %s" --date=iso && cd ../..

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og"  ./configure \
  --enable-debug \
  --enable-tap-tests \
  --quiet \
  --prefix=$(pwd)/build

  echo -e "\033[92m configure ok \033[0m"

export PG_TEST_EXTRA=big_values

for i in $(seq 1); do
  echo "iteration ${i}";
  date; 
  rm /tmp/combinator/*;
   
  export ASAN_OPTIONS=detect_stack_use_after_return=0:detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0 
  
  make -sj$(nproc)
  make -sj$(nproc) -C contrib/rum
  
  echo -e "\033[92m build ok \033[0m"
 
  #EXTRA_REGRESS_OPTS="--launcher=/home/jomikk/Downloads/combinator.py" \
  make -s -k -C contrib/rum check &> check.log;
  #make check &> check.log;
  
  sleep 2;
  
  echo -e "\033[92m contrib/rum check ok \033[0m"
  
    if coredumpctl; then
      echo "FAIL";
      break;
    fi;
done;

```


#### Report


##### Launch 




```bash
vanilla-git; go-git; 
git --no-pager tag -n | grep _STABLE
```


