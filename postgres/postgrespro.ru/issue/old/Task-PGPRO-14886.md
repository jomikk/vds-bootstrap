
## Common link.

[Подключение и работа с фермами](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249666465)

[Известные проблемы, мешающие прохождению тестов и регламент работы с ними](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=273856445)

[Ведение тестовой документации (Test Management)](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249683715)

## Task.

PGPRO-14886

Глобальные индексы: поддержка внешних ссылок на глобальный индекс:

[Jira](https://jira.postgrespro.ru/browse/PGPRO-14886),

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

count=3

base_url=$(do-git base-url);

echo; echo "$(date +%s).$(date +%9N)"; do-git base-url-show\
&&  for branch in '14886-ent-17' '14886-ent-master' 'ent-master'; 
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
    
--  14886-ent-17:

gb-1:https://git.postgrespro.ru/pgpro-dev/postgrespro.git/-/commit/cc3c8e325c9f6107cc814dc5e4e2a327cffe82a3
gb-2:https://git.postgrespro.ru/pgpro-dev/postgrespro.git/-/commit/67c713e9799662ed41e66d9d165a87792c6cf26d

--  14886-ent-master:

https://git.postgrespro.ru/pgpro-dev/postgrespro.git/-/commit/88745a134c3378947894f10fb6ec6922af153c79
https://git.postgrespro.ru/pgpro-dev/postgrespro.git/-/commit/2f3537182471c23785481452cdebb45b5d24f9af

-- ent-master
https://git.postgrespro.ru/pgpro-dev/postgrespro.git/-/commit/8aad9955071c22c9fb1b84f583a0fe167b109973
EOF
```

### Patches

```bash
pgpro-git
  go-git
    cat > .patches << EOF

prep:/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/vanilla/0001-Improve-prep_buildtree.patch
vlg:/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/valgrind/valgrind_ent-17.patch

EOF
```

### Sockets

```bash
ss -xlp | grep .s.PGSQL.
```

```bash
ss -tulpn | grep :14886
```

Установка расширений
```bash
cd contrib
make install
```

### Postgres


```bash
# Create node + All tests
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk
       
up-node COMMIT='gb-1' NODE=14886-ent-17 PORT=14886 \
        PATCH='prep' \
        CFLAGS='-std=gnu17' \
        CONFIGURE_PARAMS='--enable-tap-tests --enable-crash-info --with-libunwind'

# Base server         
do-node prefix stop delete all check install

# Extensions of server
# do-make -C contrib all check install
do-node contrib-all
do-make -C contrib check
do-node contrib-install

# Launch
do-node init start status installcheck PGUSER=test

echo; echo "> $(id -un)"; echo;
```


```bash
# Create only node without tests
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk
       
up-node COMMIT='gb-1' NODE=14886-ent-17 \
        PORT=14886 \
        PATCH='prep' \
        CFLAGS='-std=gnu17' \
        CONFIGURE_PARAMS='--enable-tap-tests --enable-crash-info --with-libunwind'

# Base server         
do-node prefix stop delete all install

# Extensions of server
# do-make -C contrib all check install
do-node contrib-all contrib-install

# Launch
do-node init start status

echo; echo "> $(id -un)"; echo;
```


```bash
# Valgrind
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk; 

go-node COMMIT='gb-1' NODE=14886-ent-17; 

do-node prefix patch PATCH='vlg'

# -std=c99, 
do-git pwd-node commit configure-node \
        PORT=14886 \
        CFLAGS='-std=gnu17' \
        CPPFLAGS_='-DUSE_VALGRIND -Og' \
        CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-cassert --with-icu --enable-crash-info --with-libunwind'

# Base server         
do-node prefix stop delete all check install USE_VALGRIND=1

# Extensions of server
do-make -C contrib all check install USE_VALGRIND=1

do-node init start status installcheck PGUSER=test

echo '> jomik'
```


```bash
pgpro-git; go-git; copy-mk;

# -std=c99, 
do-git pwd-node commit configure-node \
        COMMIT=1 NODE=14886-ent-17 
        PORT=14886 
        PATCH=prep \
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
# Create and install the node add contrib. 
# -----------------------------------------------------------------------------
pgpro-git; go-git; copy-mk;
       
up-node COMMIT='gb-1' NODE=14886-ent-17 \
        PORT=14886 \
        PATCH='prep' \
        CFLAGS='-std=gnu17' \
        CONFIGURE_PARAMS='--enable-tap-tests --enable-crash-info --with-libunwind'

# Base server and extensions       
do-node prefix stop delete all install contrib-all contrib-install

# Specific tests
do-make -C contrib/pgpro_gbtree check PROVE_FLAGS='--timer'
do-make -C src/test/cfs check PROVE_FLAGS='--timer'

echo; echo "> $(id -un)"; echo;
```


```bash
pgpro-git; go-git; copy-mk; go-node COMMIT=1 NODE=14886-ent-17; 

# do-make -C src/bin/pg_upgrade check PROVE_FLAGS='--timer'
do-make -C contrib/pgpro_gbtree check PROVE_FLAGS='--timer'
do-make -C src/test/cfs check PROVE_FLAGS='--timer'

```




```bash
pgpro-git; go-git; copy-mk

# checkout checkout-node
# go-node COMMIT=4 NODE=1c-17-14838_0
# go-node COMMIT=5 NODE=1c-17-14838_0_old
go-node COMMIT=1 NODE=14886-ent-17

#do-node add-conf ITEM="log_min_messages = DEBUG5 "

# do-node prefix restart 

do-node stop start psql-x COMMAND="select version(); \
                                   select * from pg_extension; \
                                   create extension pgpro_gbtree; \
                                   select * from pg_extension; \
                                   ;"
```

```bash
pgpro-git; go-git; copy-mk; go-node COMMIT=1 NODE=14886-ent-17

# do-node prefix restart 

node-cat > bin/.sql_14886 << EOF
 
select version(); 
 
-- Расширения, доступные для установки в данный момент, в системном представлении 
select * from pg_available_extensions where name = 'pgpro_gbtree';
-- select * from pg_available_extension_versions;
 
-- Create and drop ext.                                
select * from pg_extension;

create extension pgpro_gbtree;

select * from pg_extension;

drop extension pgpro_gbtree;

select * from pg_extension;

create extension pgpro_gbtree cascade;

select * from pg_extension;

drop extension pgpro_gbtree cascade;

select * from pg_extension;

EOF

do-node psql-f FILENAME=".sql_14886"

```



```bash
pgpro-git; go-git; copy-mk; go-node COMMIT='gb-1' NODE=14886-ent-17

# do-node prefix restart 

node-cat > bin/.sql_14886 << EOF
 
select version(); 
 
-- An extension available for creation - pgpro_gbtree
select * from pg_available_extensions where name = 'pgpro_gbtree';
 
-- Create extension                                
--create extension pgpro_gbtree;
select * from pg_extension where extname = 'pgpro_gbtree';


-- pt - partition table
create table pt_int (id int, c1 int, c2 int, r int) partition by range(r);

create table pt_part_1 partition of pt_int for values from (1) to (100);
create table pt_part_2 partition of pt_int for values from (100) to (170);
create table pt_part_3 partition of pt_int for values from (170) to (230);
create table pt_part_4 partition of pt_int for values from (230) to (270);

-- cannot create a global index on table "pt_int" without primary key
create index gb_on_pt_int on pt_int using gbtree (id);

--  ->  Seq Scan on pt_part_1 pt_int_1 
explain select * from pt_int where id = 0;

drop table pt_part_1;
drop table pt_part_2;
drop table pt_part_3;
drop table pt_part_4;

drop table pt_int;

drop index gb_on_pt_int;

drop extension pgpro_gbtree;
select * from pg_extension where extname = 'pgpro_gbtree';

-- ok expected behavior
EOF

do-node psql-f FILENAME=".sql_14886"

tail ../Server/bin/postgres.log
```



```bash
pgpro-git; go-git; copy-mk; go-node COMMIT='gb-1' NODE=14886-ent-17

# do-node prefix restart 

node-cat > bin/.sql_14886 << EOF
 
select version(); 
 
-------------------------------------------
-- Global index and foreign key constraint.
--
-- Create extension                                
--create extension pgpro_gbtree;
select * from pg_extension where extname = 'pgpro_gbtree';


CREATE TABLE t_int_parent (i int PRIMARY KEY, d date, v int) PARTITION BY RANGE (i);

CREATE TABLE t_int_parent_1 PARTITION OF t_int_parent FOR VALUES FROM (1) TO (100);

-- Table with a different columns order and with extra deleted columns.
CREATE TABLE t_int_parent_2 (a text, d date, v int, b int, i int PRIMARY KEY);

ALTER TABLE t_int_parent_2 DROP COLUMN a;
ALTER TABLE t_int_parent_2 DROP COLUMN b;
ALTER TABLE t_int_parent ATTACH PARTITION t_int_parent_2 FOR VALUES FROM (100) TO (200);


CREATE UNIQUE INDEX t_int_parent_v ON t_int_parent USING gbtree (v);

CREATE TABLE t_int(i int, v int);

ALTER TABLE t_int ADD CONSTRAINT t_int_fk FOREIGN KEY (i) REFERENCES t_int_parent(v) ON UPDATE CASCADE;

\d+ t_int_parent
\d+ t_int_parent_1

INSERT INTO t_int_parent(i, d, v) VALUES (1, '2026-07-01', 100);
INSERT INTO t_int_parent(i, d, v) VALUES (101, '2026-07-01', 1010);

-- ERROR:  insert or update on table "t_int" violates foreign key constraint "t_int_fk"
-- DETAIL:  Key (i)=(101) is not present in table "t_int_parent".
INSERT INTO t_int(i, v) VALUES (101, 1000);
-- No error
INSERT INTO t_int(i, v) VALUES (1010, 1000);

-- CASCADE update of both tables (t_int_parent and t_int).
UPDATE t_int_parent SET v = 1011 WHERE v = 1010;

-- Should be row with v = 1011
SELECT tableoid::regclass, * FROM t_int_parent ORDER BY tableoid::regclass::text COLLATE "C", i;
-- Should be row with i = 1011
SELECT * FROM t_int ORDER BY i;

DROP TABLE t_int;
DROP TABLE t_int_parent;

drop extension pgpro_gbtree;
select * from pg_extension where extname = 'pgpro_gbtree';

EOF

do-node psql-f FILENAME=".sql_14886"

tail ../Server/bin/postgres.log
```





```bash
pgpro-git; go-git; copy-mk; go-node COMMIT=1 NODE=14886-ent-17; do-node psql-run;
```
















```text
Разницы доступности макросов asm и __asm__ регулируется настройками компилятора и стандартами

-ansi           # Может отключать asm
-std=c99        # Строгий C99 - asm недоступен, доступен __asm__
-std=gnu99      # GNU расширения - asm доступен
-fno-asm        # Явно отключить asm

C стандарты:
Опция	Стандарт	Год	GNU версия	Статус
-std=c90	ISO C90	1990	-std=gnu90	Устаревший
-std=c99	ISO C99	1999	-std=gnu99	Поддерживается
-std=c11	ISO C11	2011	-std=gnu11	По умолчанию
-std=c17	ISO C17	2017	-std=gnu17	Актуальный
-std=c2x	ISO C23	2023	-std=gnu2x	Экспериментальный
```

PGPRO-13880
Падает тест t/002_pg_upgrade.pl и t/027_stream_regress.pl

PGPRO-14886
Глобальные индексы: поддержка внешних ссылок на глобальный индекс



## update-alternatives

```bash
# List alternatives
update-alternatives --list
```

```bash
# List alternatives for once app
update-alternatives --display python
```

```bash
# Config, which alternatives to use
update-alternatives --config python
```

```bash
# alternatives --install <link> <name> <path> <priority>
sudo update-alternatives --install /usr/bin/python python /usr/bin/python3.13 3
```

```bash
# alternatives --remove <name> <path>
sudo update-alternatives --remove python /usr/bin/python3.8
```


```bash
sudo dnf install gcc14 -y 


sudo update-alternatives --install /usr/bin/gcc gcc /usr/bin/gcc-15 1
sudo update-alternatives --install /usr/bin/gcc gcc /usr/bin/gcc-14 2
sudo update-alternatives --install /usr/bin/gcc gcc /usr/local/bin/gcc 3
```

```bash
sudo update-alternatives --install /usr/bin/gcc gcc /usr/bin/gcc-15 1
```


```bash
sudo update-alternatives --remove gcc /usr/bin/gcc15
```

```bash
# Config, which alternatives to use
update-alternatives --config gcc
```


```bash
# List alternatives for once app
update-alternatives --display gcc
```


gcc-c++-14 gcc-toolset-14 gcc-toolset-14-gcc-c++ -y





do-node prefix stop delete all check










