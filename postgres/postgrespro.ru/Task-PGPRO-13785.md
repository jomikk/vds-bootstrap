
## Common link.

[Подключение и работа с фермами](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249666465)

[Известные проблемы, мешающие прохождению тестов и регламент работы с ними](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=273856445)

[Ведение тестовой документации (Test Management)](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249683715)

## Task.

Секционирование по ссылке (PARTITION BY REFERENCE):

[Jira](https://jira.postgrespro.ru/browse/PGPRO-13785)

История: 
декабрь 2023 - https://jira.postgrespro.ru/browse/IDEA-97
> "Заказчик - Московское метро"
>
> "Вопрос такой, планируется ли сделать для секционированных таблиц автоматическое создание секций, INTERVAL. 
> Вы же в pg_pathman это 100 лет назад сделали, странно, что в Postgres Pro Enterprise этого нет для internal-секционирования"

январь 2024 - https://jira.postgrespro.ru/browse/IDEA-29
>  референсное секционирование есть в планах на ресерч и реализацию:
> https://jira.postgrespro.ru/browse/PGPRO-8305
> https://jira.postgrespro.ru/browse/SHRDM-1284
> 

В рамках обсуждения референсного партиционирования/шардирования для Шардмана (SHRDM-1284) 
появилась идея сначала поисследовать и попробовать сделать прототип этой фичи для Enterprise. 
Обсудили с Федор Сигаев, что этим лучше заняться кому-то, кто у нас лучше других разбирается в секционировании. 
Задача несрочная, но стоит запланировать на обозримое будущее.

Реализация прототипа референсного партиционирования лабораторией - 30 авг 2024


[Description](https://git.postgrespro.ru/pgpro-dev/postgrespro/-/blob/13785-ent-master/src/backend/partitioning/partition_by_reference.md)

[Мотивировка от PPGLAB](https://confluence.postgrespro.ru/display/PPGLAB/PARTITION+BY+REFERENCE)

Ссылочное секционирование является весьма привлекательной опцией в тех случаях, 
когда необходимо организовать поддержку секционирования таблиц, 
связанных отношением parent-child (в частности, для обеспечения partition-wise joins).

Вот что видимо хотели получить:

Партиционированное объединение в Oracle (Partition Wise Join) по-русски
Партиционированное объединение (Partition Wise Join) в Oracle - это стратегия оптимизации запросов, 
которая использует структуру секционированных таблиц для ускорения операций объединения (JOIN). 
Она основана на том, что если таблицы, участвующие в объединении, секционированы по одному и тому же ключу, 
то Oracle может выполнять объединение на уровне разделов, что значительно сокращает объем данных, 
обрабатываемых при объединении. 
В чем суть?
Вместо того, чтобы объединять все строки из двух больших таблиц, 
Oracle может объединить соответствующие разделы этих таблиц. 
Это возможно, если обе таблицы секционированы по одному и тому же столбцу (или набору столбцов), 
и условие объединения использует этот столбец.


[Branch](https://git.postgrespro.ru/pgpro-dev/postgrespro/-/tree/13785-ent-master)

[Pipelines](https://git.postgrespro.ru/pgpro-dev/postgrespro/-/pipelines?page=1&scope=all&ref=13785-ent-master)

По задаче написан Tap тест: src/bin/pg_dump/t/030_part_by_ref_dump.pl

Регрессионный тест: src/test/regress/sql/partition_by_reference.sql, проверяемый при make installcheck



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

count=10

base_url=$(do-git base-url);

echo; do-git base-url-show\
&&  for branch in '13785-ent-master'; 
    do
        echo;
        echo '--------------------------------------------------------------------------------'; 
        echo "Branch: ${branch}" 
        echo '>'
        git --no-pager log origin/${branch} -n ${count} \
            --pretty=format:"%H %ad %n   --> %an: %s%n   --> ${base_url}%H%n" \
            --date=iso 
    done \
&&  echo; date; echo "> $(id -un)"; echo;
```

## Build

### Commits

```bash
pgpro-git
  go-git
    cat > .commits << EOF
    
-- 13785-ent-master:

1:https://git.postgrespro.ru/pgpro-dev/postgrespro/-/commit/b11a81cb03926e2aabc1c9ded442729d27635850

EOF
```

### Patches 

```bash
pgpro-git
  go-git
    cat > .patches << EOF
/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/vanilla/0001-Improve-prep_buildtree.patch
/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/valgrind/valgrind_ent-17.patch
/home/jomikk/Downloads/valgrind-ent-17.patch
EOF
```

### Postgres

```bash
# Create node

pgpro-git; go-git; copy-mk
       
up-node COMMIT=1 NODE=13785-ent-master PORT=13785 \
        PATCH=1 \
        CFLAGS='-std=gnu17' \
        CONFIGURE_PARAMS='--enable-tap-tests --enable-crash-info --with-libunwind'

# Base server         
do-node prefix stop delete all check install
# Extensions of server
do-make -C contrib all check install
# Launch
do-node init start status installcheck PGUSER=test

echo '> jomik'
```


```bash
# Valgrind

pgpro-git; go-git; copy-mk; 

go-node COMMIT=1 NODE=13785-ent-master; 

do-node prefix patch PATCH=3

# -std=c99, 
do-git pwd-node commit configure-node \
        PORT=13785 \
        CFLAGS='-std=gnu17' \
        CPPFLAGS_='-DUSE_VALGRIND -Og' \
        CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-cassert --with-icu --enable-crash-info --with-libunwind'

# Base server         
do-node prefix stop delete all check install USE_VALGRIND=1
# Extensions of server
do-make -C contrib all check install USE_VALGRIND=1

#do-node init start status installcheck PGUSER=test

echo '> jomik'
```


### Environment

Некоторык ключи для **testrun.py**:

```

  --keep                what to do with env after testing
  --export              export results
  --clean               clean resources before run
  
  --test tests/stub_test.py  - тест заглушка, ничего не делает.

  --branch BRANCH       specify product branch for package 
                        вариант, начитывает из http://localrepo.l.postgrespro.ru/branches/dev/src/
```

В случае установок релизов, например по приведенной команде, 
вопросы: откуда берет сборки или собирает? Как найти точку в git установленного продукта?
```
./testrun.py \
   --target altlinux-11 \
   --product_name postgrespro \
   --product_version 17 \
   --product_edition ent \
   --product_milestone alpha \
   --test tests/test_clean_install.py \
   --export \
   --vm_prefix=jomikk \
   --vm_ram 8092 \
   --keep
```

#### По релизу

Установим релизную ветку и проверим что там доработанной функциональности нет.

```
$ ssh tstfrm5
$ cd /pgpro/i.mikhaylovskiy/pg-tests

$ ./testrun.py \
   --target altlinux-11 \
   --product_name postgrespro \
   --product_version 17 \
   --product_edition ent \
   --product_milestone alpha \
   --test tests/test_clean_install.py \
   --export \
   --vm_prefix=jomikk \
   --vm_ram 8092 \
   --keep

$ vssh jomikk--altlinux-11-11790
Warning: Permanently added '192.168.122.43' (ED25519) to the list of known hosts.
Last login: Mon Jul 28 15:12:57 2025 from 192.168.122.1

$ sudo apt-get install tmux

$ cd / && sudo find -name "pg_ctl"
./opt/pgpro/ent-17/bin/pg_ctl
./usr/bin/pg_ctl

$ whereis pg_ctl
pg_ctl: /usr/bin/pg_ctl /usr/share/man/man1/pg_ctl.1.gz

$ cd && mkdir -p pgpro/ent-17/data

$ cd /usr/bin/ 

$ (test -f .pgpass || touch .pgpass) && vi .pgpass
<add pass 123456>

$ ./initdb -D /home/test/pgpro/ent-17/data --pwfile=".pgpass"
<...>
Success. You can now start the database server using:

    /opt/pgpro/ent-17/bin/pg_ctl -D /home/test/pgpro/ent-17/data -l logfile start

$ ./pg_ctl -D /home/test/pgpro/ent-17/data -l /home/test/pgpro/ent-17/data/logfile start
waiting for server to start.... done
server started

$ ./pg_ctl -D /home/test/pgpro/ent-17/data  stop
waiting for server to shut down.... done
server stopped

$ psql -U test -d postgres
psql (17.5)
Type "help" for help.

postgres=# select version();
                                                              version                                                               
------------------------------------------------------------------------------------------------------------------------------------
 PostgreSQL 17.5 on x86_64-alt-linux-gnu, compiled by x86_64-alt-linux-gcc (GCC) 13.2.1 20240128 (ALT Sisyphus 13.2.1-alt3), 64-bit
(1 row)

postgres=# 
postgres=# 
CREATE TABLE parent_table (
  parent_table_col serial, 
  other_col        text,
  CONSTRAINT parent_table_pk PRIMARY KEY (parent_table_col)
) PARTITION BY RANGE (parent_table_col);
CREATE TABLE

postgres=# 
CREATE TABLE child_table (
  child_table_col  serial, 
  other_col        text,
  other_col2       text,
  CONSTRAINT child_table_fk FOREIGN KEY (child_table_col) REFERENCES parent_table (parent_table_col)
) PARTITION BY REFERENCE (child_table_fk);
ERROR:  unrecognized partitioning strategy "reference"
postgres=# 
```

По ```ERROR:  unrecognized partitioning strategy "reference"``` понимаем правки в этом релизе нет. 


#### Собираем по коммиту из ветки (make check, make installcheck).

Create and enter to VM:
```
$ ssh tstfrm5
$ cd /pgpro/i.mikhaylovskiy/pg-tests

$ ./testrun.py \
     --target altlinux-11 \
     --vm_prefix=jomikk \
     --vm_ram 8092 \
     --keep

$ vssh jomikk--altlinux-11-20639
Warning: Permanently added '192.168.122.155' (ED25519) to the list of known hosts.
Last login: Tue Jul 29 13:27:48 2025 from 192.168.122.1
```

Install utilits and libs for build the pgpro:
```
$ sudo apt-get install tmux -y

$ tmux new -s jomikk

Вопрос: на образах нет нужного набора утилит, так задумано? Ответ: что надо ставим сами для сборки коммита с правкой.

$ git --version || sudo apt-get install git -y
$ flex --version || sudo apt-get install flex -y
$ bison --version || sudo apt-get install bison -y

sudo apt-get update
sudo apt-get install pkg-config

--without-zlib
$ sudo apt-get install zlib -y
$ sudo apt-get install zlib-devel -y
не проходит zlib --version 

--without-readlinec
$ sudo apt-get install readline-devel -y
On Debian/Ubuntu-based systems:
sudo apt-get install libreadline-dev -y

--without-icu
sudo apt-get install libicu -y
sudo apt-get install libicu-devel -y
Debian/Ubuntu:
sudo apt-get install libicu-dev
```

Clone source code from repo gitlab:
```
$ cd && (test -d pgpro || mkdir pgpro) && cd pgpro

по учетным данным как от jira до перехода на FreeIPA
$ git clone https://git.postgrespro.ru/pgpro-dev/postgrespro.git

$ cd && cd pgpro/postgrespro/

$ git checkout -B 13785-ent-mastere 46fd23412a9a808d56f72271288adf63cd4d4e69
```

Build, install, check:
```
$ cd && (test -d pgpro/deploy || mkdir pgpro/deploy) && cd pgpro/deploy && pwd
home/test/pgpro/deploy

$ cd && (test -d pgpro/postgrespro/build || mkdir pgpro/postgrespro/build) && cd pgpro/postgrespro/build

$ make clean

$ ./../configure --prefix=/home/test/pgpro/deploy

$ make

$ make check
<stdout process>
# All 241 tests passed.

Note: C ключамии конфигурации --without-readline --without-zlib --without-icu не проходил make check

$ make install

$ cd && cd pgpro/deploy/bin

$ (test -f .pgpass || touch .pgpass) && vi .pgpass
123456

$ ./initdb -D /home/test/pgpro/data --username='test' --pwfile=".pgpass"

Note: Если делать initdb с параметрами так --auth=md5, а в конфиге pg_hba.conf не совпадает, то будет ошибка, лучше опустить. 

$ ./pg_ctl -D /home/test/pgpro/data -l logfile start
waiting for server to start.... done
server started

$ ./pg_ctl -D /home/test/pgpro/data status
$ ./pg_ctl -D /home/test/pgpro/data stop

$  ./psql -U test -d postgres
psql (18devel)
Type "help" for help.

postgres=# select version();
                                             version                                              
--------------------------------------------------------------------------------------------------
 PostgreSQL 17.5 on x86_64-pc-linux-gnu, compiled by gcc (Ubuntu 14.2.0-19ubuntu2) 14.2.0, 64-bit
(1 row)

postgres=# 
CREATE TABLE parent_table (
  parent_table_col serial, 
  other_col        text,
  CONSTRAINT parent_table_pk PRIMARY KEY (parent_table_col)
) PARTITION BY RANGE (parent_table_col);
CREATE TABLE

postgres=# 
CREATE TABLE child_table (
  child_table_col  serial, 
  other_col        text,
  other_col2       text,
  CONSTRAINT child_table_fk FOREIGN KEY (child_table_col) REFERENCES parent_table (parent_table_col)
) PARTITION BY REFERENCE (child_table_fk);
CREATE TABLE

postgres=# \q

для этого теста нужен запущенный сервер
$ make installcheck
<stdout process>
# All 241 tests passed.
make[1]: Leaving directory '/home/test/pgpro/postgrespro/build/src/test/regress'

Note: Так как удалось сделать ```CREATE TABLE child_table ... PARTITION BY REFERENC ...``` собрали с нужной функциональностью. 
```

Build, install, check of contrib (it is extended basic version pgpro):
```
$ cd && cd pgpro/postgrespro/build

$ make -j8 -C contrib

$ make install -C contrib 

$ cd && cd pgpro/deploy/bin

$ ./pg_ctl -D /home/test/pgpro/data restart

```

Для взаимодействия с ВМ, на ферме создаем туннель:
```
$ netstat -taln | grep [2]5069

$ ssh -Nf -L 0.0.0.0:25069:127.0.0.1:22 test@192.168.122.155

$ ssh -Nf -L 0.0.0.0:25068:127.0.0.1:22 test@192.168.122.43

```

Пароль от VM на ферме: test, TestPass1

На рабочем ноуте подключим dbeaver:
```
ssh -p 22069 test@tstfrm5.l.postgrespro.ru
```

 Для регрессионного тестирования вашего модуля, которое может быть вызвано с помощью команды make installcheck 
 после выполнения команды make install. Для этого необходимо иметь работающий сервер pgsql. 
 Файлы скриптов, перечисленные в переменной REGRESS, должны находиться в подкаталоге с именем sql/ в каталоге вашего расширения. 
 Эти файлы должны иметь расширение .sql, которое не должно быть включено в список REGRESS в файле makefile. 
 Для каждого теста также должен быть файл с ожидаемым выводом в подкаталоге с именем expected/, 
 с тем же именем и расширением .out. 
 Команда make installcheck выполняет каждый тестовый скрипт с помощью утилиты psql 
 и сравнивает полученный вывод с соответствующим ожидаемым файлом. 
 Любые различия будут записаны в файл regression.diffs в формате diff -c. 
 Обратите внимание, что попытка запустить тест, для которого отсутствует ожидаемый
 файл, будет отмечена как “проблема”, поэтому убедитесь, что у вас есть все 
 ожидаемые файлы.

Отчеты https://testrep1.l.postgrespro.ru/ после пг-тест (если указан параметр --export)

На такой версии можно тестировать sql с новым синтаксисом.

Интересный тред в апстриме (международное сообщество PostgreSQL (на нашем жаргоне upstream или апстрим)): 

https://www.postgresql.org/message-id/184879c5306.12490ea581628934.7312528450011769010%40highgo.ca

про глобальный индекс.

[Стандартные сборочные файлы Posgres Professional](https://git.postgrespro.ru/pgpro-pkg/makefiles)


#### Собираем по коммиту из ветки (tap-tests).

Соберем как в **Собираем по коммиту из ветки (make check, make installcheck).**

с той разницей что:

```
$ vssh jomikk--altlinux-11-32579

<повтор до конфигурирования из **Собираем по коммиту из ветки (make check, make installcheck).**>

При конфигурировании может возникать ошибки:
checking for prove... no
configure: error: prove not found
надо поискать требуемое, убедиться что есть и добавить ссылку:

$ sudo find / -type f -name "prove"
/home/test/rescue/bin/prove
 
$ sudo ln -s /home/test/rescue/bin/prove /usr/bin/prove

Установка необходимого для Tap-tests:


$ sudo apt-get install perl-CPAN -y

$ sudo apt-get install perl-threads
$ sudo perl -MCPAN -e 'install threads'

$ sudo apt-get install perl-bigint -y 
$ sudo perl -MCPAN -e "install bignum" 

$ sudo cpan IO::Pty

$ sudo cpan IPC::Run 
 
$ sudo cpan CPAN::Meta 
$ sudo cpan CPAN::Meta::Requirements

$ sudo cpan Module::Metadata
 
$ sudo cpan Test::More

$ cd && (test -d pgpro/postgrespro/build || mkdir pgpro/postgrespro/build) && cd pgpro/postgrespro/build

$ ./../configure --prefix=/home/test/pgpro/deploy --enable-tap-tests

<Возвращаемся к действиям после конфигурации на  **Собираем по коммиту из ветки (make check, make installcheck).**>

$ cd && (test -d pgpro/postgrespro/build || mkdir pgpro/postgrespro/build) && cd pgpro/postgrespro/build

https://postgrespro.ru/docs/postgresql/17/regress-tap

$ PG_TEST_NOCLEAN=1 make -C src/bin/pg_dump check
<stdout process>
# +++ tap check in src/bin/pg_dump +++
t/001_basic.pl .................. ok    
t/002_pg_dump.pl ................ ok      
t/003_pg_dump_with_server.pl .... ok   
t/004_pg_dump_parallel.pl ....... ok   
t/005_pg_dump_filterfile.pl ..... ok     
t/010_dump_connstr.pl ........... ok    
t/020_dump_pg_role_password.pl .. ok   
All tests successful.
Files=7, Tests=10039, 15 wallclock secs ( 0.26 usr  0.06 sys +  3.48 cusr  4.02 csys =  7.82 CPU)
Result: PASS
make: Leaving directory '/home/test/pgpro/postgrespro/build/src/bin/pg_dump'

$ make -C src/bin check PROVE_FLAGS='--timer'
<...>

```

#### Собираем по коммиту из ветки (valgrind).

https://confluence.postgrespro.ru/pages/viewpage.action?pageId=158728580

[Полезные приёмы и методы запуска регрессионных тестов](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=74123451)


Соберем как в **Собираем по коммиту из ветки (make check, make installcheck).** с разницей что:
```
$ vssh jomikk--altlinux-11-32579

$ cd && (test -d pgpro/postgrespro/build || mkdir pgpro/postgrespro/build) && cd pgpro/postgrespro/build


$ sudo apt-get install valgrind -y
$ sudo apt-get install valgrind-devel -y
```
without install the valgrind-devel to will by build - fatal error: valgrind/memcheck.h: No such file or directory #include <valgrind/memcheck.h>

Basic check:
```
$ valgrind --tool=none /usr/bin/echo hi
==105595== Nulgrind, the minimal Valgrind tool
==105595== Copyright (C) 2002-2024, and GNU GPL'd, by Nicholas Nethercote et al.
==105595== Using Valgrind-3.24.0 and LibVEX; rerun with -h for copyright info
==105595== Command: /usr/bin/echo hi
==105595== 
hi
==105595==  
$ valgrind /usr/bin/echo hi
==105596== Memcheck, a memory error detector
==105596== Copyright (C) 2002-2024, and GNU GPL'd, by Julian Seward et al.
==105596== Using Valgrind-3.24.0 and LibVEX; rerun with -h for copyright info
==105596== Command: /usr/bin/echo hi
==105596== 
hi
==105596== 
==105596== HEAP SUMMARY:
==105596==     in use at exit: 0 bytes in 0 blocks
==105596==   total heap usage: 413 allocs, 413 frees, 20,877 bytes allocated
==105596== 
==105596== All heap blocks were freed -- no leaks are possible
==105596== 
==105596== For lists of detected and suppressed errors, rerun with: -s
==105596== ERROR SUMMARY: 0 errors from 0 contexts (suppressed: 0 from 0)
```

##### Launch with Valgrind (all tests)

```
$ make clean
$ git clean -dfx
```

Set patch to makefile
```
$ touch valgrind_ent-17.patch 
```

Copy the content by [link](https://confluence.postgrespro.ru/download/attachments/74123451/valgrind_ent-17.patch?version=1&modificationDate=1735023903098&api=v2) 
to created file:
```
$ vi valgrind_ent-17.patch

$ git apply --check valgrind_ent-17.patch
$ git apply valgrind_ent-17.patch

$ CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure --enable-debug --enable-tap-tests --enable-cassert --with-icu --quiet

$ make -s -j8 && make -s -j8 -C contrib

$ make check
<...>
# All 241 tests passed.
make[1]: Leaving directory '/home/test/pgpro/postgrespro/build/src/test/regress'

$ make check-world
<... long ...>
Result: PASS

```

Вопрос: не надо ли поискать утечки памяти используя - https://git.postgrespro.ru/qa/utils/-/blob/main/find-leak.sh?ref_type=heads

##### Launch with Valgrind (only standart regress tests)

```
$ CPPFLAGS=-DUSE_VALGRIND ./../configure --prefix=/home/test/pgpro/deploy --enable-tap-tests

$ test -f src/test/regress/GNUmakefile && echo Ok || echo Not
Ok

$ touch GNUmakefile.path 
 
$ vi GNUmakefile.path
diff --git a/src/test/regress/GNUmakefile b/src/test/regress/GNUmakefile
index 9003435aabe..2d4955f0244 100644
--- a/src/test/regress/GNUmakefile
+++ b/src/test/regress/GNUmakefile
@@ -115,13 +115,13 @@ REGRESS_OPTS = --dlpath=. --max-concurrent-tests=20 \
        $(EXTRA_REGRESS_OPTS)
 
 check: all
-       $(pg_regress_check) $(REGRESS_OPTS) --schedule=$(srcdir)/parallel_schedule $(MAXCONNOPT) $(EXTRA_TESTS)
+       ${with_temp_install} $(pg_regress_check) $(REGRESS_OPTS) --schedule=$(srcdir)/parallel_schedule $(MAXCONNOPT) $(EXTRA_TESTS)
 
 check-tests: all | temp-install
        $(pg_regress_check) $(REGRESS_OPTS) $(MAXCONNOPT) $(TESTS) $(EXTRA_TESTS)
 
 installcheck: all
-       $(pg_regress_installcheck) $(REGRESS_OPTS) --schedule=$(srcdir)/parallel_schedule --max-connections=1 $(EXTRA_TESTS)
+       ${with_temp_install} $(pg_regress_installcheck) $(REGRESS_OPTS) --schedule=$(srcdir)/parallel_schedule --max-connections=1 $(EXTRA_TESTS)
 
 installcheck-parallel: all
        $(pg_regress_installcheck) $(REGRESS_OPTS) --schedule=$(srcdir)/parallel_schedule $(MAXCONNOPT) $(EXTRA_TESTS)
@@ -129,6 +129,15 @@ installcheck-parallel: all
 installcheck-tests: all
        $(pg_regress_installcheck) $(REGRESS_OPTS) $(TESTS) $(EXTRA_TESTS)
 
+ifdef USE_VALGRIND
+override with_temp_install = PGCTLTIMEOUT=3000 \
+        valgrind --quiet --exit-on-first-error=yes --error-exitcode=1 \
+        --leak-check=no --time-stamp=yes --gen-suppressions=all \
+        --trace-children=yes --suppressions=/home/test/postgrespro/src/tools/valgrind.supp
+else
+override with_temp_install = PGCTLTIMEOUT=900
+endif
+
 # old interfaces follow...
 
 runcheck: check

$ git apply --check GNUmakefile.path
$ git apply GNUmakefile.path

$ USE_VALGRIND=1 make check
<...>
# parallel group (17 tests):  predicate reloptions hash_part explain partition_info security_officer compression memoize partition_by_reference partition_merge partition_split partition_aggregate tuplesort stats partition_join partition_prune indexing
ok 219       + partition_by_reference                    694 ms
ok 220       + partition_merge                           834 ms
<...>
1..241
# All 241 tests passed.
```

##### Launch with sanitaizer (clang)

```
$ cd && cd pgpro/postgrespro/build

$ git clean -dfx

$ sudo apt-get install clang -y

$ CC='clang' CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=function -fno-sanitize=nonnull-attribute -fstack-protector" \
  LDFLAGS='-fsanitize=address -fsanitize=undefined' \
  ./../configure --enable-tap-tests --enable-debug --enable-cassert --quiet
 
$ make -s -j8 && make -s -j8 -C contrib
 
$ ASAN_OPTIONS=detect_stack_use_after_return=0:detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0 make check
# All 241 tests passed.

grep -r ': runtime error:' .
<empti it is Ok>
```

#####  Launch with combinator on N utits database

```
$ sudo apt-get install systemd-coredump -y

$ cd && (test -d pgpro || mkdir pgpro) && cd pgpro

$ mkdir -p combinator/pgoutput

по учетным данным как от jira до перехода на FreeIPA
$ git clone https://git.postgrespro.ru/qa/utils.git ./qa/utils

$ cd combinator 

$ touch fuzz_multidb.sh

$ vi fuzz_multidb.sh
#!/bin/bashc
export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0
echo "start `date`"
for j in `seq 1000`; do
echo "iter $j `date`"
for i in `seq 10`; do
ii=`printf "%03d" $i`
 /home/test/pgpro/postgrespro/src/test/regress/ \
--inputdir=/home/test/pgpro/postgrespro/src/test/regress/ \
--outputdir=/home/test/pgpro/combinator/pgoutput/$ii \
--schedule=/home/test/pgpro/combinator/schedule \
--bindir='/tmp/pgsql/bin' \
--max-connections=1 --max-concurrent-tests=20 --dbname=regress$ii \
--launcher=/home/test/pgpro/qa/utils/combinator.py &> logs/$ii.log &
done
wait
coredumpctl --no-pager && { echo "core found" && break; }
rm -fr /tmp/combinator/*
done
echo "stop `date`"


$ python3 --version
Python 3.12.7


```




## Report to GitLab.

Замечаний по результатам тестированию (check, installcheck, regress, valgrind, sanitize) не выявлено,
доработка решает проблему эквисекционирования типа отношения "родитель-ребенок". Остается проблема 
денормализации данных, когда аттрибут секционирования родительской таблицы вынужден присутствовать 
и в дочерней. Последнее, следствие необходимость включения атрибута секционирования в первичный ключ 
родительской таблицы.

Как это работает в оракл (Oracle Database 23ai Free container:https://www.oracle.com/database/free/):

```
drop table if exists parents;

create table parents
(
    parent number,
    parent_date date,
    parent_info varchar(64),
    constraint parents_pk primary key (parent)
) partition by range(parent_date)
(
    partition parents_part_1 values less than (to_date('2026-01-01', 'YYYY-MM-DD')),
    partition parents_part_2 values less than (to_date('2026-04-01', 'YYYY-MM-DD')),
    partition parents_part_3 values less than (to_date('2026-07-01', 'YYYY-MM-DD')),
    partition parents_part_4 values less than (to_date('2026-10-01', 'YYYY-MM-DD')),
    partition parents_part_5 values less than (maxvalue)
);

insert into parents(parent, parent_date, parent_info)
     select level, trunc(SYSDATE,'yyyy') +  cast(dbms_random.value(1,360) as int), dbms_random.string('X', 64)
       from dual connect by level < 500;

select * from parents where parent = 27;
/*
-----------------------------------------------------------------------------------------------------------------
| Id  | Operation                          | Name       | Rows  | Bytes | Cost (%CPU)| Time     | Pstart| Pstop |
-----------------------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT                   |            |     1 |    56 |     2   (0)| 00:00:01 |       |       |
|   1 |  TABLE ACCESS BY GLOBAL INDEX ROWID| PARENTS    |     1 |    56 |     2   (0)| 00:00:01 | ROWID | ROWID |
|*  2 |   INDEX UNIQUE SCAN                | PARENTS_PK |     1 |       |     1   (0)| 00:00:01 |       |       |
-----------------------------------------------------------------------------------------------------------------
*/

select * from parents where parent_date = to_date('2025-08-29', 'YYYY-MM-DD');
/*
--------------------------------------------------------------------------------------------------
| Id  | Operation              | Name    | Rows  | Bytes | Cost (%CPU)| Time     | Pstart| Pstop |
--------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT       |         |     3 |   168 |     4   (0)| 00:00:01 |       |       |
|   1 |  PARTITION RANGE SINGLE|         |     3 |   168 |     4   (0)| 00:00:01 |     1 |     1 |
|*  2 |   TABLE ACCESS FULL    | PARENTS |     3 |   168 |     4   (0)| 00:00:01 |     1 |     1 |
--------------------------------------------------------------------------------------------------
*/

drop table if exists children;

create table children
(
    child number generated always as identity,
    parent number not null,
    child_info varchar(64),
    constraint children_pk primary key (child),
    constraint children_fk foreign key (parent) references parents(parent)
) partition by reference(children_fk);

insert into children(parent, child_info)
     select parent, dbms_random.string('X', 64)
       from parents connect by level < 3;


select * from parents p inner join children c on p.parent = c.parent where p.parent = 27;
/*
------------------------------------------------------------------------------------------------------------------
| Id  | Operation                           | Name       | Rows  | Bytes | Cost (%CPU)| Time     | Pstart| Pstop |
------------------------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT                    |            |   368 | 42688 |   740   (1)| 00:00:01 |       |       |
|   1 |  NESTED LOOPS                       |            |   368 | 42688 |   740   (1)| 00:00:01 |       |       |
|   2 |   TABLE ACCESS BY GLOBAL INDEX ROWID| PARENTS    |     1 |    56 |     2   (0)| 00:00:01 | ROWID | ROWID |
|*  3 |    INDEX UNIQUE SCAN                | PARENTS_PK |     1 |       |     1   (0)| 00:00:01 |       |       |
|   4 |   PARTITION REFERENCE SINGLE        |            |   368 | 22080 |   738   (1)| 00:00:01 |   KEY |   KEY |
|*  5 |    TABLE ACCESS FULL                | CHILDREN   |   368 | 22080 |   738   (1)| 00:00:01 |   KEY |   KEY |
------------------------------------------------------------------------------------------------------------------
*/

```

С точки зрения пользовательских практик, важен первичный ключ как аттрибут для 
построения "родительско-дочерних" отношений, тогда как секционирование 
решает вопросы, кейсов отчетности, устаревания или доступности данных и так далее, исходя 
из значений аттрибутов не относящихся к области действия первичного ключа, но ключа секционирования.
Как пример: https://www.postgresql.org/message-id/CAB%2B%3D1TViAodXqYbgB%2BxiXL%3D6AShPacH5G9PB2hbcd%2BgHR_Nb9w%40mail.gmail.com

Используя доступное для Enterprise расширение pgpro_gbtree для глобального ключа, 
если исключить наличие денормализированных данных, можно сделать нечто 
похожее на поведение в оракл, но вопрос со стратегией в последнем запросе:

```
drop table if exists parents2 cascade;

create table parents2
(
    parent serial,
    parent_g int generated always as (parent) stored,
    parent_date  date,
    parent_info  varchar(64),
    constraint parents2_pk  primary key (parent, parent_date)
) partition by range (parent_date);

create table part_1_parents2 partition of parents2 for values from ('2025-01-01') TO ('2025-04-01');
create table part_2_parents2 partition of parents2 for values from ('2025-04-01') TO ('2025-07-01');
create table part_3_parents2 partition of parents2 for values from ('2025-07-01') TO ('2025-10-01');
create table part_4_parents2 partition of parents2 for values from ('2025-10-01') TO ('2026-01-01');
create table part_5_parents2 partition of parents2 for values from ('2026-01-01') TO ('2026-02-01');

insert into parents2(parent_date, parent_info)
     select ('2025-01-01'::date + (random()*365)::int)::date, gen_random_uuid()::varchar(36)
       from generate_series(1, 500);

CREATE EXTENSION pgpro_gbtree;

CREATE INDEX parents2_gidx ON parents2 USING gbtree (parent_g);

explain analyse
         select * from parents2 where parent_g = 5;
/*
Index Scan using parents2_gidx on parents2  (cost=0.27..8.29 rows=0 width=0) (actual time=0.050..0.051 rows=1 loops=1)
  Index Cond: (parent_g = 5)
*/

drop table if exists children2 cascade;

create table children2
(
    child serial, -- добавить primary key,
    parent int,
    parent_date date,
    child_info varchar(64),
    constraint children2_fk foreign key(parent,parent_date) references parents2(parent, parent_date)
) partition by reference(children2_fk);

insert into children2(parent, parent_date, child_info)
select parent, parent_date, gen_random_uuid()::varchar(36)
from parents2, generate_series(1,20);

explain analyse
         select * from parents2 p inner join children2 c on p.parent = c.parent and p.parent_date = c.parent_date where p.parent_g = 27; /*and */ p.parent = 27;
/* не совсем ожидаемая по оракл стратегия, там по глобальному ключу идем за датой, 
   это дает первичный ключ и понимание какая конкретная секция дочерней таблицы нам нужна.
Hash Join  (cost=8.29..59.25 rows=1 width=82) (actual time=0.085..0.272 rows=2 loops=1)
  Hash Cond: ((c.parent = p.parent) AND (c.parent_date = p.parent_date))
  ->  Append  (cost=0.00..43.45 rows=1430 width=82) (actual time=0.011..0.137 rows=1000 loops=1)
        ->  Seq Scan on children2_part_1_parents2 c_1  (cost=0.00..5.48 rows=248 width=49) (actual time=0.011..0.024 rows=248 loops=1)
        ->  Seq Scan on children2_part_2_parents2 c_2  (cost=0.00..5.72 rows=272 width=49) (actual time=0.005..0.019 rows=272 loops=1)
        ->  Seq Scan on children2_part_3_parents2 c_3  (cost=0.00..5.38 rows=238 width=49) (actual time=0.003..0.016 rows=238 loops=1)
        ->  Seq Scan on children2_part_4_parents2 c_4  (cost=0.00..5.42 rows=242 width=49) (actual time=0.004..0.016 rows=242 loops=1)
        ->  Seq Scan on children2_part_5_parents2 c_5  (cost=0.00..14.30 rows=430 width=158) (actual time=0.002..0.002 rows=0 loops=1)
  ->  Hash  (cost=8.29..8.29 rows=0 width=0) (actual time=0.063..0.064 rows=1 loops=1)
        Buckets: 1024  Batches: 1  Memory Usage: 9kB
        ->  Index Scan using parents2_gidx on parents2 p  (cost=0.27..8.29 rows=0 width=0) (actual time=0.060..0.061 rows=1 loops=1)
              Index Cond: (parent_g = 27)
*/
```








[Глобальные индексы](https://git.postgrespro.ru/pgpro-dev/postgrespro/-/tree/ent-17.5/contrib/pgpro_gbtree)
реализованы как расширение начиная с ent-17.5 






$ CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=function -fno-sanitize=nonnull-attribute -fstack-protector" LDFLAGS='-fsanitize=address -fsanitize=undefined -static-libasan' ./../configure --enable-tap-tests --enable-debug --enable-cassert --quiet
configure: error: in `/home/test/pgpro/postgrespro/build':
configure: error: C compiler cannot create executables
See `config.log' for more details

$ sudo apt-get install build-essential - не помогло

















./testrun.py --target ubuntu-22.10 \
             --product_name postgrespro \
             --product_version 16 \
             --product_edition ent \
             --product_milestone alpha \
             --clean \
             --vm_prefix=jomikk \
             --test tests/stub_test.py \
             --export \
             --keep



bash whereis



Вопрос: есть git источник кода, и коммит от которого надо тестировать:
https://git.postgrespro.ru/pgpro-dev/postgrespro/-/tree/13785-ent-master
По логике ci/cd должен подхватить и собрать, 
после этого репозиторий со сборкой можно инсталировать, но что-то не так
по тестаи из пг-тест в ряде случаев берем отсюда http://localrepo.l.postgrespro.ru/branches/dev/src/


-- После доработки, новое тестирование.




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
# git --no-pager branch -r --contains "$(git rev-parse HEAD)" 
# git --no-pager branch -r --contains 71863c536cde5bfd9c3932e86ea9e4528e927d95

count=10

base_url=$(do-git base-url);

echo; echo "$(date +%s).$(date +%9N)"; do-git base-url-show\
&&  for branch in '13785-ent-master' 'ent-master'; 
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
    
-- 13785-ent-master:

ref:https://git.postgrespro.ru/pgpro-dev/postgrespro/-/commit/64a32044531175f5ae73a50a6f51f15eaf5a2348
ref-last:https://git.postgrespro.ru/pgpro-dev/postgrespro/-/commit/42a18590e80c411c6698c7ef8dee53953786008e
ref-QA3:https://git.postgrespro.ru/pgpro-dev/postgrespro/-/commit/2a79098d62938c5a1fdee33ba579ef33c1f6dfff
ent-mst:https://git.postgrespro.ru/pgpro-dev/postgrespro/-/commit/007f3c6d7faf6f1bd43d7d1dc35149d0b0324616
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


CC='/usr/bin/clang' \
CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=function -fno-sanitize=nonnull-attribute -fstack-protector" \
LDFLAGS='-fsanitize=address -fsanitize=undefined' \

```bash
# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

#sudo pwd \
#&& 
up-node COMMIT='ref' NODE=13785-ent-master \
        PORT=13785 \
        PATCH='prep' \
        CC='/usr/bin/clang' \
        CPPFLAGS="-Og -fsanitize=address -fno-sanitize-recover=all -fno-sanitize=function -fno-sanitize=nonnull-attribute -fstack-protector" \
        CFLAGS='-std=gnu17' \
        LDFLAGS='-fsanitize=address' \
        CONFIGURE_PARAMS='--enable-tap-tests  --enable-debug --enable-crash-info --with-libunwind'
 
# Base server and extensions       
# do-node prefix stop delete all install contrib-all contrib-install

# Base server         
do-node prefix stop delete all check install

# Extensions of server
do-make -C contrib all check install

# Launch
do-node init start status installcheck PGUSER=test

for i in $(seq 2);
do
  do-make -C src/bin/pg_dump installcheck
done

echo; echo "> $(id -un)"; echo;
```


```bash
pgpro-git; go-git; copy-mk; go-node COMMIT='ref' NODE=13785-ent-master

# do-node prefix restart 

node-cat > bin/.sql_13785 << EOF
 
select version(); 

select * from pg_config;
 
EOF

do-node psql-f FILENAME=".sql_13785"

```

## Check available options for sanitize

```bash
# Для GCC
gcc --help=common | grep sanitize

# Для Clang
clang --help | grep sanitize

# Или более конкретно
gcc -dM -E -x c /dev/null | grep -i sanitize
clang -dM -E -x c /dev/null | grep -i sanitize
```


# VM

## 

```bash
# Reproducing the error according to the description

# ref
cd && cd pgpro/postgrespro/ && git checkout -B build 64a32044531175f5ae73a50a6f51f15eaf5a2348

# ssh tstfrm5
# cd /pgpro/i.mikhaylovskiy/pg-tests

# vssh jomikk--altlinux-10-14584
# cd && cd pgpro/postgrespro/ 
# git rev-parse HEAD

export prefix=/tmp/13785-ent-master

# stop:
cd ${prefix}/bin
./pg_ctl stop -D "${prefix}/../Data"

# delete:
cd ${prefix}/..
rm -rf ${prefix}/../Data ${prefix}

cd ~/pgpro/postgrespro/
rm -rf build && mkdir build && cd build
../configure --prefix=${prefix} --enable-debug --enable-tap-tests --with-perl --quiet
make -s all check install
make -s -C contrib all check install

export prefix=/tmp/13785-ent-master

# init:
mkdir -p ${prefix}/../Data
cd ${prefix}/bin
echo "123456" > .init_pass
./initdb -D "${prefix}/../Data" --username='test' --pwfile=".init_pass"
rm -f .init_pass

# start:
cd ${prefix}/bin
./pg_ctl start -D "${prefix}/../Data" -l "${prefix}/bin/postgres.log" -t 120

cd ~/pgpro/postgrespro/build
make -s installcheck PGUSER=test

# make -s -C contrib installcheck PGUSER=test

for i in $(seq 100);do
  echo; echo; echo "-- ${i}"; echo '------------------------------------------------------------------------------'
  make -s installcheck -C src/bin/pg_upgrade/ PROVE_TESTS=t/002_pg_upgrade.pl
  diff -U3 ../src/test/regress/expected/temp.out src/bin/pg_upgrade/tmp_check/results/temp.out
done;
```




```bash
pgpro-git; go-git; copy-mk; go-node COMMIT='ref' NODE=13785-ent-master

EXTRA_REGRESS_OPTS="--launcher=/home/jomikk/Development/Repo/git.postgrespro.ru/qa/utils/combinator.py" \
TEMP_CONFIG=$(pwd)/extra.conf \
ASAN_OPTIONS=detect_stack_use_after_return=0:detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1 \
make check
```



```bash
pgpro-git; go-git; copy-mk; go-node COMMIT='ref' NODE=13785-ent-master


EXTRA_REGRESS_OPTS="--launcher=/home/jomikk/Development/Repo/git.postgrespro.ru/qa/utils/combinator11.py" \
TEMP_CONFIG=`pwd`/extra.conf \
ASAN_OPTIONS=detect_stack_use_after_return=0:detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1 \
do-make check
```


## Полезные приёмы и методы запуска регрессионных тестов

[Link](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=74123451)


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


### 2.1 Запуск Valgrind используя CI скрипты

```bash
# Link 34336f24-a9e4-44fc-adf9-7cdfa4600469

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git up checkout-node \
          COMMIT='ref' NODE=vlg-ci-pgpro_gbtree \
          PORT=13785 \
          PATCH='prep' \
          CC='/usr/bin/gcc' \
          CFLAGS='-std=gnu17' \
          CPPFLAGS="-DUSE_VALGRIND -Og" \
          CONFIGURE_PARAMS='--enable-tap-tests --enable-crash-info --with-libunwind'

do-node prefix stop delete 
do-make world-bin

BEGIN="$(date +%s).$(date +%9N)"

PYTHONMALLOC=malloc PGPORT=13785 .ci/run_install_check --valgrind contrib/pgpro_gbtree

END="$(date +%s).$(date +%9N)"

grep VALGRINDERROR ci_base/postmaster.log

echo; echo "> $(id -un); ${BEGIN}; ${END}"; echo ;
```


```bash
# Link 99c74ac9-0e8f-49fa-a927-eff982c6842f

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git up checkout-node \
          COMMIT='ref-last' NODE=vlg-ci-last-PIC \
          PORT=55432 \
          PATCH='prep' \
          CC='/usr/bin/gcc' \
          CFLAGS='-std=gnu17' \
          CPPFLAGS="-DUSE_VALGRIND -Og" \
          CONFIGURE_PARAMS='--enable-tap-tests --enable-crash-info --with-libunwind'

do-node prefix stop delete 
do-make world-bin

echo; echo "> $(id -un)"; echo;
```

```bash
pgpro-git; go-git; copy-mk; 

# go-node COMMIT='ref' NODE=13785-ent-master
do-node prefix install contrib-install \
        init start status psql stop delete \
                          COMMAND="select version(); select * from pg_config;"
```

```bash
mv ci_base/postmaster.log ci_base/postmaster-$(date +"%Y-%m-%d-%H-%M-%S-%3N").log && echo '' > ci_base/postmaster.log
PYTHONMALLOC=malloc PGPORT=15432 PROVE_TESTS=t/001_gbtree_dump.pl .ci/run_install_check --valgrind contrib/pgpro_gbtree
grep VALGRINDERROR ci_base/postmaster.log
```

```bash
mv ci_base/postmaster.log ci_base/postmaster-$(date +"%Y-%m-%d-%H-%M-%S-%3N").log && echo '' > ci_base/postmaster.log
PYTHONMALLOC=malloc PGPORT=15432 PROVE_TESTS='NONE' .ci/run_install_check --valgrind contrib/pgpro_gbtree
grep VALGRINDERROR ci_base/postmaster.log
```


mv postmaster.log postmaster$(date +"%Y-%m-%d-%H-%M-%S-%3N").log && echo '' > postmaster.log
PYTHONMALLOC=malloc PGPORT=15432 PROVE_TESTS=t/001_gbtree_dump.pl .ci/run_install_check --valgrind contrib/pgpro_gbtree
grep VALGRINDERROR ci_base/postmaster.log

do-make -C contrib/pgpro_gbtree installcheck PROVE_TESTS=t/002_pg_upgrade.pl


### 3. Запуск с санитайзерами (gcc12)

```bash
sudo dnf install libasan libubsan -y
```

```bash
# Link 2d80f1fa-e36f-4f4b-81b9-a750d339ab4a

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
git checkout -B build 42a18590e80c411c6698c7ef8dee53953786008e

make -f git.mk -s add-node configure-node commit checkout-node \
          COMMIT='ref-last' NODE=check-last \
          PORT=13785 \
          PATCH='prep' \
          CC='gcc' \
          CONFIGURE_PARAMS='--enable-tap-tests';

cd "build/$(git rev-parse HEAD)/$(cat .node)/Code"; 

make -f node.mk -s prefix stop delete all
# do-node prefix stop delete all
make -k check
```

```bash
# Link 7b35f6e6-21cf-448d-bb47-f27260e6804c

# Сборка и чек на ВМ от 2d80f1fa-e36f-4f4b-81b9-a750d339ab4a
# -----------------------------------------------------------------------------
git checkout -B build 42a18590e80c411c6698c7ef8dee53953786008e

cd ~/pgpro/postgrespro/ && rm -rf build;

make -f git.mk -s add-node configure-node commit checkout-node \
          COMMIT='ref-last' NODE=check-last \
          PORT=13785 \
          PATCH='prep' \
          CC='gcc' \
CPPFLAGS="-Og \
-fsanitize=address \
-fsanitize=undefined \
-fno-sanitize-recover=all \
-fno-sanitize=nonnull-attribute \
-fstack-protector" \
LDFLAGS="-fsanitize=address \
-fsanitize=undefined \
-static-libasan"  \
          CONFIGURE_PARAMS='--enable-tap-tests --enable-debug --enable-cassert';

cd "build/$(git rev-parse HEAD)/$(cat .node)/Code"; 

make -f node.mk -s prefix stop delete all

PGPORT=13785 \
ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0 \
make -s -k check;

grep -r ': runtime error:' . ;

```

Егор, привет.

Решил к тебе за хелп ми. Смотри:

Так собирает

CC='gcc' \
CPPFLAGS="-Og -fsanitize=address " \
LDFLAGS="-fsanitize=address" \
CONFIGURE_PARAMS='--enable-tap-tests --enable-debug --enable-cassert';

так нет

CPPFLAGS="-Og -fsanitize=address 
-fsanitize=undefined 
-fno-sanitize-recover=all 
-fno-sanitize=nonnull-attribute 
-fstack-protector" 
LDFLAGS="-fsanitize=address -fsanitize=undefined -static-libasan"  

на альтлинукс 10 gcc 10.3

что только не поставил, напиример.

sudo apt-get install libasan-devel-static -y;
find /usr -name "libasan.a" 2>/dev/null;

sudo apt-get install libubsan-devel-static -y;
find /usr -name "libubsan.a" 2>/dev/null;

sudo apt-get install gdb valgrind -y

трачу зря время на окружение, суть понятна что то не хватает моему окружению.
ты говоришь у тебя есть какой то скрипт установки всего что надо для тестов, можешь поделиться?!

Так отработало со скриптом из конфлю


```bash
sudo apt-get install -y make flex bison perl;
sudo apt-get install -y zlib1g-dev || apt-get install -y zlib-devel;
sudo apt-get install -y libicu-dev || apt-get install -y libicu-devel;
sudo apt-get install -y pkg-config;
sudo apt-get install -y libtest-base-perl;
sudo apt-get install -y libipc-run-perl || apt-get install -y perl-IPC-Run;
sudo apt-get install -y libio-pty-perl || apt-get install -y perl-IO-Tty || true;
sudo apt-get install -y patch || true;
sudo apt-get install -y perl-devel || true;
sudo apt-get install -y perl-bignum || true;
sudo apt-get install -y libreadline-dev || true;
sudo apt-get install -y gettext || true;
sudo apt-get install -y libsystemd-dev || true;
sudo apt-get install -y libssl-dev || true;
sudo apt-get install -y libpq-dev || true;
sudo apt-get install -y libzstd-dev || true;
sudo apt-get install -y python3-gssapi || true;
sudo apt-get install -y libevent-dev || true;
sudo apt-get install -y xsltproc || true;
sudo apt-get install libxslt-dev -y;
sudo apt-get install psmisc -y || true;
sudo apt-get install libclang-rt-20-dev -y || true;
sudo apt-get install libldb-dev libldap2-dev -y;
sudo apt-get install libcurl4-openssl-dev -y;
sudo apt-get install libperl-dev -y;
sudo apt-get install libevent -y;
sudo apt-get install tmux -y;
sudo apt-get install valgrind -y;
sudo apt-get install git -y;
sudo apt-get install systemd-coredump -y;
sudo apt-get install mc -y;
sudo apt-get install clang -y;
sudo apt-get install build-essential -y;
sudo apt-get install lcov -y;
sudo apt-get install parallel -y;
sudo apt-get install stress-ng -y;
sudo apt-get install python-is-python3 -y;
sudo apt-get install liblz4-dev -y;
sudo apt-get install uuid-dev -y;
sudo apt-get install libbacktrace-devel -y || true;
sudo apt-get install libunwind-devel -y || true;
sudo apt-get install libreadline-devel -y || true;
sudo apt-get install meson -y || true;
sudo apt-get install cmake -y || true;
sudo apt-get install libcunit1 libcunit1-doc libcunit1-dev -y || true;
sudo apt-get install libboost-all-dev -y || true;
sudo apt-get install libarchive-dev -y || true;
sudo apt-get install libfuse3-dev -y || true;
sudo apt-get install libssh-dev -y || true;
sudo apt-get install libunwind-dev -y || true;
echo '  ----- End -----';

```

Теперь скрипт исполняется
```bash
cd ~/pgpro/postgrespro/ && rm -rf build;

CPPFLAGS="-Og \
-fsanitize=address \
-fsanitize=undefined \
-fno-sanitize-recover=all \
-fno-sanitize=nonnull-attribute \
-fstack-protector" \
LDFLAGS="-fsanitize=address \
-fsanitize=undefined \
-static-libasan"  \
./configure --enable-tap-tests --enable-debug --enable-cassert -q \
&& make -s -j4 world-bin \
&& ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0 make check

grep -r ': runtime error:' . ;
```


```bash
echo "=== Установка зависимостей для PostgreSQL сборки (dnf) ==="

# Обновление системы
sudo dnf update -y

# Основные пакеты
sudo dnf install -y make flex bison perl
sudo dnf install -y zlib-devel libicu-devel pkgconfig
sudo dnf install -y perl-Test-Base perl-IPC-Run perl-IO-Tty
sudo dnf install -y patch perl-devel perl-bignum
sudo dnf install -y readline-devel gettext systemd-devel
sudo dnf install -y openssl-devel libpq-devel libzstd-devel

# Дополнительные зависимости
sudo dnf install -y python3-gssapi libevent-devel libxslt libxslt-devel
sudo dnf install -y psmisc compiler-rt-devel openldap-devel libcurl-devel
sudo dnf install -y libevent tmux valgrind git systemd-coredump mc clang

# Инструменты разработки
sudo dnf install -y @"Development Tools"
sudo dnf install -y lcov parallel stress-ng python3
sudo dnf install -y lz4-devel libuuid-devel libbacktrace-devel
sudo dnf install -y libunwind-devel meson cmake

# Дополнительные библиотеки
sudo dnf install -y cunit-devel boost-devel libarchive-devel
sudo dnf install -y fuse3-devel libssh-devel

sudo dnf install -y libasan libubsan compiler-rt
sudo dnf install -y libasan-static libubsan-static

echo "✅ Все зависимости установлены"
```


```bash
# Link 

# Сборка и чек на laptop
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git add-node configure-node commit checkout-node \
          COMMIT='ref-last' NODE=asan-check-last \
          PATCH='prep' \
          CC='/usr/bin/gcc-15' \
          CFLAGS='-std=gnu17' \
CPPFLAGS="-Og \
-fsanitize=address \
-fsanitize=undefined \
-fno-sanitize-recover=all \
-fno-sanitize=nonnull-attribute \
-fstack-protector" \
LDFLAGS="-fsanitize=address \
-fsanitize=undefined \
-static-libasan"  \
          CONFIGURE_PARAMS='--enable-tap-tests --enable-debug --enable-cassert';

do-node prefix stop delete all

PGOPTIONS="-c statement_timeout=30000" \
ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0 \
make -s -k check;

grep -r ': runtime error:' . ;

```

```text
2025-10-09 10:58:07.371 MSK postmaster[93817] LOG:  Start CFS version 0.55 supported compression algorithms pglz,zlib GC enabled
2025-10-09 10:58:07.371 MSK postmaster[93817] LOG:  starting PostgreSQL 18devel on x86_64-pc-linux-gnu, compiled by gcc-15 (GCC) 15.2.1 20250808 (Red Hat 15.2.1-1), 64-bit
2025-10-09 10:58:07.371 MSK postmaster[93817] LOG:  listening on Unix socket "/tmp/pg_regress-YK1gS0/.s.PGSQL.65312"
2025-10-09 10:58:07.376 MSK startup[93820] LOG:  database system was shut down at 2025-10-09 10:58:07 MSK
2025-10-09 10:58:07.387 MSK client backend[93821] [unknown] FATAL:  the database system is starting up
2025-10-09 10:58:07.387 MSK postmaster[93817] LOG:  database system is ready to accept connections
2025-10-09 10:58:07.394 MSK not initialized[93825] LOG:  starting background freezer (disabled)
2025-10-09 10:58:07.987 MSK client backend[93845] pg_regress/boolean ERROR:  invalid input syntax for type boolean: "test" at character 13
2025-10-09 10:58:07.987 MSK client backend[93845] pg_regress/boolean STATEMENT:  SELECT bool 'test' AS error;
2025-10-09 10:58:07.988 MSK client backend[93845] pg_regress/boolean ERROR:  invalid input syntax for type boolean: "foo
```


ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0 \
'/home/jomikk/Development/Repo/github.com/gcc-mirror/gcc/releases/gcc-13.4.0/gcc/xgcc'

```text
Проверки -fsanitize=undefined (UndefinedBehaviorSanitizer)

UBSan обнаруживает неопределенное поведение (Undefined Behavior) в программах на C/C++ во время выполнения.

# Основные проверки
-fsanitize=shift                    # Проверка сдвигов
-fsanitize=integer-divide-by-zero   # Деление на ноль
-fsanitize=unreachable              # Недостижимый код
-fsanitize=vla-bound                # Границы VLA массивов
-fsanitize=null                     # Разыменование nullptr
-fsanitize=return                   # Возврат из non-void функции без return
-fsanitize=signed-integer-overflow  # Переполнение знаковых целых
-fsanitize=bounds                   # Проверка границ массивов
-fsanitize=alignment                # Выравнивание указателей
-fsanitize=object-size              # Размеры объектов
-fsanitize=float-divide-by-zero     # Деление float на ноль
-fsanitize=float-cast-overflow      # Переполнение приведения float
-fsanitize=nonnull-attribute        # Проверка nonnull атрибутов
-fsanitize=function                 # Типы указателей на функции
```



```bash
# Link 

# Сборка и чек на laptop
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git add-node configure-node commit checkout-node \
          COMMIT='ref' NODE=ref-check \
          PORT=13785 \
          PATCH='prep' \
          CC='/usr/bin/gcc' \
          CFLAGS='-std=gnu17' \
          CONFIGURE_PARAMS='--enable-tap-tests --enable-debug --enable-cassert';

do-node prefix stop delete all
make -k -s check

echo; echo "> $(id -un)"; echo;
```

```bash
pgpro-git; go-git; copy-mk; 

# go-node COMMIT='ref' NODE=13785-ent-master
do-node prefix install contrib-install \
        init start status psql stop delete \
                          COMMAND="select version(); select * from pg_config;"
```



```bash
# Link 

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git up COMMIT='ref' NODE=ref-sched \
          PORT=13785 \
          PATCH='prep' \
          CC='/usr/bin/gcc' \
          CFLAGS='-std=gnu17' \
          CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-cassert --with-icu --enable-crash-info --with-libunwind'

do-node prefix stop delete all check

echo; echo "> $(id -un); ${BEGIN}; ${END}"; echo ;
# > jomikk; 1759396380.081618420; 1759397224.126166792

```

```bash
# Link 

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git up COMMIT='ref-last' NODE=ref-sched-last \
          PORT=13785 \
          PATCH='prep' \
          CC='/usr/bin/gcc' \
          CFLAGS='-std=gnu17' \
          CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-cassert --with-icu --enable-crash-info --with-libunwind'

do-node prefix stop delete all check

echo; echo "> $(id -un); ${BEGIN}; ${END}"; echo ;
# > jomikk; 1759396380.081618420; 1759397224.126166792

```

https://jitsi.postgrespro.ru/baibakova

### 3.1. Запуск с санитайзерами (clang)

```bash
# Link 65af2ce8-ee89-4a79-a138-3d5e5fb4e4ad
#
# Простая сборка и чек на clang 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git add-node configure-node commit checkout-node \
          COMMIT='ref-last' NODE=check-last \
          PORT=13785 \
          PATCH='prep' \
          CC='/usr/bin/clang' \
          CONFIGURE_PARAMS='--enable-tap-tests'

do-node prefix stop delete all

make -k check

grep -r ': runtime error:' .

echo; echo "> $(id -un)"; echo;
```





```bash
# Link 6aba7cdb-041c-4ad7-aab3-9e29a4218690

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git up checkout-node \
          COMMIT='ref' NODE=asan-check \
          PORT=13785 \
          PATCH='prep' \
          CC='/usr/bin/clang' \
          CFLAGS='-std=gnu17' \
          CPPFLAGS="-Og -fsanitize=address \
            -fsanitize=undefined \
            -fno-sanitize-recover=all \
            -fno-sanitize=nonnull-attribute \
            -fstack-protector" \
          LDFLAGS="-fsanitize=address" \
          CONFIGURE_PARAMS='--enable-tap-tests --enable-debug --enable-cassert --enable-crash-info --with-libunwind'

do-node prefix stop delete all

PGPORT=13785 \
ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0 \
make check

grep -r ': runtime error:' .

echo; echo "> $(id -un); ${BEGIN}; ${END}"; echo ;
```

```bash
# Link 6aba7cdb-041c-4ad7-aab3-9e29a4218690-2

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git up checkout-node \
          COMMIT='ent-mst' NODE=asan-check \
          PORT=13785 \
          PATCH='prep' \
          CC='/usr/bin/clang' \
          CFLAGS='-std=gnu17' \
          CPPFLAGS="-Og -fsanitize=address \
            -fsanitize=undefined \
            -fno-sanitize-recover=all \
            -fno-sanitize=nonnull-attribute \
            -fstack-protector" \
          LDFLAGS="-fsanitize=address" \
          CONFIGURE_PARAMS='--enable-tap-tests --enable-debug --enable-cassert --enable-crash-info --with-libunwind'

do-node prefix stop delete all

PGPORT=13785 \
ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0 \
make check

grep -r ': runtime error:' .

echo; echo "> $(id -un); ${BEGIN}; ${END}"; echo ;
```

```bash
# Link 6aba7cdb-041c-4ad7-aab3-9e29a4218690-3

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git add-node configure-node commit checkout-node \
          COMMIT='ref-last' NODE=asan-check-last \
          PORT=13785 \
          PATCH='prep' \
          CC='/usr/bin/clang' \
          CONFIGURE_PARAMS='--enable-tap-tests --enable-debug --enable-cassert --enable-crash-info --with-libunwind'

do-node prefix stop delete all

make -k check

#PGPORT=13785 \
#ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0 \
#make -k check 
# PGOPTIONS="-c max_stack_depth=7680kB"

grep -r ': runtime error:' .

echo; echo "> $(id -un); ${BEGIN}; ${END}"; echo ;
```

          CFLAGS='-std=gnu17' \
          CPPFLAGS="-O1 -fsanitize=address \
            -fno-sanitize=undefined \
            -fno-sanitize-recover=all \
            -fno-sanitize=nonnull-attribute" \
          LDFLAGS="-fsanitize=address" \
Михайловский Иван.
PGPRO-13785 - Секционирование по ссылке (PARTITION BY REFERENCE) In QA
PGPRO-14650 - Глобальные индексы: не работает блокировка на уровне строк Need QA


```bash
# Link 

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git up checkout-node \
          COMMIT='ref' NODE=asan-check-all \
          PORT=13785 \
          PATCH='prep' \
          CC='/usr/bin/clang' \
          CFLAGS='-std=gnu17' \
          CPPFLAGS="-Og -fsanitize=address \
          -fno-sanitize=undefined \
          -fno-sanitize-recover=all \
          -fno-sanitize=nonnull-attribute \
          -fstack-protector" \
          LDFLAGS="-fsanitize=address " \
          CONFIGURE_PARAMS='--enable-tap-tests --enable-debug --enable-cassert --enable-crash-info --with-libunwind'

do-node prefix stop delete all

PGPORT=13785 \
ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0 \
make check PGOPTIONS="-c max_stack_depth=7680kB"

grep -r ': runtime error:' .

echo; echo "> $(id -un); ${BEGIN}; ${END}"; echo ;
```

          CPPFLAGS="-Og -fsanitize=address \
          -fsanitize=null \
          -fsanitize=shift \
          -fsanitize=integer-divide-by-zero \
          -fsanitize=unreachable \
          -fsanitize=vla-bound \
          -fsanitize=return \
          -fsanitize=signed-integer-overflow \
          -fsanitize=bounds  \
          -fsanitize=alignment \
          -fsanitize=object-size \
          -fsanitize=float-divide-by-zero \
          -fsanitize=float-cast-overflow \
          -fsanitize=nonnull-attribute \
          -fsanitize=function \
          -fno-sanitize=undefined \
          -fno-sanitize-recover=all \
          -fno-sanitize=nonnull-attribute \
          -fstack-protector" \

```bash


CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=nonnull-attribute -fstack-protector" 
LDFLAGS="-fsanitize=address -fsanitize=undefined -static-libasan"  
./configure --enable-tap-tests --enable-debug --enable-cassert -q 
&& make -s -j4 world-bin &&
ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0 make check
 
grep -r ': runtime error:' .

```



### 5.1 Параллельный запуск тестов в schedule


```bash
# Link 

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;

do-git up COMMIT='ref-last' NODE=ref-sched-last \
          PORT=13785 \
          PATCH='prep' \
          CC='/usr/bin/gcc' \
          CFLAGS='-std=gnu17' \
          CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-cassert --with-icu --enable-crash-info --with-libunwind'

do-node prefix stop delete all check

make -s -k check

echo; echo "> $(id -un)"; echo;
```

```text
Добавляем в расписание, несколько parallel group из n > 9 и 18 тестов:

$ vi src/test/regress/parallel_schedule

# ----------
# Partition by reference group of parallel tests
#
# The stats test resets stats, so nothing else needing stats access can be in
# this group.
# ----------
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference

Запускаем чек:

$ for item in $(seq 10);
do
 echo "Item: ${item}";
 make -k -s check;
done

# parallel group (18 tests):  partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
not ok 240   + partition_by_reference                  11564 ms
not ok 241   + partition_by_reference                  11565 ms
not ok 242   + partition_by_reference                  11566 ms
not ok 243   + partition_by_reference                  11570 ms
not ok 244   + partition_by_reference                  12676 ms
not ok 245   + partition_by_reference                  13711 ms
not ok 246   + partition_by_reference                  15688 ms
not ok 247   + partition_by_reference                  11564 ms
not ok 248   + partition_by_reference                  14679 ms
not ok 249   + partition_by_reference                  14681 ms
not ok 250   + partition_by_reference                  17707 ms
not ok 251   + partition_by_reference                  11562 ms
not ok 252   + partition_by_reference                   7619 ms
not ok 253   + partition_by_reference                  15685 ms
not ok 254   + partition_by_reference                  17707 ms
not ok 255   + partition_by_reference                  16713 ms
not ok 256   + partition_by_reference                  17707 ms
not ok 257   + partition_by_reference                  11560 ms
# parallel group (18 tests):  partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
not ok 258   + partition_by_reference                  12867 ms
# (test process exited with exit code 2)
not ok 259   + partition_by_reference                  12866 ms
# (test process exited with exit code 2)
not ok 260   + partition_by_reference                  12867 ms
# (test process exited with exit code 2)
not ok 261   + partition_by_reference                  12866 ms
# (test process exited with exit code 2)
not ok 262   + partition_by_reference                  12866 ms
# (test process exited with exit code 2)
not ok 263   + partition_by_reference                  12866 ms
# (test process exited with exit code 2)
not ok 264   + partition_by_reference                  12866 ms
# (test process exited with exit code 2)
not ok 265   + partition_by_reference                  12865 ms
# (test process exited with exit code 2)
not ok 266   + partition_by_reference                  12865 ms
# (test process exited with exit code 2)
not ok 267   + partition_by_reference                  12866 ms
# (test process exited with exit code 2)
not ok 268   + partition_by_reference                  12865 ms
# (test process exited with exit code 2)
not ok 269   + partition_by_reference                  12865 ms
# (test process exited with exit code 2)
not ok 270   + partition_by_reference                  12864 ms
# (test process exited with exit code 2)
not ok 271   + partition_by_reference                  12863 ms
# (test process exited with exit code 2)
not ok 272   + partition_by_reference                  12862 ms
# (test process exited with exit code 2)
not ok 273   + partition_by_reference                  12862 ms
# (test process exited with exit code 2)
not ok 274   + partition_by_reference                  12861 ms
# (test process exited with exit code 2)
not ok 275   + partition_by_reference                  12861 ms
# (test process exited with exit code 2)


Фильтруем доступные кордампы по дате

$ sudo coredumpctl list | grep 2025-10-13

on 2025-10-13 09:15:01 MSK  25629 1000 1000 SIGSEGV present  /build/42a18590e80c411c6698c7ef8dee53953786008e/ref-sched-last/Server/bin/postgres     100.5M

$ coredumpctl gdb 25629
(gdb) bt

To make this setting permanent, add 'set debuginfod enabled on' to .gdbinit.
Downloading separate debug info for /lib64/libz.so.1
[Thread debugging using libthread_db enabled]                                                                                                                                                                                                                                                           
Using host libthread_db library "/lib64/libthread_db.so.1".
Core was generated by `/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/42a18590e80c411c6698c7ef8dee53953786008e/ref-sched-last/Code/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/42a18590e80c411c6698c7ef8dee53953786008e/ref-sched-last/Code/../Server/bin/postgres '' '' '' '' '' '' '''.
Program terminated with signal SIGSEGV, Segmentation fault.
#0  0x0000000000c23bf4 in WriteCrashQueries (fd=38) at crash_queries.c:265
265                     crash_write1(queryDesc->sourceText);
(gdb) bt
#0  0x0000000000c23bf4 in WriteCrashQueries (fd=38) at crash_queries.c:265
#1  0x0000000000c21580 in onCrash (fd=38) at crash_info.c:154
#2  0x0000000000c2086e in CrashInfoSignalHandler (sig_num=11, info=0x31979170, ptr=0x31979040) at crash_handler.c:575
#3  <signal handler called>
#4  0x00000000008c00c2 in get_child_partindex_by_parent_part_oid (child_partdesc=0x31ae0310, parent_part_oid=53258) at partdesc.c:547
#5  0x00000000008c0169 in get_child_partindex_by_parent_partindex (child_partdesc=0x31ae0310, parent_partdesc=0x31ab7fe8, parent_partindex=2) at partdesc.c:581
#6  0x00000000008c57e7 in add_child_partindexes (bound_offsets=0x0, child_partdesc=0x31ae0310, parent_partdesc=0x31ab7fe8, parent_partindex=2) at partprune.c:3482
#7  0x00000000008c5dd4 in get_matching_reference_bounds_recursive (root=0x31ad02c8, parent_rel_oid=53097, top_parent_rel_oid=53097, parent_idx_attnum=0x7fffd9206ab0, parent_idx_nattrs=2, child_partdesc=0x31ae0310, opstrategy=3, values=0x7fffd9206b40, nvalues=2, partsupfunc=0x31af7548, 
    nullkeys=0x0) at partprune.c:3719
#8  0x00000000008c58bb in get_matching_reference_bounds (context=0x7fffd9206d30, opstrategy=3, values=0x7fffd9206b40, nvalues=2, partsupfunc=0x31af7548, nullkeys=0x0) at partprune.c:3531
#9  0x00000000008c66f9 in perform_pruning_base_step (context=0x7fffd9206d30, opstep=0x31af8418) at partprune.c:4003
#10 0x00000000008c16a1 in get_matching_partitions (context=0x7fffd9206d30, pruning_steps=0x31af8468) at partprune.c:871
#11 0x00000000008c15c0 in prune_append_rel_partitions (rel=0x31acff68) at partprune.c:823
#12 0x00000000008938b0 in expand_partitioned_rtentry (root=0x31ad02c8, relinfo=0x31acff68, parentrte=0x31942098, parentRTindex=1, parentrel=0x7fe228fe1cf0, parent_updatedCols=0x0, top_parentrc=0x0, lockmode=1) at inherit.c:362
#13 0x000000000089327b in expand_inherited_rtentry (root=0x31ad02c8, rel=0x31acff68, rte=0x31942098, rti=1) at inherit.c:157
#14 0x000000000085965d in add_other_rels_to_query (root=0x31ad02c8) at initsplan.c:215
#15 0x0000000000860545 in query_planner (root=0x31ad02c8, qp_callback=0x8668db <standard_qp_callback>, qp_extra=0x7fffd9207070) at planmain.c:276
#16 0x00000000008630fa in grouping_planner (root=0x31ad02c8, tuple_fraction=0, setops=0x0) at planner.c:1626
#17 0x0000000000862846 in subquery_planner (glob=0x31acf948, parse=0x31941e88, parent_root=0x0, hasRecursion=false, tuple_fraction=0, setops=0x0, si=...) at planner.c:1197
#18 0x0000000000860ca7 in standard_planner (parse=0x31941e88, query_string=0x31940870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2026-12-01' AND extra = 514;", cursorOptions=2048, boundParams=0x0) at planner.c:457
#19 0x00000000008609d4 in planner (parse=0x31941e88, query_string=0x31940870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2026-12-01' AND extra = 514;", cursorOptions=2048, boundParams=0x0) at planner.c:310
#20 0x00000000009d0376 in pg_plan_query_ext (querytree=0x31941e88, query_string=0x31940870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2026-12-01' AND extra = 514;", cursorOptions=2048, boundParams=0x0, queryEnv=0x0) at postgres.c:1037
#21 0x000000000062d9ad in standard_ExplainOneQuery (query=0x31941e88, cursorOptions=2048, into=0x0, es=0x31acf6a8, queryString=0x31940870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2026-12-01' AND extra = 514;", params=0x0, queryEnv=0x0)
    at explain.c:509
#22 0x000000000062d823 in ExplainOneQuery (query=0x31941e88, cursorOptions=2048, into=0x0, es=0x31acf6a8, pstate=0x31ae0cc8, params=0x0) at explain.c:468
#23 0x000000000062d47d in ExplainQuery (pstate=0x31ae0cc8, stmt=0x31941cc8, params=0x0, dest=0x31ae0c38) at explain.c:366
#24 0x00000000009e1c7b in standard_ProcessUtility (pstmt=0x31941d78, queryString=0x31940870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2026-12-01' AND extra = 514;", readOnlyTree=false, context=PROCESS_UTILITY_TOPLEVEL, params=0x0, queryEnv=0x0, 
    dest=0x31ae0c38, qc=0x7fffd9207ad0) at utility.c:934
#25 0x00000000009e140e in ProcessUtility (pstmt=0x31941d78, queryString=0x31940870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2026-12-01' AND extra = 514;", readOnlyTree=false, context=PROCESS_UTILITY_TOPLEVEL, params=0x0, queryEnv=0x0, 
    dest=0x31ae0c38, qc=0x7fffd9207ad0) at utility.c:585
#26 0x00000000009db527 in PortalRunUtility (portal=0x319fec90, pstmt=0x31941d78, isTopLevel=true, setHoldSnapshot=true, dest=0x31ae0c38, qc=0x7fffd9207ad0) at pquery.c:1238
#27 0x00000000009db13c in FillPortalStore (portal=0x319fec90, isTopLevel=true) at pquery.c:1085
#28 0x00000000009da991 in PortalRun (portal=0x319fec90, count=9223372036854775807, isTopLevel=true, dest=0x31ab5228, altdest=0x31ab5228, qc=0x7fffd9207d60) at pquery.c:796
#29 0x00000000009d0d04 in exec_simple_query (query_string=0x31940870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2026-12-01' AND extra = 514;") at postgres.c:1524
#30 0x00000000009d6b99 in PostgresMain (dbname=0x319873e0 "regression", username=0x319873c8 "jomikk") at postgres.c:5623
#31 0x00000000009ccaac in BackendMain (startup_data=0x7fffd9208188 "", startup_data_len=4) at backend_startup.c:118
#32 0x00000000008d436b in postmaster_child_launch (child_type=B_BACKEND, child_slot=21, startup_data=0x7fffd9208188 "", startup_data_len=4, client_sock=0x7fffd92081c0) at launch_backend.c:293
#33 0x00000000008da992 in BackendStartup (client_sock=0x7fffd92081c0) at postmaster.c:3648
#34 0x00000000008d7d5a in ServerLoop () at postmaster.c:1770
#35 0x00000000008d76fc in PostmasterMain (argc=8, argv=0x31934d10) at postmaster.c:1458
#36 0x0000000000776584 in main (argc=8, argv=0x31934d10) at main.c:235
(gdb) 


$ vi src/test/regress/log

2025-10-13 09:15:00.050 MSK client backend[25621] pg_regress/partition_by_reference STATEMENT:  ALTER TABLE orders_parent ATTACH PARTITION orders FOR VALUES FROM ('2026-01-01', 1) TO ('2027-01-01', 600);
2025-10-13 09:15:00.050 MSK client backend[25619] pg_regress/partition_by_reference LOG:  process 25619 acquired ShareUpdateExclusiveLock on relation 53110 of database 16384 after 6039.659 ms
2025-10-13 09:15:00.050 MSK client backend[25619] pg_regress/partition_by_reference STATEMENT:  ALTER TABLE orders_parent ATTACH PARTITION orders FOR VALUES FROM ('2026-01-01', 1) TO ('2027-01-01', 600);
2025-10-13 09:15:00.054 MSK client backend[25628] pg_regress/partition_by_reference LOG:  process 25628 still waiting for AccessExclusiveLock on relation 53110 of database 16384 after 1000.169 ms
2025-10-13 09:15:00.054 MSK client backend[25628] pg_regress/partition_by_reference DETAIL:  Process holding the lock: 25619. Wait queue: 25626, 25635, 25630, 25637, 25638, 25640, 25634, 25623, 25633, 25628, 25636, 25627, 25621.
2025-10-13 09:15:00.054 MSK client backend[25628] pg_regress/partition_by_reference STATEMENT:  DROP TABLE orders_parent;
2025-10-13 09:15:01.032 MSK client backend[25636] pg_regress/partition_by_reference LOG:  process 25636 still waiting for AccessExclusiveLock on relation 53110 of database 16384 after 1000.043 ms
2025-10-13 09:15:01.032 MSK client backend[25636] pg_regress/partition_by_reference DETAIL:  Process holding the lock: 25619. Wait queue: 25626, 25635, 25630, 25637, 25638, 25640, 25634, 25623, 25633, 25628, 25636, 25627, 25621.
2025-10-13 09:15:01.032 MSK client backend[25636] pg_regress/partition_by_reference STATEMENT:  DROP TABLE orders_parent;
2025-10-13 09:15:01.038 MSK client backend[25627] pg_regress/partition_by_reference LOG:  process 25627 still waiting for AccessExclusiveLock on relation 53110 of database 16384 after 1000.052 ms
2025-10-13 09:15:01.038 MSK client backend[25627] pg_regress/partition_by_reference DETAIL:  Process holding the lock: 25619. Wait queue: 25626, 25635, 25630, 25637, 25638, 25640, 25634, 25623, 25633, 25628, 25636, 25627, 25621.
2025-10-13 09:15:01.038 MSK client backend[25627] pg_regress/partition_by_reference STATEMENT:  DROP TABLE orders_parent;
2025-10-13 09:15:01.050 MSK client backend[25621] pg_regress/partition_by_reference LOG:  process 25621 still waiting for AccessExclusiveLock on relation 53110 of database 16384 after 1000.055 ms
2025-10-13 09:15:01.050 MSK client backend[25621] pg_regress/partition_by_reference DETAIL:  Process holding the lock: 25619. Wait queue: 25626, 25635, 25630, 25637, 25638, 25640, 25634, 25623, 25633, 25628, 25636, 25627, 25621.
2025-10-13 09:15:01.050 MSK client backend[25621] pg_regress/partition_by_reference STATEMENT:  DROP TABLE orders_parent;
2025-10-13 09:15:01.051 MSK client backend[25619] pg_regress/partition_by_reference LOG:  process 25619 still waiting for AccessExclusiveLock on relation 53097 of database 16384 after 1000.044 ms
2025-10-13 09:15:01.051 MSK client backend[25619] pg_regress/partition_by_reference DETAIL:  Process holding the lock: 25629. Wait queue: 25619, 25631, 25639, 25632.
2025-10-13 09:15:01.051 MSK client backend[25619] pg_regress/partition_by_reference STATEMENT:  ALTER TABLE orders_parent ATTACH PARTITION orders FOR VALUES FROM ('2026-01-01', 1) TO ('2027-01-01', 600);
2025-10-13 09:15:01.052 MSK client backend[25631] pg_regress/partition_by_reference LOG:  process 25631 still waiting for AccessShareLock on relation 53097 of database 16384 after 1000.036 ms
2025-10-13 09:15:01.052 MSK client backend[25631] pg_regress/partition_by_reference DETAIL:  Process holding the lock: 25629. Wait queue: 25619, 25631, 25639, 25632.
2025-10-13 09:15:01.052 MSK client backend[25631] pg_regress/partition_by_reference STATEMENT:  SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2026-04-15' AND extra = 112;
2025-10-13 09:15:01.053 MSK client backend[25639] pg_regress/partition_by_reference LOG:  process 25639 still waiting for AccessShareLock on relation 53097 of database 16384 after 1000.080 ms
2025-10-13 09:15:01.053 MSK client backend[25639] pg_regress/partition_by_reference DETAIL:  Process holding the lock: 25629. Wait queue: 25619, 25631, 25639, 25632.
2025-10-13 09:15:01.053 MSK client backend[25639] pg_regress/partition_by_reference STATEMENT:  SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2026-04-15' AND extra = 112;
2025-10-13 09:15:01.060 MSK client backend[25632] pg_regress/partition_by_reference LOG:  process 25632 still waiting for AccessShareLock on relation 53097 of database 16384 after 1000.072 ms
2025-10-13 09:15:01.060 MSK client backend[25632] pg_regress/partition_by_reference DETAIL:  Process holding the lock: 25629. Wait queue: 25619, 25631, 25639, 25632.
2025-10-13 09:15:01.060 MSK client backend[25632] pg_regress/partition_by_reference STATEMENT:  EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2026-04-15' AND extra = 112;
2025-10-13 09:15:01.483 MSK postmaster[23759] LOG:  client backend (PID 25629) was terminated by signal 11: Segmentation fault
2025-10-13 09:15:01.483 MSK postmaster[23759] DETAIL:  Failed process was running: EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2026-12-01' AND extra = 514;
2025-10-13 09:15:01.483 MSK postmaster[23759] LOG:  terminating any other active server processes
2025-10-13 09:15:01.489 MSK postmaster[23759] LOG:  all server processes terminated; reinitializing
2025-10-13 09:15:01.511 MSK postmaster[23759] LOG:  Start CFS version 0.55 supported compression algorithms pglz,zlib GC enabled
2025-10-13 09:15:01.512 MSK startup[25686] LOG:  database system was interrupted; last known up at 2025-10-13 09:14:28 MSK
2025-10-13 09:15:01.512 MSK startup[25686] LOG:  database system was not properly shut down; automatic recovery in progress
2025-10-13 09:15:01.514 MSK startup[25686] LOG:  redo starts at 0/26CB0578
```

```bash
# Контроль после исправления

# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk; 

make -s clean distclean

do-git up COMMIT='ref-QA3' NODE=ref-sched-QA3-istch \
          PORT=13785 \
          PATCH='prep' \
          CC='/usr/bin/gcc' \
          CFLAGS='-std=gnu17' \
          CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-cassert --with-icu --enable-crash-info --with-libunwind'
          
# Base server 
do-node prefix stop delete all check install

# make -s -k check

# Extensions of server
do-make -C contrib all check install
# Launch
do-node init start status installcheck PGUSER=test


echo; echo "> $(id -un)"; echo;
```

```bash
# Link 2d80f1fa-e36f-4f4b-81b9-a750d339ab4a

# ssh tstfrm5
# cd /pgpro/i.mikhaylovskiy/pg-tests

# ssh tstfrm5
#
#cd /pgpro/i.mikhaylovskiy/pg-tests

# или так:
# ssh -t tstfrm5 "cd /pgpro/i.mikhaylovskiy/pg-tests && bash"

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

git checkout -B build 42a18590e80c411c6698c7ef8dee53953786008e



make -f git.mk -s add-node configure-node commit checkout-node \
          COMMIT='ref-last' NODE=ref-sched-last \
          PORT=13785 \
          PATCH='prep' \
          CC='gcc' \
          CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-cassert --with-icu';

cd "build/$(git rev-parse HEAD)/$(cat .node)/Code"; 

make -f node.mk -s prefix stop delete all

# Добавили 
# ----------
# Partition by reference group of parallel tests
#
# The stats test resets stats, so nothing else needing stats access can be in
# this group.
# ----------
make -k check

cd src/test/regress && mc 
# add to parallel_schedule
```

```text
# ----------
# Partition by reference group of parallel tests
#
# The stats test resets stats, so nothing else needing stats access can be in
# this group.
# ----------
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
```

```bash
cd ~/pgpro/postgrespro/ && cd "build/$(git rev-parse HEAD)/$(cat .node)/Code"; 

# run
for item in $(seq 10);
do
 echo "Item: ${item}";
 make -k -s check;
done
```






```bash
echo "=== Диагностика systemd-coredump ==="
echo "1. Пакет:"
rpm -q systemd-coredump 2>/dev/null || echo "❌ Не установлен"
echo "2. Служба:"
systemctl is-active systemd-coredump.socket && echo "✅ Активна" || echo "❌ Неактивна"
echo "3. Core pattern:"
cat /proc/sys/kernel/core_pattern
echo "4. Лимит core dump:"
ulimit -c
echo "5. Существующие core dump:"
coredumpctl list | wc -l
echo "6. Конфигурация:"
systemd-analyze cat-config systemd/coredump.conf | grep -v "^#"
```

Делаем стандартную сборку, только с --enable-debug --enable-tap-tests
Запускаем некоторое расписание, перемешиваем регрессионные тесты
в директории сборки ПГ. 
Можно запускать наборы тестов параллельно, например:

src/test/regress/parallel_schedule:

test: partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference

После провала

```text
# parallel group (18 tests):  predicate hash_part reloptions partition_info explain security_officer compression memoize partition_merge partition_split partition_aggregate tuplesort partition_prune stats partition_join indexing partition_by_reference partition_by_reference
not ok 219   + partition_by_reference                   3770 ms
# (test process exited with exit code 2)
not ok 220   + partition_by_reference                   3772 ms
# (test process exited with exit code 2)
ok 221       + partition_merge                           547 ms
ok 222       + partition_split                           771 ms
ok 223       + partition_join                           1337 ms
ok 224       + partition_prune                          1213 ms
ok 225       + reloptions                                 80 ms
ok 226       + hash_part                                  66 ms
ok 227       + indexing                                 1590 ms
ok 228       + partition_aggregate                      1029 ms
ok 229       + partition_info                            114 ms
ok 230       + tuplesort                                1188 ms
ok 231       + explain                                   134 ms
ok 232       + compression                               221 ms
ok 233       + memoize                                   223 ms
ok 234       + stats                                    1252 ms
ok 235       + predicate                                  29 ms
ok 236       + security_officer                          138 ms
# parallel group (2 tests):  partition_by_reference partition_by_reference
not ok 237   + partition_by_reference                      8 ms
# (test process exited with exit code 2)
not ok 238   + partition_by_reference                      5 ms
```

план теста:

```bash
echo "Количество существующих core dump'ов: $(coredumpctl list | wc -l)"

# Фильтруем доступные кордампы по дате
sudo coredumpctl list | grep 2025-10-10


```


```bash
make -s -k check || coredumpctl gdb
```
при первом запуске может появиться вопрос:

```text
Enable debuginfod for this session? (y or [n]) 
```
отвечаем y для установки Debuginfod - это система для автоматической загрузки отладочных символов по требованию.

Тогда:

  GDB пытается автоматически скачать отладочные символы

  Не нужно вручную искать debuginfo пакеты

  Символы загружаются кэшируются локально

При этом загружаются:
 
  Отладочные символы (debuginfo)

  Исходный код для отображения в GDB

  Информация о бинарных файлах

Помогает вместо ручной установки:

sudo dnf debuginfo-install glibc



Егор Чиндяскин (10.10.2025 11:56):
не падение сервера, это провал теста

Егор Чиндяскин (10.10.2025 11:56):
Поэтому новой коры нет

Егор Чиндяскин (10.10.2025 11:57):
когда во время тестов падает сервер, он так и пишет exit code 2

Егор Чиндяскин (10.10.2025 11:57):
Под упавшим тестом

Егор Чиндяскин (10.10.2025 11:58):
и в regression.diffs он пишет server closed the connection


```test

src/test/regress/parallel_schedule

# ----------
# Another group of parallel tests
#
# The stats test resets stats, so nothing else needing stats access can be in
# this group.
# ----------
test: partition_by_reference partition_merge partition_split partition_join partition_prune reloptions hash_part indexing partition_aggregate partition_info tuplesort explain compression memoize stats predicate security_officer

# ----------
# Another group of parallel tests 2
#
# The stats test resets stats, so nothing else needing stats access can be in
# this group.
# ----------
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
test: partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference


make -k -s check

# parallel group (9 tests):  partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
not ok 240   + partition_by_reference                   5818 ms
not ok 241   + partition_by_reference                   5819 ms
not ok 242   + partition_by_reference                   5818 ms
not ok 243   + partition_by_reference                   5815 ms
not ok 244   + partition_by_reference                   5815 ms
not ok 245   + partition_by_reference                   5792 ms
not ok 246   + partition_by_reference                   5817 ms
not ok 247   + partition_by_reference                   5816 ms
not ok 248   + partition_by_reference                   5815 ms
# parallel group (9 tests):  partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
not ok 249   + partition_by_reference                   6890 ms
# (test process exited with exit code 2)
not ok 250   + partition_by_reference                   6891 ms
# (test process exited with exit code 2)
not ok 251   + partition_by_reference                   6937 ms
# (test process exited with exit code 2)
not ok 252   + partition_by_reference                   6891 ms
# (test process exited with exit code 2)
not ok 253   + partition_by_reference                   6891 ms
# (test process exited with exit code 2)
not ok 254   + partition_by_reference                   6885 ms
# (test process exited with exit code 2)
not ok 255   + partition_by_reference                   6889 ms
# (test process exited with exit code 2)
not ok 256   + partition_by_reference                   6888 ms
# (test process exited with exit code 2)
not ok 257   + partition_by_reference                   6889 ms
# (test process exited with exit code 2)
# parallel group (9 tests):  partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
not ok 258   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 259   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 260   + partition_by_reference                      5 ms
# (test process exited with exit code 2)
not ok 261   + partition_by_reference                      5 ms
# (test process exited with exit code 2)
not ok 262   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 263   + partition_by_reference                      6 ms
# (test process exited with exit code 2)
not ok 264   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 265   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 266   + partition_by_reference                      5 ms
# (test process exited with exit code 2)
# parallel group (9 tests):  partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
not ok 267   + partition_by_reference                      5 ms
# (test process exited with exit code 2)
not ok 268   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 269   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 270   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 271   + partition_by_reference                      3 ms
# (test process exited with exit code 2)
not ok 272   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 273   + partition_by_reference                      5 ms
# (test process exited with exit code 2)
not ok 274   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 275   + partition_by_reference                      2 ms
# (test process exited with exit code 2)
# parallel group (9 tests):  partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
not ok 276   + partition_by_reference                      6 ms
# (test process exited with exit code 2)
not ok 277   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 278   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 279   + partition_by_reference                      6 ms
# (test process exited with exit code 2)
not ok 280   + partition_by_reference                      5 ms
# (test process exited with exit code 2)
not ok 281   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 282   + partition_by_reference                      6 ms
# (test process exited with exit code 2)
not ok 283   + partition_by_reference                      5 ms
# (test process exited with exit code 2)
not ok 284   + partition_by_reference                      6 ms
# (test process exited with exit code 2)
# parallel group (9 tests):  partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference partition_by_reference
not ok 285   + partition_by_reference                      6 ms
# (test process exited with exit code 2)
not ok 286   + partition_by_reference                      7 ms
# (test process exited with exit code 2)
not ok 287   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 288   + partition_by_reference                      6 ms
# (test process exited with exit code 2)
not ok 289   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 290   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
not ok 291   + partition_by_reference                      6 ms
# (test process exited with exit code 2)
not ok 292   + partition_by_reference                      6 ms
# (test process exited with exit code 2)
not ok 293   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
# parallel group (2 tests):  oidjoins event_trigger
ok 294       + oidjoins                                  331 ms
ok 295       + event_trigger                             364 ms
ok 296       - event_trigger_login                        31 ms
ok 297       - fast_default                              180 ms
ok 298       - pg_catalog_toast1                       13294 ms
ok 299       - tablespace                                819 ms
1..299
# 54 of 299 tests failed.
# The differences that caused some tests to fail can be viewed in the file "/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/42a18590e80c411c6698c7ef8dee53953786008e/ref-sched-last/Code/src/test/regress/regression.diffs".
# A copy of the test summary that you see above is saved in the file "/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/42a18590e80c411c6698c7ef8dee53953786008e/ref-sched-last/Code/src/test/regress/regression.out".
make[1]: *** [GNUmakefile:118: check] Error 1
make: *** [GNUmakefile:81: check] Error 2
jomikk@fedora:Code$ 
jomikk@fedora:Code$ 
jomikk@fedora:Code$ 
jomikk@fedora:Code$ 
jomikk@fedora:Code$ make -k -s check
# +++ regress check in src/test/regress +++
# initializing database system by copying initdb template
# using temp instance on port 65312 with PID 46699
ok 1         - test_setup                                268 ms
# parallel group (20 tests):  name oid varchar int4 int2 text regproc money int8 pg_lsn txid char float8 boolean float4 uuid enum bit numeric rangetypes
ok 2         + boolean                                    63 ms
ok 3         + char                                       54 ms
ok 4         + name                                       24 ms
ok 5         + varchar                                    32 ms
ok 6         + text                                       41 ms
ok 7         + int2                                       40 ms
ok 8         + int4                                       38 ms
ok 9         + int8                                       51 ms
ok 10        + oid                                        27 ms
ok 11        + float4                                     77 ms
ok 12        + float8                                     59 ms
ok 13        + bit                                        91 ms
ok 14        + numeric                                   302 ms
ok 15        + txid                                       53 ms
ok 16        + uuid                                       82 ms
ok 17        + enum                                       89 ms
ok 18        + money                                      48 ms
ok 19        + rangetypes                                385 ms
ok 20        + pg_lsn                                     50 ms
ok 21        + regproc                                    43 ms
# parallel group (20 tests):  md5 line lseg circle path point time macaddr numerology timetz macaddr8 inet date interval strings polygon box multirangetypes timestamp timestamptz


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
#3  <signal handler called>
#4  0x00000000008c00c2 in get_child_partindex_by_parent_part_oid (child_partdesc=0x2be96e00, parent_part_oid=51858) at partdesc.c:547
#5  0x00000000008c0169 in get_child_partindex_by_parent_partindex (child_partdesc=0x2be96e00, parent_partdesc=0x2be97618, parent_partindex=4) at partdesc.c:581
#6  0x00000000008c57e7 in add_child_partindexes (bound_offsets=0x0, child_partdesc=0x2be96e00, parent_partdesc=0x2be97618, parent_partindex=4) at partprune.c:3482
#7  0x00000000008c604d in get_matching_reference_bounds_recursive (root=0x2bf129a8, parent_rel_oid=51656, top_parent_rel_oid=51656, parent_idx_attnum=0x7ffd610cae20, parent_idx_nattrs=2, child_partdesc=0x2be96e00, opstrategy=3, values=0x7ffd610caeb0, nvalues=2, partsupfunc=0x2be94a08, 
    nullkeys=0x0) at partprune.c:3780
#8  0x00000000008c58bb in get_matching_reference_bounds (context=0x7ffd610cb0a0, opstrategy=3, values=0x7ffd610caeb0, nvalues=2, partsupfunc=0x2be94a08, nullkeys=0x0) at partprune.c:3531
#9  0x00000000008c66f9 in perform_pruning_base_step (context=0x7ffd610cb0a0, opstep=0x2be95c88) at partprune.c:4003
#10 0x00000000008c16a1 in get_matching_partitions (context=0x7ffd610cb0a0, pruning_steps=0x2be95cd8) at partprune.c:871
#11 0x00000000008c15c0 in prune_append_rel_partitions (rel=0x2bf12648) at partprune.c:823
#12 0x00000000008938b0 in expand_partitioned_rtentry (root=0x2bf129a8, relinfo=0x2bf12648, parentrte=0x2bd23098, parentRTindex=1, parentrel=0x7fdcb49f82c8, parent_updatedCols=0x0, top_parentrc=0x0, lockmode=1) at inherit.c:362
#13 0x000000000089327b in expand_inherited_rtentry (root=0x2bf129a8, rel=0x2bf12648, rte=0x2bd23098, rti=1) at inherit.c:157
#14 0x000000000085965d in add_other_rels_to_query (root=0x2bf129a8) at initsplan.c:215
#15 0x0000000000860545 in query_planner (root=0x2bf129a8, qp_callback=0x8668db <standard_qp_callback>, qp_extra=0x7ffd610cb3e0) at planmain.c:276
#16 0x00000000008630fa in grouping_planner (root=0x2bf129a8, tuple_fraction=0, setops=0x0) at planner.c:1626
#17 0x0000000000862846 in subquery_planner (glob=0x2bf12028, parse=0x2bd22e88, parent_root=0x0, hasRecursion=false, tuple_fraction=0, setops=0x0, si=...) at planner.c:1197
#18 0x0000000000860ca7 in standard_planner (parse=0x2bd22e88, query_string=0x2bd21870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2025-01-01' AND extra = 1;", cursorOptions=2048, boundParams=0x0) at planner.c:457
#19 0x00000000008609d4 in planner (parse=0x2bd22e88, query_string=0x2bd21870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2025-01-01' AND extra = 1;", cursorOptions=2048, boundParams=0x0) at planner.c:310
#20 0x00000000009d0376 in pg_plan_query_ext (querytree=0x2bd22e88, query_string=0x2bd21870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2025-01-01' AND extra = 1;", cursorOptions=2048, boundParams=0x0, queryEnv=0x0) at postgres.c:1037
#21 0x000000000062d9ad in standard_ExplainOneQuery (query=0x2bd22e88, cursorOptions=2048, into=0x0, es=0x2bf11d88, queryString=0x2bd21870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2025-01-01' AND extra = 1;", params=0x0, queryEnv=0x0)
    at explain.c:509
#22 0x000000000062d823 in ExplainOneQuery (query=0x2bd22e88, cursorOptions=2048, into=0x0, es=0x2bf11d88, pstate=0x2bea70a8, params=0x0) at explain.c:468
#23 0x000000000062d47d in ExplainQuery (pstate=0x2bea70a8, stmt=0x2bd22cc8, params=0x0, dest=0x2bea7018) at explain.c:366
#24 0x00000000009e1c7b in standard_ProcessUtility (pstmt=0x2bd22d78, queryString=0x2bd21870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2025-01-01' AND extra = 1;", readOnlyTree=false, context=PROCESS_UTILITY_TOPLEVEL, params=0x0, queryEnv=0x0, 
    dest=0x2bea7018, qc=0x7ffd610cbe40) at utility.c:934
#25 0x00000000009e140e in ProcessUtility (pstmt=0x2bd22d78, queryString=0x2bd21870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2025-01-01' AND extra = 1;", readOnlyTree=false, context=PROCESS_UTILITY_TOPLEVEL, params=0x0, queryEnv=0x0, 
    dest=0x2bea7018, qc=0x7ffd610cbe40) at utility.c:585
#26 0x00000000009db527 in PortalRunUtility (portal=0x2bddfc90, pstmt=0x2bd22d78, isTopLevel=true, setHoldSnapshot=true, dest=0x2bea7018, qc=0x7ffd610cbe40) at pquery.c:1238
#27 0x00000000009db13c in FillPortalStore (portal=0x2bddfc90, isTopLevel=true) at pquery.c:1085
#28 0x00000000009da991 in PortalRun (portal=0x2bddfc90, count=9223372036854775807, isTopLevel=true, dest=0x2bedba00, altdest=0x2bedba00, qc=0x7ffd610cc0d0) at pquery.c:796
#29 0x00000000009d0d04 in exec_simple_query (query_string=0x2bd21870 "EXPLAIN (COSTS OFF) SELECT tableoid::regclass, * FROM order_items WHERE order_date = '2025-01-01' AND extra = 1;") at postgres.c:1524
#30 0x00000000009d6b99 in PostgresMain (dbname=0x2bd683e0 "regression", username=0x2bd683c8 "jomikk") at postgres.c:5623
#31 0x00000000009ccaac in BackendMain (startup_data=0x7ffd610cc4f8 "", startup_data_len=4) at backend_startup.c:118
#32 0x00000000008d436b in postmaster_child_launch (child_type=B_BACKEND, child_slot=18, startup_data=0x7ffd610cc4f8 "", startup_data_len=4, client_sock=0x7ffd610cc530) at launch_backend.c:293
#33 0x00000000008da992 in BackendStartup (client_sock=0x7ffd610cc530) at postmaster.c:3648
#34 0x00000000008d7d5a in ServerLoop () at postmaster.c:1770
#35 0x00000000008d76fc in PostmasterMain (argc=8, argv=0x2bd15d10) at postmaster.c:1458
#36 0x0000000000776584 in main (argc=8, argv=0x2bd15d10) at main.c:235


```




## Report

date 

#### Location  b1bb1c0b-142f-45b0-aafe-554f78046cfa

```text
# +++ tap check in src/test/cfs +++
t/001_cfs.pl ...................... ok     
t/002_freespacemap.pl ............. ok   
t/003_movedb.pl ................... ok   
t/004_dbsize.pl ................... ok   
t/005_start_gc.pl ................. ok   
t/006_gc_ftruncate.pl ............. ok   
t/007_db_in_ts.pl ................. ok   
t/008_gc_respond_time.pl .......... ok   
t/009_correct_on_quick_extend.pl .. ok   
t/010_cfs_pg_rewind.pl ............ 1/14 
#   Failed test 'Running backup of master'
#   at t/010_cfs_pg_rewind.pl line 81.
# Looks like your test exited with 2 just after 3.
t/010_cfs_pg_rewind.pl ............ Dubious, test returned 2 (wstat 512, 0x200)
Failed 12/14 subtests 
t/011_cfs_pg_rewind_gc.pl ......... 1/7 
#   Failed test 'Running backup of master to create replica'
#   at t/011_cfs_pg_rewind_gc.pl line 100.
# Looks like your test exited with 2 just after 1.
t/011_cfs_pg_rewind_gc.pl ......... Dubious, test returned 2 (wstat 512, 0x200)
Failed 7/7 subtests 
t/012_cfs_single_user.pl .......... ok   

Test Summary Report
-------------------
t/010_cfs_pg_rewind.pl          (Wstat: 512 (exited 2) Tests: 3 Failed: 1)
  Failed test:  3
  Non-zero exit status: 2
  Parse errors: Bad plan.  You planned 14 tests but ran 3.
t/011_cfs_pg_rewind_gc.pl       (Wstat: 512 (exited 2) Tests: 1 Failed: 1)
  Failed test:  1
  Non-zero exit status: 2
  Parse errors: Bad plan.  You planned 7 tests but ran 1.
Files=12, Tests=47, 116 wallclock secs ( 0.04 usr  0.01 sys +  1.62 cusr  2.69 csys =  4.36 CPU)
Result: FAIL
make[2]: *** [Makefile:8: check] Error 1
make[1]: *** [Makefile:66: check-cfs-recurse] Error 2
make: *** [GNUmakefile:83: check-world-src/test-recurse] Error 2
```

Q.v.: https://jira.postgrespro.ru/browse/PGPRO-14863

в работе по 13785 совместно с Егором, 
пока вроде ничего не находится больше, далее будет 14650 на близкую тему.

#### Location 34336f24-a9e4-44fc-adf9-7cdfa4600469

```text
# +++ tap install-check in contrib/pgpro_gbtree +++
t/001_gbtree_dump.pl ..... ok   
t/002_gbtree_replica.pl .. ok   
t/003_gbtree_mvcc.pl ..... ok    
All tests successful.
Files=3, Tests=20,  4 wallclock secs ( 0.02 usr  0.00 sys +  1.49 cusr  0.86 csys =  2.37 CPU)
Result: PASS
gmake: Leaving directory '/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/64a32044531175f5ae73a50a6f51f15eaf5a2348/vlg-ci-pgpro_gbtree/Code/contrib/pgpro_gbtree'
waiting for server to shut down..... done
server stopped
jomikk@fedora:Code$ END="$(date +%s).$(date +%9N)"
jomikk@fedora:Code$ grep VALGRINDERROR ci_base/postmaster.log
==25194== VALGRINDERROR-BEGIN
```

#### Location 99c74ac9-0e8f-49fa-a927-eff982c6842f

```text
do-make world-bin
/usr/bin/ld: /usr/local/lib/libbacktrace.a(backtrace.o): relocation R_X86_64_32 against `.text' can not be used when making a shared object; recompile with -fPIC
/usr/bin/ld: failed to set dynamic section sizes: bad value
collect2: error: ld returned 1 exit status
make[2]: *** [../../src/Makefile.shlib:261: proxima.so] Error 1
make[1]: *** [Makefile:150: all-proxima-recurse] Error 2
make: *** [GNUmakefile:21: world-bin-contrib-recurse] Error 2
```

Actions after which there is no error:
```bash
cd ~/Development/Repo/github.com/ianlancetaylor/libbacktrace

./configure CFLAGS="-fPIC -O2"
make
sudo make install
```

#### Location 65af2ce8-ee89-4a79-a138-3d5e5fb4e4ad

```text
# 186 of 245 tests failed.
# The differences that caused some tests to fail can be viewed in the file "/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/42a18590e80c411c6698c7ef8dee53953786008e/check-last/Code/src/test/regress/regression.diffs".
# A copy of the test summary that you see above is saved in the file "/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/42a18590e80c411c6698c7ef8dee53953786008e/check-last/Code/src/test/regress/regression.out".
make[1]: *** [GNUmakefile:118: check] Error 1
make[1]: Leaving directory '/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/42a18590e80c411c6698c7ef8dee53953786008e/check-last/Code/src/test/regress'
make: *** [GNUmakefile:81: check] Error 2
```




#### Location 6aba7cdb-041c-4ad7-aab3-9e29a4218690

```text
Running in no-clean mode.  Mistakes will not be cleaned up.
The files belonging to this database system will be owned by user "jomikk".
This user must also own the server process.

initdb: --icu-locale not specified, using lc_collate
Using language tag "en-US" for ICU locale "en_US.UTF-8".
The database cluster will be initialized with this locale configuration:
  locale provider:   icu
  default collation: en-US
  LC_COLLATE:  en_US.UTF-8
  LC_CTYPE:    en_US.UTF-8
  LC_MESSAGES: C
  LC_MONETARY: en_US.UTF-8
  LC_NUMERIC:  en_US.UTF-8
  LC_TIME:     en_US.UTF-8
The default database encoding has accordingly been set to "UTF8".
The default text search configuration will be set to "english".

Data page checksums are enabled.

creating directory /home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/64a32044531175f5ae73a50a6f51f15eaf5a2348/asan-check/Code/tmp_install/initdb-template ... ok
creating subdirectories ... ok
selecting dynamic shared memory implementation ... posix
selecting default "max_connections" ... 20
selecting default "shared_buffers" ... 400kB
selecting default time zone ... Europe/Moscow
creating configuration files ... ok
selecting initial multixact id ... 2422361554944
selecting initial multixact offset ... 3594887626752
selecting initial xid ... 1249835483136
running bootstrap script ... dynahash.c:1021:4: runtime error: call to function string_compare through pointer to incorrect function type 'int (*)(const void *, const void *, unsigned long)'
/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/64a32044531175f5ae73a50a6f51f15eaf5a2348/asan-check/Code/src/backend/utils/hash/dynahash.c:309:37: note: string_compare defined here
SUMMARY: UndefinedBehaviorSanitizer: undefined-behavior dynahash.c:1021:4 
child process was terminated by signal 6: Aborted
initdb: data directory "/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/64a32044531175f5ae73a50a6f51f15eaf5a2348/asan-check/Code/tmp_install/initdb-template" not removed at user's request

```

There is no error with the -fno-sanitize=undefined option.





















