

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
  echo; echo "Edition : ${ed}"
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

#  ${pfx}/bin/initdb -D ${pfx}/data -k --no-locale
  case $ed in
    std) ${pfx}/bin/initdb -D ${pfx}/data -k  ;;
    ent) ${pfx}/bin/initdb -D ${pfx}/data -k --no-locale ;;
      *) echo 'Ed. error : ${ed}' && exit 1 ;;
  esac
 
# Если включить на стд на хеше 1ea05030d072fe65d5854271d7b868ec695478aa DDL простейшее зависает 
#  echo "Check options - postgresql.conf; $(date)" && \
#  sed -i "s/^#\?fsync = .*$/fsync = on/" "${pfx}/data/postgresql.conf" && \
#  sed -i "s/^#\?synchronous_commit = .*$/synchronous_commit = on/" "${pfx}/data/postgresql.conf" && \
#  sed -i "s/^#\?synchronous_standby_names = .*$/synchronous_standby_names = '*'/" "${pfx}/data/postgresql.conf" && \
#  sed -i "s/^#\?page_repair = .*$/page_repair = on/" "${pfx}/data/postgresql.conf"
#  
#  sed -n '/^fsync/{=;p}' "${pfx}/data/postgresql.conf" && \
#  sed -n '/^synchronous_commit/{=;p}' "${pfx}/data/postgresql.conf" && \
#  sed -n '/^synchronous_standby_names/{=;p}' "${pfx}/data/postgresql.conf" && \
#  sed -n '/^page_repair/{=;p}' "${pfx}/data/postgresql.conf"
  
# $node_master->append_conf('postgresql.conf', "fsync=on");
# $node_master->append_conf('postgresql.conf', "synchronous_commit=on");
# $node_master->append_conf('postgresql.conf', "synchronous_standby_names='*'");
# $node_master->append_conf('postgresql.conf', "page_repair=on");  
  
done;
)
cd -
```

```bash
# Тест, делаем std
pfx=$(echo ~)/sandbox/std && cd ${pfx}

./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
./bin/psql --pset=pager=off -d 'postgres' -f ${PPG_NOTES}/sql-by-tasks/pgpro-16263/std-data.sql
./bin/pg_ctl stop -D ./data
cd -
```

```bash
pfx=$(echo ~)/sandbox/std && cd ${pfx}

