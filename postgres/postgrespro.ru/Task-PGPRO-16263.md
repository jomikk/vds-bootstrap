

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
  
  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress

  {
    echo "ci_base/postmaster.log: $(date)"
    grep VALGRINDERROR ci_base/postmaster.log
  } | tee -a ~/valgrind.log

done
```

```bash
cd ~/pgpro

git fetch --all
git clean -dfxq
git reset --hard
#git checkout origin/PGPRO-16263-ent-master-3
git checkout origin/ent-17

git --no-pager log --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso | tee ~/buffer-git-ent-17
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

PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress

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


### Test 3



```bash
cd ~/pgpro

export PG_TEST_EXTRA=wal_consistency_checking

git fetch --all
git clean -dfxq
git reset --hard
#git checkout origin/PGPRO-16263-ent-master-3
git checkout origin/ent-18

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

# detect_leaks=0          # Отключает обнаружение утечек памяти (можно включить позже)
# abort_on_error=1        # Немедленно завершает программу при первой ошибке
# disable_coredump=0      # Разрешает создание core-файлов при падении
# strict_string_checks=1  # Строгая проверка строковых функций (strcpy и т.д.)
# check_initialization_order=1  # Проверяет порядок инициализации глобальных переменных
# strict_init_order=1     # Строгая проверка порядка инициализации
# detect_odr_violation=0  # Отключает проверку нарушений ODR (One Definition Rule)
# detect_stack_use_after_return=0  # Отключает проверку использования стека после возврата
export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0

# # C99 с GNU расширениями, без оптимизаций, все предупреждения
CC='/usr/bin/gcc-15' \
CFLAGS="-std=gnu17 -O0 -Wall" \
CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=nonnull-attribute -fstack-protector" \
LDFLAGS="-fsanitize=address -fsanitize=undefined -static-libasan"  \
  ./configure \
    --enable-debug \
    --enable-tap-tests --enable-cassert \
    --quiet \
    --prefix=$(pwd)/build

make -sj$(nproc) world-bin

# Далее каждый номер отдельно
```

```bash
# 1
cd ~/pgpro

export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0

make -s -C src/test/recovery check
```

```bash  
#2
cd ~/pgpro

export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0

make -s -C src/test/recovery installcheck
```

```bash
#3.1
cd ~/pgpro

export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0
export io_method='worker' # 'worker' 'sync' 'io_uring'

make -sj$(nproc) install-world-bin

./build/bin/initdb -D ./build/data -k --no-locale

echo "Check options - postgresql.conf; $(date)" && \
sed -i "s/^#\?io_method = .*$/io_method = ${io_method}/" ./build/data/postgresql.conf && \
sed -n '/io_method/{=;p}' ./build/data/postgresql.conf && \
   
./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile
  
cat > .pgsql << EOF
select version();

-- 1. Создаем тестовую БД
CREATE DATABASE page_repair_test;

--select * from pg_database;

-- 2. Создаем таблицу и наполняем данными
CREATE TABLE critical_data (
    id SERIAL PRIMARY KEY,
    data TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT NOW()
);

INSERT INTO critical_data (data)
SELECT md5(random()::text) FROM generate_series(1, 100000);

-- 3. Симулируем повреждение страниц
-- Запоминаем путь к файлу таблицы
SELECT pg_relation_filepath('critical_data');
EOF

./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql
    
./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile
```

```bash
#3.2
cd ~/pgpro

export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0
export io_method='worker' # 'worker' 'sync' 'io_uring'

export fp=./build/data/base/5/16386
test -f ${fp} && (dd if=/dev/urandom of=${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted') || echo 'the file is NOT corrupted'
``` 


