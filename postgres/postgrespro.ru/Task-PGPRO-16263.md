

#### Main test

```bash
BRANCHES=~/.16263

cat > ${BRANCHES} << EOF
origin/PGPRO-16263-ent-master-3
EOF

cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

for branch in $(cat ${BRANCHES}); do
  
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
  make -s tree-delete reset configure2 do-install-world initdb start psql-f \
    BRANCH=${branch} \
    CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
    CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
      
  make -s do-check do-installcheck stop
  make -s do-check EXT=src/test/recovery PG_TEST_EXTRA=wal_consistency_checking
  
done;
```

```text
[Run] log
e91efe4ca0a1a19f28aa86a344a56f748b09c720
   --> commit date: 2025-12-14 22:22:18 +0300, author date: 2025-09-17 09:33:35 +0900
   --> Michael Paquier: [PGPRO-16263] Fix shared memory calculation size of PgAioCtl

e62f0cecaf1b59cfc8b225e9344615c6d8fe0478
   --> commit date: 2025-12-14 22:17:29 +0300, author date: 2025-12-12 15:02:05 +0300
   --> Maksim Melnikov: [PGPRO-16263] Restore convert_page after vanilla conflicts.

34a65ed5a8ca69359b2aad9f2c596812a8543152
   --> commit date: 2025-12-14 22:06:17 +0300, author date: 2025-12-11 13:18:51 +0300
   --> Maksim Melnikov: [PGPRO-16263] Restore page_repar after vanilla conflicts.

26e0828e0cb0900bd4e70e856b414fea3ba67d3e
   --> commit date: 2025-12-14 22:05:43 +0300, author date: 2025-09-29 11:42:26 +0300
   --> Svetlana Derevyanko: [PGPRO-16263] Add perl tests for heap_convert

b8d77a24039ec920f5816de9f3bb68f353f48dad
   --> commit date: 2025-12-14 13:37:06 +0300, author date: 2025-12-14 13:37:06 +0300
   --> Marina Polyakova: Merge remote-tracking branch 'origin/std-master' into ent-master
[Ok] log

```



```bash
BRANCHES=~/.16263

cat > ${BRANCHES} << EOF
origin/PGPRO-16263-ent-master-3
EOF

cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

for branch in $(cat ${BRANCHES}); do
  
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
  make -s tree-delete reset checkout-26e0828e0cb0900bd4e70e856b414fea3ba67d3e configure2 do-install-world initdb start psql-f \
    BRANCH=${branch} \
    CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
    CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
      
  make -s do-check do-installcheck stop
  make -s do-check EXT=src/test/recovery PG_TEST_EXTRA=wal_consistency_checking
  
done;
```




```bash
# Link 

cd ~/pgpro

# <Launch from repo git.postgrespro.ru/pgpro-dev/postgrespro>
cat > ~/.branch << EOF
origin/PGPRO-16263-ent-master-3
EOF

export PG_TEST_EXTRA=wal_consistency_checking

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
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og"  ./configure \
    --enable-debug \
    --enable-tap-tests \
    --quiet \
    --prefix=$(pwd)/build
  
  make -sj$(nproc)
#  make -sj$(nproc) -C contrib/rum 
  
  {
    echo "build"
    date
  } | tee -a ~/valgrind.log

  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery

  {
    echo "ci_base/postmaster.log: $(date)"
    grep VALGRINDERROR ci_base/postmaster.log
  } | tee -a ~/valgrind.log

done
```




```bash
cd ~/pgpro

export PG_TEST_EXTRA=wal_consistency_checking

git fetch --all
git clean -dfxq
git reset --hard
git checkout origin/PGPRO-16263-ent-master-3

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

# # Patch for hash: e91efe4ca0a1a19f28aa86a344a56f748b09c720
# PATCH=~/Downloads/p.patch
# git apply --check ${PATCH} \
#   && (git apply  ${PATCH} && echo "[Ok] git apply patch: ${PATCH}") || echo "[No] git apply patch: ${PATCH}"

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" \
  ./configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/build

make -sj$(nproc) world-bin

PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery

echo "$(pwd)/ci_base/postmaster.log"
grep VALGRINDERROR ci_base/postmaster.log
```





```bash
coredumpctl list | grep 2025-12-16
```

### Test 2


Проводим стандартно
```bash
cd ~/pgpro

export PG_TEST_EXTRA=wal_consistency_checking

git fetch --all
git clean -dfxq
git reset --hard
git checkout origin/PGPRO-16263-ent-master-3

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

# # Patch for hash: e91efe4ca0a1a19f28aa86a344a56f748b09c720
# PATCH=~/Downloads/p.patch
# git apply --check ${PATCH} \
#   && (git apply  ${PATCH} && echo "[Ok] git apply patch: ${PATCH}") || echo "[No] git apply patch: ${PATCH}"

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" \
  ./configure --enable-debug --enable-tap-tests --with-liburing --quiet --prefix=$(pwd)/build

#CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" \
#  ./configure --enable-debug --enable-tap-tests --with-liburing --quiet --prefix=$(pwd)/build

make -sj$(nproc) install-world-bin

./build/bin/initdb -D ./build/data -k --no-locale

for io in 'worker' 'sync' 'io_uring'; do
  # echo "io_method = ${io}"

  echo "Check options - postgresql.conf; $(date)" && \
  sed -i "s/^#\?io_method = .*$/io_method = ${io}/" ./build/data/postgresql.conf && \
  sed -n '/io_method/{=;p}' ./build/data/postgresql.conf && \
   
  ./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile
    
  make -s -C src/test/recovery check installcheck

  echo "- [${io}] -"
  echo

  ./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile
done;

cd -

```

Теперь валгриндом с разными параметрами на том что уже собрано  перед этим меняем:

```text
diff --git a/.ci/run_test_base b/.ci/run_test_base
index 2fc42ae8fd3..7afe8a1f8e6 100755
--- a/.ci/run_test_base
+++ b/.ci/run_test_base
@@ -86,6 +86,13 @@ export PGPORT
 # start backend
 # We need word splitting here
 # shellcheck disable=SC2086
+
+echo "=========== this postgresql.conf; ////////////////////////// $(pwd)  ${IO} ======= "
+
+  echo "Check options - postgresql.conf; $(date)" && \
+  sed -i "s/^#\?io_method = .*$/io_method = ${IO}/" "$PGDATA/postgresql.conf" && \
+  sed -n '/io_method/{=;p}' "$PGDATA/postgresql.conf" && \
+
 pg_ctl start  -D "${PGDATA}" -l "${PGDATA}/postmaster.log" ${LAUNCHER} &&
 pg_isready -d postgres -t $WAITTIME
 start_status="$?"
```


```bash
cd ~/pgpro

export PG_TEST_EXTRA=wal_consistency_checking

for io in 'worker' 'sync' 'io_uring'; do
 export IO=${io}

 PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery

 echo "$(pwd)/ci_base/postmaster.log"
 grep VALGRINDERROR ci_base/postmaster.log
 cp "$(pwd)/ci_base/postmaster.log" ~/postmaster_${io}.log

done;

cd -

```