# Подставить pg_relation_filepath из пред. output
export fp=./data/base/5/16411
test -f ${fp} && (dd if=/dev/urandom of=${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted') || echo 'the file is NOT corrupted'
cd -
```

```bash
pfx=$(echo ~)/sandbox/ent && cd ${pfx}

./bin/pg_upgrade -D ./data -d ./../std/data -B ./bin -b ./../std/bin

  echo "Check options - postgresql.conf; $(date)" && \
  sed -i "s/^#\?fsync = .*$/fsync = on/" "${pfx}/data/postgresql.conf" && \
  sed -i "s/^#\?synchronous_commit = .*$/synchronous_commit = on/" "${pfx}/data/postgresql.conf" && \
  sed -i "s/^#\?synchronous_standby_names = .*$/synchronous_standby_names = '*'/" "${pfx}/data/postgresql.conf" && \
  sed -i "s/^#\?page_repair = .*$/page_repair = on/" "${pfx}/data/postgresql.conf"
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" "${pfx}/data/postgresql.conf"
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" "${pfx}/data/postgresql.conf"
  sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" "${pfx}/data/postgresql.conf"
  sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" "${pfx}/data/postgresql.conf"
  
  sed -n '/^fsync/{=;p}' "${pfx}/data/postgresql.conf" && \
  sed -n '/^synchronous_commit/{=;p}' "${pfx}/data/postgresql.conf" && \
  sed -n '/^synchronous_standby_names/{=;p}' "${pfx}/data/postgresql.conf" && \
  sed -n '/^page_repair/{=;p}' "${pfx}/data/postgresql.conf"
  sed -n '/^log_min_messages/{=;p}' "${pfx}/data/postgresql.conf"
  sed -n '/^log_min_error_statement/{=;p}' "${pfx}/data/postgresql.conf"
  sed -n '/^log_min_duration_statement/{=;p}' "${pfx}/data/postgresql.conf"
  sed -n '/^log_min_duration_sample/{=;p}' "${pfx}/data/postgresql.conf"
cd -
```
```terminaloutput
...
Checking for brin indexes                                     warning

Your installation contains brin indexes.  These indexes have different
internal formats between your old and new clusters, so they must be
reindexed with the REINDEX command.  The file
    reindex_brin.sql
when executed by psql by the database superuser will recreate all invalid
indexes; until then, none of these indexes will be used.
...

Upgrade Complete
----------------

```

```bash
pfx=$(echo ~)/sandbox/ent && cd ${pfx}

./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile

cat > .pgsql << EOF
select version();

SELECT pg_relation_filepath('idx_readings_2025_11_brin');

SET enable_seqscan = off;

SELECT *
  FROM sensor_readings_2025_11
 WHERE recorded_at = '2025-11-18'
   AND device_id = 1;

UPDATE public.sensor_readings_2025_11
   SET device_id = 2
 WHERE device_id = 1
   AND recorded_at = '2025-11-18'
EOF

./bin/psql --pset=pager=off -d 'postgres' -f .pgsql
./bin/pg_ctl stop -D ${pfx}/data
cd -
```
```terminaloutput
psql:.pgsql:11: WARNING:  page verification failed, calculated checksum 29858 but expected 36222
psql:.pgsql:11: ERROR:  invalid page in block 0 of relation base/5/16411

Нормально отрабатывает правка:
https://git.postgrespro.ru/pgpro-dev/postgrespro/-/commit/e62f0cecaf1b59cfc8b225e9344615c6d8fe0478

convert_page(Form_pg_class rd_rel, Buffer buf, BlockNumber blkno,
			 bool rel_needs_wal)
{
	Page				page = BufferGetPage(buf);
	PageHeader			hdr = (PageHeader) page;
	uint16				checksum;
	XLogRecPtr			lsn;
	bool				need_xlog,
						logit,
						convert_success = true;

	/* Not during XLog replaying */
	Assert(rd_rel != NULL);

	/* Verify checksum */
	if (hdr->pd_checksum)
	{
		checksum = pg_checksum_page((char *) page, blkno);
		if (checksum != hdr->pd_checksum)
		{
			ereport(WARNING,
					(errcode(ERRCODE_INDEX_CORRUPTED),
					 errmsg("page verification failed, calculated checksum %u but expected %u",
							checksum, hdr->pd_checksum)));
			return false;
		}
	}
	
После, если запросить REINDEX INDEX "public"."idx_readings_2025_11_brin"; который повреждал, 
то бд подвисает в бесконечном ожидании когда закончится реиндекс 

	
```

#### Общие заметки

```bash
# Так в JB работает запуски скриптов в IDE и не закрываются вкладки при exit 1
(
set +x  # отключаем вывод команд
echo 'test exit'
test -d ~/sandbox && echo 'Ok' || exit 1
)


```

```bash
# не часть теста, доп. материал
ctl=-
#ctl=-

pfx=$(echo ~)/sandbox/ent && cd ${pfx}

  case $ctl in
    +) ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile ;;
    -) ./bin/pg_ctl stop -D ./data ;;
    *) echo 'Need +/-' ;;
  esac