```bash
cd ~/pgpro

export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0
export io_method='worker' # 'worker' 'sync' 'io_uring'

./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile
  
cat > .pgsql << EOF
select version();

-- 5. Пытаемся прочитать данные (должна быть ошибка)
SELECT * FROM critical_data WHERE id = 5;
EOF

./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql

        
cat > .pgsql << EOF
CREATE EXTENSION IF NOT EXISTS pg_surgery;

-- Проверяем, установлено ли расширение в системе
SELECT * FROM pg_available_extensions WHERE name = 'pg_surgery';

-- Проверяем, создано ли в текущей БД
SELECT * FROM pg_extension WHERE extname = 'pg_surgery';

-- Пытаемся восстановить
SELECT pg_repair_page('critical_data'::regclass, 1);

SELECT * FROM critical_data WHERE id = 5;
EOF

./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql
      
#make -s -C src/test/recovery check installcheck

echo "- [${io_method}] -"
echo

./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile

coredumpctl list | grep 2025-12-16

```




```bash
# Проверим падение от https://jira.postgrespro.ru/browse/PGPRO-16481
cd ~/pgpro

export PG_TEST_EXTRA=wal_consistency_checking

git fetch --all
git clean -dfxq
git reset --hard
git checkout origin/ent-17
#git checkout origin/PGPRO-16263-ent-master-3

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

# # Patch for hash: e91efe4ca0a1a19f28aa86a344a56f748b09c720
#PATCH=${PPG_NOTES}/patches/valgrind/valgrind-ent-17-corrected.patch
#git apply --check ${PATCH} \
#    && (git apply  ${PATCH} && echo "[Ok] git apply patch: ${PATCH}") || echo "[No] git apply patch: ${PATCH}"
# 

# # Patch for hash: e91efe4ca0a1a19f28aa86a344a56f748b09c720
# PATCH=~/Downloads/p.patch
# git apply --check ${PATCH} \
#   && (git apply  ${PATCH} && echo "[Ok] git apply patch: ${PATCH}") || echo "[No] git apply patch: ${PATCH}"

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" \
  ./configure --enable-debug --enable-tap-tests --with-liburing --quiet --prefix=$(pwd)/build

#CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" \
#  ./configure --enable-debug --enable-tap-tests --with-liburing --quiet --prefix=$(pwd)/build

make -sj$(nproc) install-world-bin

#./build/bin/initdb -D ./build/data -k --no-locale --data-checksums
./build/bin/initdb -D ./build/data -k --no-locale

#for io in 'worker' 'sync' 'io_uring'; do
#  # echo "io_method = ${io}"
#
#  echo "Check options - postgresql.conf; $(date)" && \
#  sed -i "s/^#\?io_method = .*$/io_method = ${io}/" ./build/data/postgresql.conf && \
#  sed -n '/io_method/{=;p}' ./build/data/postgresql.conf && \
   
  ./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile
  
cat > .pgsql << EOF
select version();
EOF

  valgrind --leak-check=yes ./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql  
  
cat > .pgsql << EOF
create temp table test as select generate_series(0,500500)::text;
ALTER TABLE test SET (parallel_workers = 0);
create index test_idx on test (generate_series);
EOF

  valgrind --leak-check=yes ./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql
     
#  make -s -C src/test/recovery check installcheck

  echo "- [${io}] -"
  echo

  ./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile
#done;

cd -

```

```bash
cd ~/pgpro

  ./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile
  
cat > .pgsql << EOF
select version();
EOF

  valgrind --leak-check=full --show-leak-kinds=all --tool=memcheck ./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql  
    
  
cat > .pgsql << EOF
create temp table test as select generate_series(0,500500)::text;
ALTER TABLE test SET (parallel_workers = 0);
create index test_idx on test (generate_series);
EOF

  valgrind --leak-check=full --show-leak-kinds=all --tool=memcheck ./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql
     
#  make -s -C src/test/recovery check installcheck

  echo "- [${io}] -"
  echo

  ./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile
#done;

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

#for io in 'worker' 'sync' 'io_uring'; do
# export IO=${io}

 PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery

 echo "$(pwd)/ci_base/postmaster.log"
 grep VALGRINDERROR ci_base/postmaster.log
 cp "$(pwd)/ci_base/postmaster.log" ~/postmaster_PGPRO-16481.log

#done;

cd -

```


