## Common link.

[Подключение и работа с фермами](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249666465)

[Известные проблемы, мешающие прохождению тестов и регламент работы с ними](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=273856445)

[Ведение тестовой документации (Test Management)](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249683715)

## Task.

PGPRO-13880

Падает тест t/002_pg_upgrade.pl и t/027_stream_regress.pl:

[Jira](https://jira.postgrespro.ru/browse/PGPRO-13880),

[Branch](),
[Commit]()

История:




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

# git --no-pager branch -r --contains "$(git rev-parse HEAD)" 
# git --no-pager branch -r --contains 71863c536cde5bfd9c3932e86ea9e4528e927d95

count=5

base_url=$(do-git base-url);

echo; echo "$(date +%s).$(date +%9N)"; do-git base-url-show\
&&  for branch in '13880-ent-17'; 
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


## Build

### Commits

```bash
pgpro-git
  go-git
    cat > .commits << EOF
    
-- 13880-ent-17:

ok:https://git.postgrespro.ru/pgpro-dev/postgrespro/-/commit/536980c8d7a99fe155d51c80ad385504de9f775a
err:https://git.postgrespro.ru/pgpro-dev/postgrespro/-/commit/4a00bfe2b73be6fd5160da024511a0de1f6579d2

EOF
```

### Patches

```bash
pgpro-git
  go-git
    cat > .patches << EOF

prep:/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/vanilla/0001-Improve-prep_buildtree.patch
vlg:/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/valgrind/valgrind_ent-17.patch
upg:/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/tasks/pgpro-13400/t_002_pg_upgrade.patch
EOF
```

### Sockets

```bash
ss -xlp | grep .s.PGSQL.
```

```bash
ss -tulpn | grep :14886
```

### Postgres


```bash
# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;
 
   
do-git fetch checkout gitignore gitstatus branch patch patch2  \
        COMMIT='tst' NODE=13880-err \
        PORT=13880 \
        PATCH='prep' \
        PATCH2='upg' \
        CFLAGS='-std=gnu17' \
        CONFIGURE_PARAMS='--enable-pgpro-tune --enable-tap-tests --enable-debug --with-perl'

echo; echo "> $(id -un)"; echo;
```



```bash
# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;
       
do-git fetch checkout gitignore gitstatus branch patch patch2 add-node configure-node commit \
        COMMIT='ok' NODE=13880-ent-17-before \
        PORT=13880 \
        PATCH='prep' \
        PATCH2='upg' \
        CFLAGS='-std=gnu17' \
        CONFIGURE_PARAMS='--enable-tap-tests --enable-crash-info --with-libunwind'
 
# Base server and extensions       
do-node prefix stop delete all install contrib-all contrib-install

# Specific tests
do-make -C src/bin/pg_upgrade check PROVE_FLAGS='--timer'
do-make -C src/test/recovery check PROVE_FLAGS='--timer'

do-make world-bin install-world-bin

for i in $(seq 2);
do
  do-make -C src/bin/pg_upgrade installcheck PROVE_TESTS=t/002_pg_upgrade.pl
  
# PROVE_TESTS=t/002_pg_upgrade.pl make -s installcheck -C src/bin/pg_upgrade/
# &> /dev/null || { echo "commit bad"; exit 1; }
done

echo; echo "> $(id -un)"; echo;
```

```bash
# sudo dnf install libxslt-devel libxml2-devel readline-devel zlib-devel openssl-devel -y
# sudo dnf install libuuid-devel -y --with-ossp-uuid \
# sudo dnf install tcl-devel -y
```

```bash
pgpro-git; go-git; copy-mk; do-git os
```



```bash
# sudo dnf install lz4-devel
# --enable-thread-safety, --with-gnu-ld, --with-rsocket
 
```


### Create and enter to VM:

```bash
ssh tstfrm5

cd /pgpro/i.mikhaylovskiy/pg-tests

./testrun.py \
     --target altlinux-10 \
     --vm_prefix=jomikk \
     --vm_ram 8092 \
     --keep
     
vl | grep jomikk

vssh jomikk--altlinux-10-14584


./testrun.py \
   --target altlinux-10 \
   --product_name postgrespro \
   --product_version 17 \
   --product_edition ent \
   --product_milestone alpha \
   --test tests/test_clean_install.py \
   --export \
   --vm_prefix=jomikk \
   --vm_ram 8092 \
   --keep

$ vssh jomikk--altlinux-10-19875

# Вопрос: на образах нет нужного набора утилит, так задумано? 
# Ответ: что надо ставим сами для сборки коммита с правкой.

git --version || sudo apt-get install git -y
flex --version || sudo apt-get install flex -y
bison --version || sudo apt-get install bison -y

sudo apt-get update
sudo apt-get install pkg-config

# --without-zlib 
sudo apt-get install zlib -y
sudo apt-get install zlib-devel -y


# --without-readlinec
sudo apt-get install readline-devel -y
# On Debian/Ubuntu-based systems:
# sudo apt-get install libreadline-dev -y

# --without-icu
sudo apt-get install libicu -y
sudo apt-get install libicu-devel -y
# Debian/Ubuntu:
# sudo apt-get install libicu-dev

sudo apt-get install liblz4 -y
sudo apt-get install libuuid-devel -y

sudo apt-get install libxslt-devel libxml2-devel readline-devel zlib-devel openssl-devel -y

sudo apt-get install zstd -y

sudo apt-get install libzstd-devel -y
sudo apt-get install libunwind-devel -y
sudo apt-get install libbacktrace-devel -y

sudo apt-get install perl-CPAN -y

sudo cpan IO::Pty

sudo cpan IPC::Run 

sudo cpan CPAN::Meta 
sudo cpan CPAN::Meta::Requirements

sudo cpan Module::Metadata

sudo cpan Test::More

sudo apt-get install perl-threads
sudo perl -MCPAN -e 'install threads'

sudo perl -MCPAN -e "install bignum" 
# sudo apt-get install perl-bigint -y 

# Copy data from VM to tstfrm<Number>
scp test@192.168.122.191:/home/test/pgpro/postgrespro/out-* .

# Copy data from tstfrm<Number> to laptop
scp tstfrm5:/pgpro/i.mikhaylovskiy/pg-tests/out-* ${PPG_NOTES}/upload/

cp ~/out-cc* /home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/upload
```

Clone source code from repo gitlab:
```
# по учетным данным как от jira до перехода на FreeIPA
cd && (test -d pgpro || mkdir pgpro) && cd pgpro && git clone https://git.postgrespro.ru/pgpro-dev/postgrespro.git

cd && cd pgpro/postgrespro/ && git checkout -B build 4a00bfe2b73be6fd5160da024511a0de1f6579d2
cd && cd pgpro/postgrespro/ && git checkout -B build 536980c8d7a99fe155d51c80ad385504de9f775a
```

```bash
# Reproducing the error according to the description

# ssh tstfrm5
# cd /pgpro/i.mikhaylovskiy/pg-tests

# vssh jomikk--altlinux-10-14584
# cd && cd pgpro/postgrespro/ 
# git rev-parse HEAD

pgpro-git; go-git; git rev-parse HEAD;
# Если убрать эти флаги ошибки нет
# export BITCODE_CFLAGS=

for flag in 0 1; do
  echo "flag: ${flag}"
  
  # Наличие переменной изменяет порядок сборки пакетов: make world-bin -j4 > ../out-cc-${flag}.txt
  if test $flag -eq 1; 
     then export BITCODE_CFLAGS=
  fi;
  
  rm -rf build && mkdir build && cd build
  # --enable-pgpro-tune 
  # flag: 0 т.е. пукуьунная не экспортиться BITCODE_CFLAGS и не задан --enable-debug - ошибка
  ../configure --prefix=/tmp/ent-17-13880 --enable-tap-tests --with-perl > ../out-conf-${flag}.txt
  echo "configure: ok"
  
  make world-bin -j4 > ../out-cc-${flag}.txt
  make install-world-bin -s
  echo "world-bin, install-world-bi: ok"  
  
  PROVE_TESTS=t/002_pg_upgrade.pl make -s installcheck -C src/bin/pg_upgrade/
  echo "installcheck: ok"  
  
  diff -U3 ../src/test/regress/expected/temp.out src/bin/pg_upgrade/tmp_check/results/temp.out
  cd ..
done;

ls -la out-*

diff -U3 out-cc-err.txt out-cc-ok.txt

```

```bash
# Reproducing the error according to the description
# err
cd && cd pgpro/postgrespro/ && git checkout -B build 4a00bfe2b73be6fd5160da024511a0de1f6579d2
# ok
cd && cd pgpro/postgrespro/ && git checkout -B build 536980c8d7a99fe155d51c80ad385504de9f775a

# ssh tstfrm5
# cd /pgpro/i.mikhaylovskiy/pg-tests

# vssh jomikk--altlinux-10-14584
# cd && cd pgpro/postgrespro/ 
# git rev-parse HEAD

rm -rf build && mkdir build && cd build
../configure --prefix=/tmp/ent-17-13880 --enable-debug --enable-tap-tests --with-perl --quiet
make -s world-bin -j4
make -s install-world-bin 
make -s installcheck -C src/bin/pg_upgrade/ PROVE_TESTS=t/002_pg_upgrade.pl


for i in $(seq 100);do
  echo; echo; echo "-- ${i}"; echo '------------------------------------------------------------------------------'
  make -s installcheck -C src/bin/pg_upgrade/ PROVE_TESTS=t/002_pg_upgrade.pl
  diff -U3 ../src/test/regress/expected/temp.out src/bin/pg_upgrade/tmp_check/results/temp.out
done;
```

### Tunnel to VM on farm.

On tstfrm<Number> add ssh-tunnel:
```
ssh -Nf -L 0.0.0.0:25069:127.0.0.1:22 test@192.168.122.191
```

Close ssh-tunnel:
```
$ ps aux | grep [2]5069
tester    637303  0.0  0.0  14184  3544 ?        Ss   23:12   0:00 ssh -Nf -L 0.0.0.0:25069:127.0.0.1:5432 test@192.168.122.155

$ kill -9 637303
```

On laptop connect by ssh:
```
ssh -p 25069 test@tstfrm5.l.postgrespro.ru
```
Аутоидентификация по парлю без ключа: (User, Pass) = (test,TestPass1),
**tstfrm5.l.postgrespro.ru** - общедоступное имя сервера фермы на которой создали туннель.



```text
-- Check temporary indexes too. Add some tuples not flushed to disk
INSERT INTO test (x) (SELECT x FROM generate_series(44001,44002) AS x);
CREATE INDEX idx1 ON test(x);
SET enable_seqscan = 'off';
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT * FROM test WHERE x > 44000;
                           QUERY PLAN
-----------------------------------------------------------------
 Gather (actual rows=2 loops=1)
   Workers Planned: 1
   Workers Launched: 1
   ->  Parallel Bitmap Heap Scan on test (actual rows=1 loops=2)
         Recheck Cond: (x > 44000)
         ->  Bitmap Index Scan on idx1 (actual rows=2 loops=1)
               Index Cond: (x > 44000)
почему результат то (7 rows) то  (8 rows)
Проблема в недетерминированном поведении параллельного выполнения. Вот почему количество строк меняется:

Причина нестабильности
1. Параллельные workers
sql
Workers Planned: 1
Workers Launched: 1  -- Запускается 1 дополнительный worker
Главный процесс + 1 worker = 2 процесса обрабатывают данные

Распределение строк между процессами не гарантировано

2. Bitmap Heap Scan
sql
->  Parallel Bitmap Heap Scan on test (actual rows=1 loops=2)
Каждый процесс получает: actual rows=1

Но иногда распределение может быть 2+0 или 1+1

Решения
Вариант 1: Отключить параллельное выполнение
sql
SET max_parallel_workers_per_gather = 0;

EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT * FROM test WHERE x > 44000;
Вариант 2: Использовать детерминированный план
sql
SET enable_bitmapscan = off;

EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT * FROM test WHERE x > 44000;
Вариант 3: Увеличить данные для стабильности
sql
INSERT INTO test (x) (SELECT x FROM generate_series(44001,44100) AS x);

EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT * FROM test WHERE x > 44000;
Вариант 4: Использовать Index Only Scan
sql
-- Если x - единственный столбец в SELECT
CREATE INDEX idx1_covering ON test(x) INCLUDE (x);
VACUUM ANALYZE test;

EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT x FROM test WHERE x > 44000;
Почему именно 7 или 8 строк?
В выводе EXPLAIN ANALYZE:

7 строк: когда оба процесса возвращают по 1 строке в своих частях

8 строк: когда один процесс захватывает обе строки

Стабильная версия запроса
sql
-- Детерминированный вариант
SET max_parallel_workers_per_gather = 0;
SET enable_bitmapscan = off;

EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT * FROM test WHERE x > 44000;
Это нормальное поведение PostgreSQL при параллельной обработке небольших объемов данных.


такой тест верен если его цель проверить
Check temporary indexes too. Add some tuples not flushed to disk
Нет, этот тест не совсем корректен для проверки временных индексов с незаписанными на диск данными.

Проблемы текущего теста
1. Не проверяет незаписанные данные
sql
INSERT INTO test (x) (SELECT x FROM generate_series(44001,44002) AS x);
CREATE INDEX idx1 ON test(x);
Данные могут быть уже записаны на диск (зависит от настроек autovacuum, WAL)

Не гарантирует "unflushed tuples"

2. Параллельное выполнение маскирует цель
Bitmap Heap Scan с workers - избыточно для проверки

Вариативность результатов мешает детерминизму теста

Корректный тест для временных индексов
Вариант 1: Явное управление транзакцией
sql
BEGIN;

-- Данные в памяти, не записаны на диск
INSERT INTO test (x) VALUES (44001), (44002);

-- Индекс строится на незаписанных данных
CREATE INDEX idx1_temp ON test(x);

-- Проверка работы индекса на "грязных" данных
SET enable_seqscan = off;
EXPLAIN (COSTS OFF, ANALYZE, TIMING OFF, SUMMARY OFF)
SELECT * FROM test WHERE x > 44000;

ROLLBACK;  -- Откат, данные не фиксируются на диск
Вариант 2: С принудительной задержкой записи
sql
-- Увеличиваем checkpoint_timeout для задержки записи
ALTER SYSTEM SET checkpoint_timeout = '30min';
SELECT pg_reload_conf();

-- Вставляем данные
INSERT INTO test (x) VALUES (44001), (44002);

-- Строим индекс до checkpoint
CREATE INDEX idx1_unflushed ON test(x);

-- Проверяем
SET enable_seqscan = off;
EXPLAIN (COSTS OFF, ANALYZE, TIMING OFF, SUMMARY OFF) 
SELECT * FROM test WHERE x > 44000;
Вариант 3: С использованием UNLOGGED таблицы
sql
CREATE UNLOGGED TABLE test_unlogged (x int);
INSERT INTO test_unlogged (x) VALUES (44001), (44002);

-- Индекс на незаписанных данных UNLOGGED таблицы
CREATE INDEX idx1_unlogged ON test_unlogged(x);

SET enable_seqscan = off;
EXPLAIN (COSTS OFF, ANALYZE, TIMING OFF, SUMMARY OFF)
SELECT * FROM test_unlogged WHERE x > 44000;
Идеальный тест для проверки
sql
-- Начало теста
BEGIN;

-- 1. Вставляем данные (только в память)
INSERT INTO test (x) 
SELECT generate_series(44001, 44100);

-- 2. Создаем индекс на незаписанных данных
CREATE INDEX CONCURRENTLY idx1_unflushed ON test(x);

-- 3. Проверяем работу индекса
SET max_parallel_workers_per_gather = 0;  -- Для детерминизма
SET enable_seqscan = off;

EXPLAIN (COSTS OFF, ANALYZE, TIMING OFF, SUMMARY OFF)
SELECT count(*) FROM test WHERE x > 44000;

-- 4. Должно быть 100 строк
SELECT count(*) = 100 AS test_passed 
FROM test WHERE x > 44000;

ROLLBACK;
Критерии правильного теста
✅ Данные в памяти - большая вставка в транзакции
✅ Индекс на "грязных" страницах - создание до checkpoint
✅ Детерминированное выполнение - без параллелизма
✅ Проверка результата - точное количество строк
✅ Очистка - откат или UNLOGGED таблица

Ваш текущий тест больше проверяет параллельное выполнение, чем работу с незаписанными данными.

а такой тест хорош:
SET max_parallel_workers_per_gather = 1;
SET write_page_cost = 0;
SET parallel_setup_cost = 0;
SET parallel_tuple_cost = 0;
SET min_parallel_table_scan_size = 0;
SET min_parallel_index_scan_size = 0;
SET debug_parallel_query = 'on';

CREATE TEMP TABLE test WITH (autovacuum_enabled=off)
AS SELECT generate_series(0, 44000)::int AS x;

-- Temp buffers will not be seen without flushing dirty buffers
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF) SELECT COUNT(*) FROM test;
SELECT COUNT(*) FROM test;

-- Check temporary indexes too. Add some tuples not flushed to disk
INSERT INTO test (x) (SELECT x FROM generate_series(44001,44002) AS x);
CREATE INDEX idx1 ON test(x);
SET enable_seqscan = 'off';
EXPLAIN (COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT * FROM test WHERE x > 44000;
Тест имеет хорошую основу, но есть несколько проблем для проверки именно "tuples not flushed to disk":

Что хорошо в этом тесте:
✅ TEMP TABLE - данные в временных буферах
✅ autovacuum_enabled=off - исключает фоновую запись
✅ Настройки параллелизма - детерминированное выполнение
✅ Большой объем данных - 44000 строк для работы в памяти

Критические проблемы:
1. EXPLAIN без ANALYZE не проверяет реальное выполнение
sql
EXPLAIN (COSTS OFF, TIMING OFF, SUMMARY OFF)  -- ❌ Без ANALYZE!
SELECT * FROM test WHERE x > 44000;
Не показывает actual rows и реальное поведение индекса.

2. Не проверяется именно "unflushed" состояние
Нет гарантии, что данные не записались на диск.

Улучшенная версия теста:
sql
-- Настройки для детерминированного выполнения
SET max_parallel_workers_per_gather = 0;  -- Полностью отключаем параллелизм
SET enable_seqscan = off;

-- Временная таблица с отключенным autovacuum
CREATE TEMP TABLE test WITH (autovacuum_enabled = off, parallel_workers = 1) 
AS SELECT generate_series(0, 44000)::int AS x;

-- Принудительно держим данные в памяти
CHECKPOINT;

-- 1. Проверяем исходное состояние
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF) 
SELECT COUNT(*) FROM test;

-- 2. Добавляем данные и сразу создаем индекс (должно быть в памяти)
BEGIN;
INSERT INTO test (x) SELECT generate_series(44001, 44002);
CREATE INDEX idx1 ON test(x);

-- 3. Проверяем работу индекса на незаписанных данных
EXPLAIN (ANALYZE, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT * FROM test WHERE x > 44000;

-- 4. Проверяем точное количество строк
SELECT COUNT(*) = 2 AS test_passed 
FROM test WHERE x > 44000;

ROLLBACK;  -- Откатываем, чтобы данные точно не записались
Альтернативный вариант с явной проверкой:
sql
-- Более строгий тест
CREATE TEMP TABLE test (x int) WITH (autovacuum_enabled = off);

-- Наполняем данными
INSERT INTO test SELECT generate_series(1, 100000);

-- Принудительно очищаем буферы для чистоты эксперимента
SELECT pg_backend_pid() AS pid \gset
SELECT pg_drop_replication_slot('test_slot');  -- Если есть
CHECKPOINT;

BEGIN;
-- Новые данные, которые точно в памяти
INSERT INTO test VALUES (100001), (100002);

-- Индекс на "грязных" страницах  
CREATE INDEX idx_temp ON test(x);

-- Должен использовать индекс и найти 2 строки
EXPLAIN (ANALYZE, BUFFERS, COSTS OFF, TIMING OFF, SUMMARY OFF)
SELECT * FROM test WHERE x > 100000;

-- Проверяем результат
SELECT 
    COUNT(*) = 2 AS correct_row_count,
    COUNT(*) AS actual_count
FROM test WHERE x > 100000;

ROLLBACK;
Ключевые улучшения:
BEGIN/ROLLBACK - гарантирует незаписанные данные

EXPLAIN (ANALYZE) - показывает реальное выполнение

BUFFERS option - можно увидеть чтение из буферов

Явная проверка результата - COUNT(*) = 2

Полное отключение параллелизма - max_parallel_workers_per_gather = 0

Ваш тест хорош как основа, но добавление транзакции и ANALYZE сделает его надежным для проверки временных индексов.
```