```

#### Если включить на стд на хеше 1ea05030d072fe65d5854271d7b868ec695478aa некоторые настройки в postgresql.conf, то зависают простейшее DDL  

Включение настройки synchronous_standby_names = '*' на сервере не являющемся ведущим или ведомым блокирует DDL команды (замирают)


Воспроизведение с пояснением:
Согласно документации https://postgrespro.ru/docs/postgresql/current/runtime-config-replication
в описании параметра synchronous_standby_names = '*', указано: 

"Если имена синхронных ведомых серверов не определены, синхронная репликация не включается и фиксируемые транзакции не будут ждать репликации. Это поведение по умолчанию."

Нет описания случая, когда сервер не настроен на репликацию, ожидать ли такого же поведения, если такая настройка случайно указана, 
сейчас происходит ожидание в транзакции, которое отключается, если задать еще один доп параметр synchronous_commit = off, по умолчанию он on.

{noformat}
# Путь до локального репозитория pgpro
cd ~/pgpro

git fetch --all
git clean -dfxq
git reset --hard
git checkout origin/ent-18
#f10d838579b6beded54f9be295b6e1f7b3f3222b
#   --> commit date: 2025-12-17 19:55:57 +0300, author date: 2025-12-17 19:55:57 +0300
#   --> Marina Polyakova: Merge remote-tracking branch 'origin/2025-12-17-ent-18.1' into 2025-12-17-ent-18

# git checkout origin/std-18
# # 1ea05030d072fe65d5854271d7b868ec695478aa
# #   --> commit date: 2025-12-16 15:51:58 +0300, author date: 2025-12-16 15:51:58 +0300
# #   --> e.marchenko: [DOC][PGPRO-16302] Correct the old_password_max possible values description in create_profile.sgml

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

export pfx=$(pwd)/build

./configure --enable-debug --quiet --prefix=${pfx}
make -sj$(nproc) install-world-bin

cd ${pfx}
./bin/initdb -D ./data -k --no-locale

echo "Change options - postgresql.conf; $(date)"

# Заставляет мастер-сервер ждать подтверждения от всех доступных синхронных реплик перед фиксацией транзакции.
# https://www.postgresql.org/docs/18/runtime-config-replication.html#GUC-SYNCHRONOUS-STANDBY-NAMES
sed -i "s/^#\?synchronous_standby_names = .*$/synchronous_standby_names = '*'/" "${pfx}/data/postgresql.conf"

echo "Check options - postgresql.conf; $(date)" && \  
sed -n '/^synchronous_standby_names/{=;p}' "${pfx}/data/postgresql.conf"

./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile

cat > .pgsql << EOF
select version();
create table test (id int);  -- замираем в ожидании
select pg_backend_pid();
EOF

./bin/psql --pset=pager=off -d 'postgres' -f .pgsql
./bin/pg_ctl stop -D ./data

{noformat}


```bash
# Путь до локального репозитория pgpro
cd ~/pgpro

git fetch --all
git clean -dfxq
git reset --hard
 git checkout origin/ent-18
 #f10d838579b6beded54f9be295b6e1f7b3f3222b
 #   --> commit date: 2025-12-17 19:55:57 +0300, author date: 2025-12-17 19:55:57 +0300
 #   --> Marina Polyakova: Merge remote-tracking branch 'origin/2025-12-17-ent-18.1' into 2025-12-17-ent-18

# git checkout origin/std-18
# # 1ea05030d072fe65d5854271d7b868ec695478aa
# #   --> commit date: 2025-12-16 15:51:58 +0300, author date: 2025-12-16 15:51:58 +0300
# #   --> e.marchenko: [DOC][PGPRO-16302] Correct the old_password_max possible values description in create_profile.sgml

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

export pfx=$(pwd)/build

./configure --enable-debug --quiet --prefix=${pfx}
make -sj$(nproc) install-world-bin 

cd ${pfx}
./bin/initdb -D ./data -k --no-locale

  echo "Change options - postgresql.conf; $(date)"
  
  # Заставляет мастер-сервер ждать подтверждения от всех доступных синхронных реплик перед фиксацией транзакции.
  # https://www.postgresql.org/docs/18/runtime-config-replication.html#GUC-SYNCHRONOUS-STANDBY-NAMES
  sed -i "s/^#\?synchronous_standby_names = .*$/synchronous_standby_names = '*'/" "${pfx}/data/postgresql.conf"