### ASAN_OPTIONS

```bash
# Проверим падение от https://jira.postgrespro.ru/browse/PGPRO-16481
cd ~/pgpro

export PG_TEST_EXTRA=wal_consistency_checking

git fetch --all
git clean -dfxq
git reset --hard
#git checkout origin/ent-17
git checkout origin/PGPRO-16263-ent-master-3

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0

# # C99 с GNU расширениями, без оптимизаций, все предупреждения
CC='/usr/bin/gcc-15' \
CFLAGS="-std=gnu17 -O0 -Wall" \
CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=nonnull-attribute -fstack-protector" \
LDFLAGS="-fsanitize=address -fsanitize=undefined -static-libasan"  \
  ./configure \
    --enable-debug \
    --enable-tap-tests --enable-cassert \
    --quiet \
    --prefix=$(pwd)/build

make -sj$(nproc) install-world-bin

#./build/bin/initdb -D ./build/data -k --no-locale --data-checksums
./build/bin/initdb -D ./build/data -k --no-locale

./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile
  
cat > .pgsql << EOF
select version();
EOF

  ./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql  
  
cat > .pgsql << EOF
create temp table test as select generate_series(0,500500)::text;
ALTER TABLE test SET (parallel_workers = 0);
create index test_idx on test (generate_series);
EOF

  ./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql
     
./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile


cd -

```

```bash
cd ~/pgpro

  ./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile
  
cat > .pgsql << EOF
select version();
EOF

  valgrind --leak-check=full --show-leak-kinds=all --tool=memcheck ./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql  
    
  
cat > .pgsql << EOF
create temp table test as select generate_series(0,500500)::text;
ALTER TABLE test SET (parallel_workers = 0);
create index test_idx on test (generate_series);
EOF

  valgrind --leak-check=full --show-leak-kinds=all --tool=memcheck ./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql
     
#  make -s -C src/test/recovery check installcheck

  echo "- [${io}] -"
  echo

  ./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile
#done;

cd -

```



#### Bisect - бисектить. 

```bash
# Проверим падение от https://jira.postgrespro.ru/browse/PGPRO-16481
cd ~/pgpro

git fetch --all
git clean -dfxq
git reset --hard
#git checkout origin/ent-17
git checkout origin/PGPRO-16263-ent-master-3


cat > test_script.sh << 'EOF'

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" \
  ./configure --enable-debug --enable-tap-tests --with-liburing --quiet --prefix=$(pwd)/build

make -sj$(nproc) install-world-bin

rm -rf ./build/data

./build/bin/initdb -D ./build/data -k --no-locale
./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile

CHECK=0
./build/bin/psql --pset=pager=off -d 'postgres' -c "create temp table test as select generate_series(0,500500)::text;ALTER TABLE test SET (parallel_workers = 0);create index test_idx on test (generate_series);" || CHECK=1
./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile

if [ $CHECK -eq 0 ]; then
    exit 0  # good
else
    exit 1  # bad
fi
EOF

chmod +x test_script.sh


git bisect start
git bisect bad HEAD
git bisect good 603333f25312c5b6701f6b1eb4eb90af3b76a611
git bisect run ./test_script.sh


cd -

```


#### Обязательно провести тесты для сценариев когда конвертация проходит  с ошибками(причины ошибок можно посмотреть в heap_convert)

Создаем std-XX на нем большую таблицу и брин индекс, затем обновляем до нашей ветки, смотрим чтобы выжило на новом после запроса данных.


