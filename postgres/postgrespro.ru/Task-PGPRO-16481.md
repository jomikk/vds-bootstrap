

```bash
cd ~/pgpro

git fetch --all
git clean -dfxq
git reset --hard
git checkout origin/16481-ent-master

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" \
  ./configure --enable-debug --enable-tap-tests --with-liburing --quiet --prefix=$(pwd)/build

make -sj$(nproc) install-world-bin

#./build/bin/initdb -D ./build/data -k --no-locale --data-checksums
./build/bin/initdb -D ./build/data -k --no-locale

valgrind \
  --leak-check=no --read-var-info=yes --time-stamp=yes \
  --track-origins=yes --trace-children=yes \
  --log-file=./build/data/postgresql-valgrind.logfile \
  --gen-suppressions=all --suppressions=./src/tools/valgrind.supp \
    ./build/bin/pg_ctl start -D ./build/data -l ./build/data/postgresql.logfile
  
cat > .pgsql << EOF
select version();
EOF

valgrind \
  --leak-check=no --read-var-info=yes --time-stamp=yes \
  --track-origins=yes --trace-children=yes \
  --log-file=./build/data/postgresql-valgrind.logfile \
  --gen-suppressions=all --suppressions=./src/tools/valgrind.supp \
   ./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql  
  
cat > .pgsql << EOF
create temp table test as select generate_series(0,1500500)::text;

ALTER TABLE test SET (parallel_workers = 0);

create index test_idx on test (generate_series);

create temp table test2 (id serial, t text);

insert into test2 (t)
select 1 from test;

delete from test;

update test2
  set t = 'test text 2'
 where id > 40000; 

delete from test2 where id > 4;

select * from test;
select * from test2;
EOF


valgrind \
  --leak-check=no --read-var-info=yes --time-stamp=yes \
  --track-origins=yes --trace-children=yes \
  --log-file=./build/data/postgresql-valgrind.logfile \
  --gen-suppressions=all --suppressions=./src/tools/valgrind.supp \
   ./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql
     
  ./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile

grep VALGRINDERROR ./build/data/postgresql-valgrind.logfile
cd -
```

### ASAN_OPTIONS

```bash
export QA_UTILS=~/Development/Repo/git.postgrespro.ru/qa/utils/

cd ${QA_UTILS}

cat > extra.conf << EOF
fsync = off
client_min_messages = log
log_min_messages = notice
log_min_error_statement = log
log_connections = on
log_disconnections = on
log_line_prefix = '%m|%u|%d|%c|'
log_statement = 'all'
log_autovacuum_min_duration = 0
EOF

```



```bash
# Проверим падение от https://jira.postgrespro.ru/browse/PGPRO-16481
cd ~/pgpro

git fetch --all
git clean -dfxq
git reset --hard
git checkout origin/16481-ent-master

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

make -sj$(nproc) world-bin

# Наличие обязательно, выяснить почему.
make -s -k check

#./build/bin/initdb -D ./build/data -k --no-locale --data-checksums
#./build/bin/initdb -D ./build/data -k --no-locale
#
#./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile
#  
#cat > .pgsql << EOF
#select version();
#EOF
#
#./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql  
#  
#cat > .pgsql << EOF
#create temp table test as select generate_series(0,500500)::text;
#ALTER TABLE test SET (parallel_workers = 0);
#create index test_idx on test (generate_series);
#EOF
#
#./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql
#
#make -s check installcheck
#make -s -C src/test/regress check installcheck
#make -s -C src/test/recovery check installcheck
#     
#./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile

export QA_UTILS=~/Development/Repo/git.postgrespro.ru/qa/utils/
chmod a+x ${QA_UTILS}/combinator.py

    for i in $(seq 100); do
      IDATE=$(date +"%Y%m%d_%H%M%S_%3N")
           
      echo -e "\033[31mIteration ${i}\033[0m";
      echo "date: ${IDATE}"
    
      COMB_DIR=${QA_UTILS}/16481-ent-master/comb_${IDATE} && mkdir -p ${COMB_DIR}
              
      NO_TEMP_INSTALL=1 \
      TEMP_CONFIG=${QA_UTILS}/extra.conf \
      EXTRA_REGRESS_OPTS="--launcher=${QA_UTILS}/combinator.py" \
      COMBINATOR_HISTORY_DIR=${COMB_DIR} \
      make check > ${QA_UTILS}/check_${IDATE}.log 2>&1;
      
      echo "combinator + make check"
     
      sleep 3;
    
#      if coredumpctl --no-pager --since=2025-11-11 | grep -E "$(seq -s ':|' 9 23):" || grep '\(: runtime error:\|AddressSanitizer\)' -r src/test/regress/log/; 
#      then
#        echo "FAIL"; break;
#      fi;
    done;


cd -

```


```bash
coredumpctl list | grep 2025-12-18
```
```text
$ coredumpctl gdb 25629
(gdb) bt
```



### Посмотреть 16485
```bash
# Путь до локального репозитория pgpro
cd ~/pgpro

export PG_TEST_EXTRA=wal_consistency_checking

git fetch --all
git clean -dfxq
git reset --hard

# git checkout origin/13962-ent-master
# # 8756e5faeb4d50daa38ae5883095d947b0828281
# #   --> commit date: 2025-12-16 20:15:01 +0300, author date: 2025-12-16 20:10:53 +0300
# #   --> Marina Polyakova: [PGPRO-13962] EXPLAIN: Always use two fractional digits for row counts.

git checkout origin/ent-master
# 55f65231979b4a039d2ba69cefa28848a9bd8688
#   --> commit date: 2025-12-18 12:43:44 +0300, author date: 2025-12-18 12:43:44 +0300
#   --> a.gubareva: [DOC][PGPRO-16523]Remove info about pulling up EXISTS subqueries

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" \
  ./configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/build

make -sj$(nproc) world-bin

make -s -C src/test/recovery check PROVE_TESTS="t/027_stream_regress.pl"
```

```text
Ключ -Wextra в GCC включает дополнительные предупреждения (warnings), которые не включены в -Wall. 
Это один из наиболее полезных флагов для повышения качества кода.
много предупреждений на ПГ
как и на ключе -pedantic предупреждает о нарушениях стандарта
```