#  sed -i "s/^#\?synchronous_commit = .*$/synchronous_commit = off/" "${pfx}/data/postgresql.conf"
  
  echo "Check options - postgresql.conf; $(date)"
  
  sed -n '/^synchronous_standby_names/{=;p}' "${pfx}/data/postgresql.conf"
  sed -n '/^synchronous_commit/{=;p}' "${pfx}/data/postgresql.conf"

./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile

cat > .pgsql << EOF
select version();
create table test (id int);  -- замираем в ожидании
select pg_backend_pid();
EOF

./bin/psql --pset=pager=off -d 'postgres' -f .pgsql
./bin/pg_ctl stop -D ./data
cd -
```


### page_repair_failure.patch


#### VALGRIND
```bash
cd ~/pgpro

export PG_TEST_EXTRA=wal_consistency_checking

git fetch --all
git clean -dfxq
git reset --hard
git checkout origin/PGPRO-16263-ent-18.1-2

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

# # Patch for hash: e91efe4ca0a1a19f28aa86a344a56f748b09c720
 PATCH=~/Downloads/page_repair_failure.patch
 git apply --check ${PATCH} \
   && (git apply  ${PATCH} && echo "[Ok] git apply patch: ${PATCH}") || echo "[No] git apply patch: ${PATCH}"

sleep 15

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -DUSE_INJECTION_POINTS -Og" \
  ./configure \
  --enable-debug --enable-tap-tests --enable-cassert --with-lz4 --with-libxml --with-openssl --with-icu --enable-injection-points --quiet --prefix=$(pwd)/build

make -sj$(nproc) world-bin

PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery

#PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress

echo "$(pwd)/ci_base/postmaster.log"
grep VALGRINDERROR ci_base/postmaster.log
```
```text
maxim@lnv-mmelnikov:~/git/postgrespro/src/test/recovery/tmp_check/log$ pwd
/home/maxim/git/postgrespro/src/test/recovery/tmp_check/log
maxim@lnv-mmelnikov:~/git/postgrespro/src/test/recovery/tmp_check/log$ ls -ln
total 28
-rw------- 1 1000 1000 9352 дек 18 10:31 018_page_repair_failure_master.log
-rw------- 1 1000 1000 4543 дек 18 10:31 018_page_repair_failure_standby.log
-rw-rw-r-- 1 1000 1000 6903 дек 18 10:31 regress_log_018_page_repair_failure
maxim@lnv-mmelnikov:~/git/postgrespro/src/test/recovery/tmp_check/log$
эти кадай если проблемы будут на том тесте что я кинул
```


### ASAN_OPTIONS

```bash
# Проверим падение от https://jira.postgrespro.ru/browse/PGPRO-16481
cd ~/pgpro

export PG_TEST_EXTRA=wal_consistency_checking

git fetch --all
git clean -dfxq
git reset --hard
git checkout origin/PGPRO-16263-ent-18.1-2

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

# # Patch for hash: e91efe4ca0a1a19f28aa86a344a56f748b09c720
 PATCH=~/Downloads/page_repair_failure.patch
 git apply --check ${PATCH} \
   && (git apply  ${PATCH} && echo "[Ok] git apply patch: ${PATCH}") || echo "[No] git apply patch: ${PATCH}"

sleep 15

export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0

# # C99 с GNU расширениями, без оптимизаций, все предупреждения
CC='/usr/bin/gcc-15' \
CFLAGS="-std=gnu17 -O0 -Wall" \
CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=nonnull-attribute -fstack-protector" \
LDFLAGS="-fsanitize=address -fsanitize=undefined -static-libasan"  \
  ./configure \
    --enable-debug --enable-tap-tests --enable-cassert --with-lz4 --with-libxml --with-openssl --with-icu --enable-injection-points --quiet --prefix=$(pwd)/build

make -sj$(nproc) install-world-bin

#./build/bin/initdb -D ./build/data -k --no-locale --data-checksums
./build/bin/initdb -D ./build/data -k --no-locale

./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile
    
make -s -C src/test/recovery check installcheck

./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile
cd -
```

```bash
coredumpctl list | grep 2025-12-18
```
```text
$ coredumpctl gdb 25629
(gdb) bt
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



