```bash
cd ~/pgpro

{
#git --no-pager tag | grep -E 'REL_17_[0-9]$';
git --no-pager branch -r | grep -E 'origin/std-1[1-9]$';
git --no-pager branch -r | grep -E 'origin/ent-16.[1-9][0-9]?$';
git --no-pager branch -r | grep -E 'origin/ent-17.[1-9]$';
git --no-pager branch -r | grep -E 'origin/16357-ent-18$';
} | sed 's/^[[:space:]]*//; s/[[:space:]]*$//' | tee ${BRANCHES}

```



```bash
# Создаем окружение в виде редакций - стандарт и энтерпрайз.

test -d ~/sandbox && rm -rf ~/sandbox || mkdir -p ~/sandbox

cd ~/pgpro
(
for ed in 'std' 'ent'; do
  git fetch --all
  git clean -dfxq
  git reset --hard

  case $ed in
    std) git checkout origin/std-18 ;;
    ent) git checkout origin/PGPRO-16263-ent-master-3 ;;
      *) echo 'Ed. error : ${ed}' && exit 1 ;;
  esac

  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

  pfx=$(echo ~)/sandbox/${ed}

  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" \
    ./configure --enable-debug --enable-tap-tests --with-liburing --quiet --prefix=${pfx}

  make -sj$(nproc) install-world-bin

  ${pfx}/bin/initdb -D ${pfx}/data -k --no-locale
 
  echo "Check options - postgresql.conf; $(date)" && \
  sed -i "s/^#\?fsync = .*$/fsync = on/" "${pfx}/data/postgresql.conf" && \
  sed -i "s/^#\?synchronous_commit = .*$/synchronous_commit = on/" "${pfx}/data/postgresql.conf" && \
  sed -i "s/^#\?synchronous_standby_names = .*$/synchronous_standby_names = '*'/" "${pfx}/data/postgresql.conf" && \
  echo "page_repair = on" >> "${pfx}/data/postgresql.conf"
#  sed -i "s/^#\?page_repair = .*$/page_repair = on/" "${pfx}/data/postgresql.conf"
  
  sed -n '/fsync/{=;p}' "${pfx}/data/postgresql.conf" && \
  sed -n '/synchronous_commit/{=;p}' "${pfx}/data/postgresql.conf" && \
  sed -n '/synchronous_standby_names/{=;p}' "${pfx}/data/postgresql.conf" && \
  sed -n '/^page_repair/{=;p}' "${pfx}/data/postgresql.conf"
  
# $node_master->append_conf('postgresql.conf', "fsync=on");
# $node_master->append_conf('postgresql.conf', "synchronous_commit=on");
# $node_master->append_conf('postgresql.conf', "synchronous_standby_names='*'");
# $node_master->append_conf('postgresql.conf', "page_repair=on");  
  
done;
)
```

```bash
ctl=

pfx=$(echo ~)/sandbox/std && cd ${pfx}

  echo "Check options - postgresql.conf; $(date)" && \
  sed -i "s/^#\?fsync = .*$/fsync = on/" "${pfx}/data/postgresql.conf" && \
  sed -i "s/^#\?synchronous_commit = .*$/synchronous_commit = on/" "${pfx}/data/postgresql.conf" && \
  sed -i "s/^#\?synchronous_standby_names = .*$/synchronous_standby_names = '*'/" "${pfx}/data/postgresql.conf" && \
    echo " page_repair = on" >> "${pfx}/data/postgresql.conf"
  
  sed -n '/^fsync/{=;p}' "${pfx}/data/postgresql.conf" && \
  sed -n '/^synchronous_commit/{=;p}' "${pfx}/data/postgresql.conf" && \
  sed -n '/^synchronous_standby_names/{=;p}' "${pfx}/data/postgresql.conf" && \
  sed -n '/page_repair/{=;p}' "${pfx}/data/postgresql.conf"

  case $ctl in
    +) ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile ;;
    -) ./bin/pg_ctl stop -D ${pfx}/data ;;
    *) echo 'Need +/-' ;;
  esac
```

