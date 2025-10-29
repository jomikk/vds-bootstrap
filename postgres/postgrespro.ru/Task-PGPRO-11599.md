
```bash
ss -xlp | grep .s.PGSQL.
```

```bash
cat /proc/sys/kernel/random/uuid
```

```bash
pgpro-git; go-git; 
{
#echo -e "\033[35m"  
git --no-pager branch -r | grep -E 'origin/REL9_6_STABLE$';
git --no-pager branch -r | grep -E 'origin/REL_[1-9]?[0-9]_STABLE$';
git --no-pager branch -r | grep -E 'origin/std-9.6$';
git --no-pager branch -r | grep -E 'origin/std-[1-9]?[0-9]$';
git --no-pager branch -r | grep -E 'origin/ent-9.6$';
git --no-pager branch -r | grep -E 'origin/ent-[1-9]?[0-9]$';
git --no-pager branch -r | grep -E 'origin/ent-master$';
#echo -e "\033[0m"
} | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | tee ~/.branch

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
  git clone git@github.com:arseny114/rum.git rum 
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

grep VALGRINDERROR ci_base/postmaster.log
```

```bash
# Link 
pgpro-git; go-git;
# <Launch from repo git.postgrespro.ru/pgpro-dev/postgrespro>

date | tee -a ~/valgrind.log

for branch in $(cat ~/.branch); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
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

  PYTHONMALLOC=malloc .ci/run_install_check --valgrind contrib/rum

  echo "branch: ${branch}" | tee -a ~/valgrind.log
  grep VALGRINDERROR ci_base/postmaster.log | tee -a ~/valgrind.log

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

cd ~/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize

for branch in $(cat ~/.branch); do
  echo; echo "branch: ${branch}" | tee -a ~/asan.log
  date | tee -a ~/asan.log
  
  git clean -dfxq
  git reset --hard
  git checkout -f -B build ${branch}

  test -d build && rm -rf build

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"

  cd contrib && rm -rf rum
  
  git clone git@github.com:arseny114/rum.git rum && cd rum && git checkout PGPRO-11599_bitmap
  echo -e "\033[92m commit contrib/rum: $(git rev-parse HEAD) \033[0m" && git --no-pager log -n 1 --pretty=format:"%H %ad %an: %s" --date=iso && cd ../..
  
  CC='/usr/bin/gcc-15' \
  CFLAGS="-std=gnu17 -O0 -Wall" \
  CPPFLAGS="-Og \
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
  
  echo "build" | tee -a ~/asan.log
  date | tee -a ~/asan.log

  export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0
  make -s -k -C contrib/rum  check;
  
  echo "contrib/rum  check" | tee -a ~/asan.log
  date | tee -a ~/asan.log

done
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

#### Report



##### Launch 1

```text
detect_stack_use_after_return=0
Вот такой ключик для export ASAN_OPTIONS фиксит ошибку

ERROR:  stack depth limit exceeded
HINT:  Increase the configuration parameter "max_stack_depth" (currently 2048kB), after ensuring the platform's stack depth limit is adequate.
command failed: "psql" -X -c "CREATE DATABASE \"contrib_regression\" TEMPLATE=template0" "postgres"
make: *** [../../src/makefiles/pgxs.mk:451: check] Error 2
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



           PID: 782157 (postgres)
           UID: 1000 (jomikk)
           GID: 1000 (jomikk)
        Signal: 6 (ABRT)
     Timestamp: Wed 2025-10-22 15:33:15 MSK (50min ago)
Command Line: /home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres --boot -F -c log_checkpoints=false -X 16777216 -k
Executable: /home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres
Control Group: /user.slice/user-1000.slice/user@1000.service/app.slice/app-org.kde.konsole@7a08e8a9dcea40bcb0c12afcdccbe2c4.service
Unit: user@1000.service
User Unit: app-org.kde.konsole@7a08e8a9dcea40bcb0c12afcdccbe2c4.service
Slice: user-1000.slice
Owner UID: 1000 (jomikk)
Boot ID: b30f3d1fcd824e45bdf0d8a9b9ccffed
Machine ID: e5c8ba25c2e04b9ba5e4cf18dea38b7f
Hostname: fedora
Storage: /var/lib/systemd/coredump/core.postgres.1000.b30f3d1fcd824e45bdf0d8a9b9ccffed.782157.1761136395000000.zst (present)
Size on Disk: 87.2M
Message: Process 782157 (postgres) of user 1000 dumped core.

                Module libicudata.so.76 from rpm icu-76.1-4.fc42.x86_64
                Module libicui18n.so.76 from rpm icu-76.1-4.fc42.x86_64
                Module libicuuc.so.76 from rpm icu-76.1-4.fc42.x86_64
                Module libz.so.1 from rpm zlib-ng-2.2.5-2.fc42.x86_64
                Stack trace of thread 782157:
                #0  0x00007f390da81e9c __pthread_kill_implementation (libc.so.6 + 0x73e9c)
                #1  0x00007f390da27f3e raise (libc.so.6 + 0x19f3e)
                #2  0x00007f390da0f6d0 abort (libc.so.6 + 0x16d0)
                #3  0x000000000186c4c2 errfinish (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x146c4c2)
                #4  0x00000000007ce795 RecordTransactionAbort (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x3ce795)
                #5  0x00000000007cebc2 AbortTransaction (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x3cebc2)
                #6  0x00000000007d1015 AbortOutOfAnyTransaction (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x3d1015)
                #7  0x000000000189a61f ShutdownPostgres (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x149a61f)
                #8  0x000000000135e656 shmem_exit (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0xf5e656)
                #9  0x000000000135ea00 proc_exit_prepare (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0xf5ea00)
                #10 0x000000000135ec53 proc_exit (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0xf5ec53)
                #11 0x000000000186c458 errfinish (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x146c458)
                #12 0x00000000018d8b41 check_stack_depth (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x14d8b41)
                #13 0x0000000000871d3e CheckAttributeType (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x471d3e)
                #14 0x0000000000872637 CheckAttributeNamesTypes (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x472637)
                #15 0x000000000087680d heap_create_with_catalog (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x47680d)
                #16 0x000000000083cd04 boot_yyparse (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x43cd04)
                #17 0x000000000084b11e BootstrapModeMain (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x44b11e)
                #18 0x0000000000dfcce5 main (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x9fcce5)
                #19 0x00007f390da11575 __libc_start_call_main (libc.so.6 + 0x3575)
                #20 0x00007f390da11628 __libc_start_main@@GLIBC_2.34 (libc.so.6 + 0x3628)
                #21 0x00000000004012c5 _start (/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize/build/bin/postgres + 0x12c5)
                ELF object binary architecture: AMD x86-64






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