```bash
# Тест, делаем std
pfx=$(echo ~)/sandbox/std && cd ${pfx}

./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile

cat > .pgsql << EOF
select version(), pg_backend_pid();

CREATE TABLE sensor_readings (
  reading_id bigserial,
  device_id integer NOT NULL,
  recorded_at timestamptz NOT NULL DEFAULT now(),
  sensor_type varchar(20) NOT NULL,
  value double precision NOT NULL,
  battery_level smallint,
  location point,
  metadata jsonb,
  PRIMARY KEY (reading_id, recorded_at)
) PARTITION BY RANGE (recorded_at);

-- Создаем партиции по месяцам
CREATE TABLE sensor_readings_2025_11
    PARTITION OF sensor_readings
        FOR VALUES FROM ('2025-11-01') TO ('2025-12-01');

CREATE TABLE sensor_readings_2025_12
    PARTITION OF sensor_readings
        FOR VALUES FROM ('2025-12-01') TO ('2026-01-01');

-- Создаем BRIN индекс на каждой партиции
CREATE INDEX idx_readings_2025_11_brin ON sensor_readings_2025_11
    USING brin (recorded_at, device_id) WITH (pages_per_range = 32);

CREATE INDEX idx_readings_2025_12_brin ON sensor_readings_2025_12
    USING brin (recorded_at, device_id) WITH (pages_per_range = 32);


-- Генерация с использованием generate_series
CREATE OR REPLACE FUNCTION generate_iot_data_fast(
    num_devices integer DEFAULT 100,
    days_back integer DEFAULT 30,  -- меньший период для скорости
    interval_minutes integer DEFAULT 5  -- каждые 5 минут
) RETURNS void AS $$
DECLARE
  curr_time timestamptz ;
BEGIN
    curr_time := '2025-12-17'::timestamptz;
INSERT INTO sensor_readings (device_id, recorded_at, sensor_type, value, battery_level)
SELECT
    device_id,
    reading_time,
    sensor_type,
    normal_value + anomaly_value as value,
    100 - (row_number() OVER (PARTITION BY device_id) /
           (24.0 * 60 / interval_minutes * days_back * 0.1)) as battery_level
FROM (
         SELECT
             d.device_id,
             t.reading_time,
             st.sensor_type,
             -- Нормальное значение + случайный шум
             20 + random() * 30 as normal_value,
             -- Аномалии в 5% случаев
             CASE WHEN random() < 0.05 THEN 50 + random() * 100 ELSE 0 END as anomaly_value
         FROM
             generate_series(1, num_devices) as d(device_id),
             generate_series(curr_time - (days_back || ' days')::interval, curr_time, (interval_minutes || ' minutes')::interval) as t(reading_time),
             (VALUES ('temperature'), ('humidity'), ('pressure'), ('co2')) as st(sensor_type)
     ) as data;
END;
$$ LANGUAGE plpgsql;

SELECT generate_iot_data_fast(7, 30, 2);

SELECT pg_relation_filepath('idx_readings_2025_11_brin');

-- 1. Статистика по устройствам
select
    device_id,
    count(*) as readings_count,
    avg(value) as avg_value,
    min(value) as min_value,
    max(value) as max_value,
    percentile_cont(0.95) within group (order by value) as p95_value
from sensor_readings
group by device_id
order by device_id;
EOF

./bin/psql --pset=pager=off -d 'postgres' -f .pgsql
./bin/pg_ctl stop -D ${pfx}/data
```




```bash
pfx=$(echo ~)/sandbox/ent && cd ${pfx}

./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile

cat > .pgsql << EOF
select version();

EOF

./bin/psql --pset=pager=off -d 'postgres' -f .pgsql
./bin/pg_ctl stop -D ${pfx}/data

```

export fp=./build/data/base/5/16386
test -f ${fp} && (dd if=/dev/urandom of=${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted') || echo 'the file is NOT corrupted'

```bash
# Так в JB работает запуски скриптов в IDE
(
set +x  # отключаем вывод команд
echo 'test exit'
test -d ~/sandbox && echo 'Ok' || exit 1
)


```


































