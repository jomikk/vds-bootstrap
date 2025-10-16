
## Common link.

[Подключение и работа с фермами](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249666465)

[Известные проблемы, мешающие прохождению тестов и регламент работы с ними](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=273856445)

[Ведение тестовой документации (Test Management)](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249683715)

## Task.

PGPRO-13400

Предварительное создание WAL-сегментов:

[Jira](https://jira.postgrespro.ru/browse/PGPRO-13400), 
[Branch](https://git.postgrespro.ru/pgpro-dev/postgrespro/-/tree/PGPRO-13400-ent-17), 
[Commit](https://git.postgrespro.ru/pgpro-dev/postgrespro/-/commit/91e05b9d6359b839d9c0251fb7c46287b5bd02a9)

История: 
> https://jira.postgrespro.ru/browse/BENCH-533
>

## Env

### .bashrc

Base settings:

```bash
# Export
# -----------------------------------------------------------------------------
export PPG_GIT=$HOME/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro
export PPG_SRV=$HOME/Development/Postgres

export PPG_NOTES=$HOME/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru

export PPG_MAKE_ADDON=$PPG_NOTES/make/PG_GNUmakefile_Addon.mk

# Alias
# -----------------------------------------------------------------------------
alias pgit="cd ${PPG_GIT}"
```

Task content the file `.bashrc_commit` add to end, this info commit by task:

```bash
# PGPRO-13400
# ---------------------------------------------------------------------------------------------------------------------
PGPRO-13400-BY() {
    case $1 in
        1)
            PGBRANCH="PGPRO-13400-ent-master"
            PGCOMMIT="bb53a3df370d57ca7cde111ee09e7df4434844ff"
            ;;
        2)
            PGBRANCH="PGPRO-13400-ent-17"
            PGCOMMIT="91e05b9d6359b839d9c0251fb7c46287b5bd02a9"
            ;;
        3.1)
            PGBRANCH="PGPRO-13400-ent-16"
            PGCOMMIT="e10ac3b03760fe6178790ce338f7f63503503f19"
            ;;
        3.2)
            PGBRANCH="PGPRO-13400-ent-16"
            PGCOMMIT="4d25c9fedc0f436836b8b6a0c3e7ca68dde18c8e"
            ;;
        5)
            PGBRANCH="PGPRO-13400-ent-15"
            PGCOMMIT="6f003d49af122652b3ef7b17b48fbd22c53a7123"
            ;;
        6)
            PGBRANCH="PGPRO-13400-ent-14"
            PGCOMMIT="c3d0dc1dd31e256868af8e385696d1c30ebcd287"
            ;;
        7)
            PGBRANCH="PGPRO-13400-ent-13"
            PGCOMMIT="f7162744bc12e55c3cfe275f12e4da89b4e83d53"
            ;;
        *)
            echo "[Error] Incorrect value of location git"
            return 1
            ;;
    esac

    echo "issue=PGPRO-13400"   > .git_pg_commit
    echo "PGPRO-13400-BY $1"   >> .git_pg_commit
    echo "PGBRANCH=$PGBRANCH" >> .git_pg_commit
    echo "PGCOMMIT=$PGCOMMIT" >> .git_pg_commit

    export PGBRANCH PGCOMMIT
    echo $PGBRANCH $PGCOMMIT
}
```

Task content the file `.bashrc_patch` add to end, this info path by task:

```bash
# PGPRO-13400
# ---------------------------------------------------------------------------------------------------------------------
PGPRO-13400_PATCH() {
    case $1 in
        1)
               PPG_PATCH=$PPG_NOTES/patch/tasks/pgpro-13400/set_max_wal_segments_prealloc_64.patch
               ;;
        2)
               PPG_PATCH=$PPG_NOTES/patch/tasks/pgpro-13400/pgpro-13400-ent-16.patch
               ;;
        *)
            echo "[Error] Incorrect value of patch"
            return 1
            ;;
    esac

#    export PPG_PATCH
    echo $PPG_PATCH
}
```

### Bash

```bash
# Show body of new function as help
declare -f PGPRO-13400-COMMIT
```

## Tests

### Patch by changes `max_wal_segments_prealloc`

В PostgreSQL управление оптимизацией запросов (query optimization)
настраивается через Grand Unified Configuration (GUC) параметры.
Они влияют на работу планировщика (planner) и исполнителя (executor).

```
$PPG_GIT/src/backend/utils/misc/guc_tables.c:4424 -> max_wal_segments_prealloc, boot_val 0/64
```

To automatically create parameter changes `max_wal_segments_prealloc, boot_val 0/64` into:
```
$PPG_GIT/src/backend/utils/misc/guc_tables.c:4424
```

Created patch (from root project folder)
```
$ git diff > $PPG_NOTES/tasks/pgpro-13400/set_max_wal_segments_prealloc_64.patch
```

### check, check-world

```bash
pgit \
&&   cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # Cleaning 
     make -f addon.mk -s \
       stop delete clean \
&&   # Git 
     CHECKOUT=$(COMMIT_BY_TASK 13400 2) \
     make -f addon.mk -s \
       fetch checkout gitignore gitstatus git-pg-version \
&&   # Configure
     CFLAGS='-std=c17' ./configure \
     --prefix=${PPG_SRV}/$(cat .git_pg_version)/Server \
     --quiet \
&&   echo '[Ok] configure' \
&&   # Build
     make -f addon.mk -s \
       prefix all check contrib check-world
```

### installcheck

```bash
   pgit \
&&   cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # Cleaning 
     make -f addon.mk -s \
       stop delete clean \
&&   # Git 
     CHECKOUT=$(COMMIT_BY_TASK 13400 2) \
     make -f addon.mk -s \
       checkout gitignore gitstatus git-pg-version \
&&   # Path
     PATCH=$(PATCH_BY_TASK 13400 1) \
     make -f addon.mk -s \
       patch \
&&   # Configure
     CFLAGS='-std=c17' ./configure \
     --prefix=${PPG_SRV}/$(cat .git_pg_version)/Server \
     --with-pgport=51099 \
     --quiet \
&&   echo '[Ok] configure' \
&&   # Build
     INITDB_PARAMS='--wal-segsize=1' \
     make -f addon.mk -s \
       prefix all \
       stop delete \
       install init start status \
&&   PGPORT=51099 PGUSER=test \
     make installcheck
```

## tap-tests

Needs to be installed by Fedora Linux:

```bash
sudo dnf install perl-CPAN -y
sudo cpan IO::Pty
sudo cpan IPC::Run
sudo cpan Test::More
```

```bash
pgit \
&&   cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # Cleaning 
     make -f addon.mk -s \
       stop delete clean \
&&   # Git 
     CHECKOUT=$(COMMIT_BY_TASK 13400 2) \
     make -f addon.mk -s \
       fetch checkout gitignore gitstatus git-pg-version \
&&   # Path
     PATCH=$(PATCH_BY_TASK 13400 3) \
     make -f addon.mk -s \
       patch \
&&   # Configure
     CFLAGS='-std=c17' ./configure \
     --prefix=${PPG_SRV}/$(cat .git_pg_version)/Server \
     --enable-tap-tests \
     --quiet \
&&   echo '[Ok] configure' \
&&   # Build
     make -f addon.mk -s \
       prefix all \
&&   # Tests 
     make -s -C src/bin check PROVE_FLAGS='--timer'
```

```bash
pgit \
&& make -s -C src/bin/pg_upgrade check PROVE_FLAGS='--timer'
```


/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/bin/pg_upgrade/../../../src/test/regress/pg_regress 
--max-concurrent-tests=1 
--dlpath=/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/test/regress 
--bindir= --host=/tmp/2VBWWaGEyT 
--port=32188 --schedule=/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/test/regress/parallel_schedule 
--max-concurrent-tests=20 
--inputdir=/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/test/regress 
--outputdir=/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/src/bin/pg_upgrade/tmp_check


## Replication

```text

Полный процесс одной командой:
bash
cd /path/to/postgresql-repo && \
mkdir -p .git/info && \
cat > .git/info/attributes << 'EOF'
config.status -diff -merge  
Makefile -diff -merge
*.in -diff -merge
config.log -diff
EOF && \
git config --local core.attributesfile .git/info/attributes
🔍 Проверка результата:
bash
# Убедитесь что файл создан
cat .git/info/attributes

# Проверьте конфигурацию
git config --local --list | grep attributes

# Проверьте применение атрибутов
git check-attr diff configure
git check-attr merge config.status
⚡ Преимущества этого подхода:
Локальный только для вас - не влияет на других разработчиков

Не коммитится в репозиторий - ваши личные настройки

Легко отменить:

bash
# Удалить конфигурацию
git config --local --unset core.attributesfile

# Или удалить файл
rm .git/info/attributes
📝 Альтернатива: глобальный attributes файл
bash
# Если хотите применить для всех репозиториев
git config --global core.attributesfile ~/.gitattributes_global

# Создайте глобальный файл
echo "configure -diff -merge" >> ~/.gitattributes_global
echo "config.status -diff -merge" >> ~/.gitattributes_global
Теперь git будет игнорировать изменения в configure и config.status файлах при операциях diff и merge, что предотвратит нежелательные запуски системы конфигурации.



mkdir -p .git/info && \
cat > .git/info/attributes << EOF
configure binary
config.status -diff -merge  
Makefile -diff -merge
*.in -diff -merge
config.log -diff
EOF

git config --local core.attributesfile .git/info/attributes



```

Replication folder structure `${PPG_SRV}/r-cluster/master` and `${PPG_SRV}/r-cluster/slave1` e.t.c
 
.master_port

NODE=Ent


```bash
#  Master
   pgit \
&&   git checkout -f -B PGPRO-13400-ent-master bb53a3df370d57ca7cde111ee09e7df4434844ff
```

```bash
#  Master
   pgit \
&&   git checkout -f -B PGPRO-13400-ent-17 91e05b9d6359b839d9c0251fb7c46287b5bd02a9
```

```bash
#  Master
   pgit \
&&   export NODE=master2 \
     export PORT=51061 \
&&   # 
     # Makefile
     cp -f ${PPG_MAKE_GIT} ${PPG_GIT}/git.mk \
&&   # 
     # Cleaning, Git, Patch 
     CHECKOUT=$(COMMIT_BY_TASK 13400 1) \
     PATCH=$(PATCH_BY_TASK 13400 1) \
       make -f git.mk -s \
         gitstatus \
&&  mkdir -p "build/${NODE}" && cd "build/${NODE}" && pwd \
&&   # 
     # Configure
     CFLAGS='-std=c17' \
     ${PPG_GIT}/configure \
     --not-srcdir="" \
&&   rm -rf ${NODE} \
&&   echo '[Ok] configure'
```


```
 find . -name "master*" -type d
 
preparing build tree...  into configure:19964

add --withoun-sub-srcdir

/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/config/prep_buildtree

```

checkout
&& cd ${PPG_SRV} \


```bash
#  Master
   pgit \
&&   NODE=master2 \
     PORT=51061 \
&&   # 
     # Makefile
     cp -f ${PPG_MAKE_GIT} ${PPG_GIT}/git.mk \
&&   # 
     # Cleaning, Git, Patch 
     CHECKOUT=$(COMMIT_BY_TASK 13400 2) \
     PATCH=$(PATCH_BY_TASK 13400 1) \
     NO_CONFIGURE=1 \
       make -r -f git.mk -s \
         checkout \
&&   echo '[Ok] ----------------------------------' \
&&   #
     # Configure
     NODE=${NODE} \
     PORT=${PORT} \
     \
      DEST=${PPG_SRV}/r-cluster \
     \
      make -f addon.mk -s \
        pre-configure 
```



configure1

```bash
#  Master
   pgit \
&&   NODE=master \
     PORT=51061 \
&&   # 
     # Makefile
     cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # 
     # Git
     NODE=${NODE} \
     PORT=${PORT} \
     \
      DEST=${PPG_SRV}/r-cluster \
      \
       CHECKOUT=$(COMMIT_BY_TASK 13400 2) \
       PATCH=$(PATCH_BY_TASK 13400 1) \
       \
        make -f addon.mk -s \
          clean fetch checkout gitignore gitstatus git-pg-version unpatch pre-configure \
&&   # 
     # Configure
     CFLAGS='-std=c17' \
       ./configure \
           --prefix=$(cat /tmp/.${NODE}_prefix) \
           --with-pgport=$(cat /tmp/.${NODE}_port) \
           --quiet \
&&   echo '[Ok] configure' \
&&   # 
     # Build, Reinstall, Run
     INITDB_PARAMS='--wal-segsize=1' \
     make -f addon.mk -s \
       prefix stop delete all install init start status \            
&&   # 
     # postgresql.conf
     PPG_CONF=(
       'wal_level = replica     # Включить репликацию'
       'max_wal_senders = 8     # Минимальное количество WAL слотов'
       'wal_keep_segments = 64  # Количество сохраняемых WAL сегментов'
       'hot_standby = on        # Включить горячее резервное копирование'
       'wal_log_hints = on'
       'synchronous_commit = on'
     ) \
&&   for item in "${PPG_CONF[@]}"; do ITEM="$item" make -f addon.mk -s item-conf; done \
&&   # 
     # User and slot replicator
     COMMAND="CREATE USER replicator WITH REPLICATION ENCRYPTED PASSWORD '123456';" \
     COMMAND+="SELECT * FROM pg_create_physical_replication_slot('slave1_slot');" \
       make -f addon.mk -s psql \
&&   make -f addon.mk -s restart
```

Пересобираем так как необходимо переустановить порт подключения с дефолтного на свой дефолтный
во всех утилитах при компиляции и прежде всего psql.

```bash
#  Slave1
   pgit \
&&   NODE=slave1 \
     PORT=51081 \
&&   # 
     # Makefile
     cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # 
     # Git
     NODE=${NODE} \
     PORT=${PORT} \
     \
      DEST=${PPG_SRV}/r-cluster \
      \
       CHECKOUT=$(COMMIT_BY_TASK 13400 2) \
       PATCH=$(PATCH_BY_TASK 13400 1) \
       \
        make -f addon.mk -s \
          clean fetch checkout gitignore gitstatus git-pg-version unpatch pre-configure \
&&   # 
     # Configure
     CFLAGS='-std=c17' \
       ./configure \
           --prefix=$(cat /tmp/.${NODE}_prefix) \
           --with-pgport=$(cat /tmp/.${NODE}_port) \
           --quiet \
&&   echo '[Ok] configure' \
&&   # 
     # Build, Reinstall, Run
     INITDB_PARAMS='--wal-segsize=1' \
     make -f addon.mk -s \
       prefix stop delete all install init start status \
&&   # 
     # postgresql.conf
     PPG_CONF=(
       'hot_standby = on                    # Включить горячее резервное копирование'
       'hot_standby_feedback = on           # ???'           
       'max_standby_streaming_delay = 30s   # Настройки для чтения с реплики'
       'max_standby_archive_delay = 30s     # Ограничения реплики'
     ) \
&&   for item in "${PPG_CONF[@]}"; do ITEM="$item" make -f addon.mk -s item-conf; done \
&&   #
     MASTER_PORT=$(cat /tmp/.master_port) \
     make -f addon.mk -s \
       prefix stop delete-data replica start
```

```bash
ss -xlp | grep .s.PGSQL.
```

```bash
# ss -xlp | grep .s.PGSQL. | grep 51069 | grep -o 'pid=[0-9]*' | sed 's/pid=//'
```


```bash
   pgit \
&&   export prefix=$(cat /tmp/.master_prefix) \
&&   # 
     make -e -f addon.mk -s \
       prefix \
&&   # 
     make -f addon.mk -s \
       prefix
```

Master - restart:
```bash
   pgit \
&&   export prefix=$(cat /tmp/.master_prefix) \
&&   # 
     make -e -f addon.mk -s \
       prefix restart
```

Slave1:
```bash
   pgit \
&&   NODE=slave1 \
&&   #
     export prefix=${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server \
&&   # 
     MASTER_PORT=51069 \
       make -e -f addon.mk -s \
         prefix stop delete-data replica start \
&&   #
     NODE=master \
&&   #
     export prefix=${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server \
&&   # 
     COMMAND="CREATE TABLE IF NOT EXISTS test_replication (id serial, created timestamptz DEFAULT now());" \
     COMMAND+="INSERT INTO test_replication DEFAULT VALUES;" \
     COMMAND+="SELECT pg_current_wal_lsn();" \
       make -e -f addon.mk -s \
         prefix psql-x \
&&   #
     NODE=slave1 \
&&   #
     export prefix=${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server \
&&   # 
     COMMAND="SELECT pg_last_wal_receive_lsn();" \
     COMMAND+="select now()-pg_last_xact_replay_timestamp();" \
       make -e -f addon.mk -s \
         prefix psql-x
```
    


Master - check replica:
```bash
   pgit \
&&   NODE=master \
&&   # 
     # Makefile
     cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # 
     prefix=${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server \
     COMMAND="select version();" \
     COMMAND+="SELECT * FROM pg_stat_replication;" \
     COMMAND+="SELECT * FROM pg_replication_slots;" \
       make -e -f addon.mk -s \
         prefix psql-x
```

Slave1 - check replica:
```bash
   pgit \
&&   NODE=slave1 \
&&   # 
     # Makefile
     cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   #
     prefix=${PPG_SRV}/r-cluster/slave1/$(cat .git_pg_version)/Server \
     COMMAND="select version();" \
     COMMAND+="SELECT pg_is_in_recovery();" \
     COMMAND+="SELECT * FROM pg_stat_wal_receiver;" \
       make -e -f addon.mk -s \
         prefix psql-x
```

### Test #1

Master - add data to master:
```bash
   pgit \
&&   NODE=master \
&&   # 
     # Makefile
     cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # 
     prefix=${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server \
     COMMAND="drop table if exists test;" \
     COMMAND+="create table test(i int);" \
     COMMAND+="insert into test (i) select i from generate_series(1,100000000) as i;" \
       make -e -f addon.mk -s \
         prefix psql
```

Master - check data replica:
```bash
   pgit \
&&   #
     NODE=master \
&&   # 
     # Makefile
     cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # 
     prefix=${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server \
     COMMAND="select count(1) from test;" \
       make -e -f addon.mk -s \
         prefix psql \
&&   #
     NODE=slave1 \
&&   # 
     prefix=${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server \
     COMMAND="select count(1) from test;" \
       make -e -f addon.mk -s \
         prefix psql
```

### Test #2

```bash
   pgit \
&&   #
     NODE=master \
&&   # 
     # Filename
cat > ${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server/bin/.sql_13400_init << EOF
begin;

  drop table if exists stat;
create table stat(id serial, pid bigint, tp timestamp, label text);

  drop table if exists configure;
create table configure
(
    id int primary key default 1,
    cnt int default 0
    constraint configure_check check ( id = 1 )
    );

insert into configure(cnt) values (200);

update configure
   set cnt = 100000000
 where id = 1;

  drop table if exists dat;
create table dat(pid bigint, n int);


  drop table if exists dat2;
create table dat2(pid bigint, n int);

  drop table if exists dat3;
create table dat3(pid bigint, n int);

commit;
EOF
```

```bash
   pgit \
&&   #
     NODE=master \
&&   # 
     # Filename
cat > ${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server/bin/.sql_13400 << EOF

set search_path = postgres,public;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[1]]'); 
  select '[[1]]' as step, current_timestamp;
commit;

begin transaction isolation level read uncommitted;

insert into dat(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[2]]'); 
  select '[[2]]' as step, current_timestamp;
commit;

begin transaction isolation level read committed;

insert into dat(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[3]]'); 
  select '[[3]]' as step, current_timestamp;
commit;

begin transaction isolation level repeatable read ;

insert into dat(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'Exit'); 
  select 'Exit' as step, current_timestamp;
commit;
EOF
```

```bash
# .sql_13400_init
   pgit \
&&   #
     NODE=master \
&&   # 
     # Makefile
     cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # 
     # SQL
     prefix=${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server \
     FILENAME=".sql_13400_init" \
       make -e -f addon.mk -s psql-f
```


```bash
   pgit \
&&   #
     NODE=master \
&&   # 
     # Makefile
     cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # 
     # SQL
     prefix=${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server \
     FILENAME=".sql_13400" \
       make -e -f addon.mk -s psql-f
```

Master - start:
```bash
   pgit \
&&   NODE=master \
&&   # 
     # Makefile
     cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # 
     # postgresql.conf
    prefix=${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server \
    ITEM="max_wal_segments_prealloc = 64" \
      make -e -f addon.mk -s \
        prefix start
```



Master - restart:
```bash
   pgit \
&&   NODE=slave1 \
&&   # 
     # Makefile
     cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # 
     # postgresql.conf
    prefix=${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server \
    ITEM="max_wal_segments_prealloc = 64" \
      make -e -f addon.mk -s \
        prefix item-conf restart
```

Note: Параметр GUC - max_wal_segments_prealloc не появляется при сборке в postgresql.conf надо вносить руками




Master/Slave - restart:
```bash
   pgit \
&&   NODE=slave1 \
&&   # 
     # Makefile
     cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # 
     prefix=${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server \
       make -e -f addon.mk -s \
         prefix restart
```

1) Пересоздать масте и славе, запустить тест инсерта, посмотреть что репликация норм,
далее запустить второй раз и прервать мастер на шаге 2 , дождаться терминирования выполнения задания,
запустить мастер, посмотреть что сделает славе
2) поднять параметр max_wal_segments_prealloc = 64; для мастера, повторить 1)
3) Пересоздать масте и славе, запустить тест инсерта, посмотреть что репликация норм, 
   поднять параметр max_wal_segments_prealloc = 64; для мастера,
   далее запустить второй раз и прервать мастер на шаге 2 , дождаться терминирования выполнения задания,
   запустить мастер, посмотреть что сделает славе

## Report

### By check, check-world

#### Commit:
```bash
COMMIT_BY_TASK 13400 1
COMMIT_BY_TASK 13400 2
```

Target:  `make -s -C contrib`

Error:
```
/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/./../contrib/proxima/src/coroutines/pm_libcoro.c:141:8: error: expected declaration specifiers or ‘...’ before string constant
  141 |        "\t.text\n"
      |        ^~~~~~~~~~~
make[1]: *** [<builtin>: src/coroutines/pm_libcoro.o] Error 1
```
--> Потому пока make check-world невозможен, но доработка была в backend - pgpro-dev/postgrespro/src/backend/access/transam/xlog.c, потому видимо не связана с основной задачей.
? Что делает тестер ?


#### Commit:
```bash
COMMIT_BY_TASK 13400 3.1
```

Target: `make -s all`

Error:
```
/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/./../src/backend/utils/misc/guc_tables.c:4497:17: 
error: initialization of ‘int64 *’ {aka ‘long int *’} from incompatible pointer type ‘int *’ [-Wincompatible-pointer-types]
 4497 |                 &max_wal_segments_prealloc,
      |                 ^
/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/./../src/backend/utils/misc/guc_tables.c:4497:17: 
note: (near initialization for ‘ConfigureNamesInt64[10].variable’)
```

Investigation:

По утверждению автора, сборка проходит без ошибок на ВМ:

```text
$ cat /etc/*release

DISTRIB_ID=Ubuntu
DISTRIB_RELEASE=24.04
DISTRIB_CODENAME=noble
DISTRIB_DESCRIPTION="Ubuntu 24.04.3 LTS"
PRETTY_NAME="Ubuntu 24.04.3 LTS"
NAME="Ubuntu"
VERSION_ID="24.04"
VERSION="24.04.3 LTS (Noble Numbat)"
VERSION_CODENAME=noble
ID=ubuntu
ID_LIKE=debian
HOME_URL="https://www.ubuntu.com/"
SUPPORT_URL="https://help.ubuntu.com/"
BUG_REPORT_URL="https://bugs.launchpad.net/ubuntu/"
PRIVACY_POLICY_URL="https://www.ubuntu.com/legal/terms-and-policies/privacy-policy"
UBUNTU_CODENAME=noble
LOGO=ubuntu-logo
summit@T14:~/REPOS/postgrespro$ uname -a
Linux T14 5.15.167.4-microsoft-standard-WSL2 #1 SMP Tue Nov 5 00:21:55 UTC 2024 x86_64 x86_64 x86_64 GNU/Linux
summit@T14:~/REPOS/postgrespro$

WSL2 под Windows 11
```

Сборка на:

```bash
podman run -it --name gcc.v13.3  -v ${PPG_GIT}:/container/postgrespro -w /container/postgrespro gcc:13.3
```

```bash
apt update && \
apt list --upgradable && \
apt install flex bison -y 
```

```bash
cd build && \
  cat ../.build_info && \
  rm -rf .jomikk && \
  (make -i -s clean && echo '[OK] make clean' || echo '[Skip] make clean') && \
  CFLAGS+='-std=c17' ./../configure \
  --prefix=/container/Server \
  --quiet && echo '[Ok] configure' && \
  make -s all && echo '[Ok] make all' && \
#  make -s check && echo '[Ok] make check' && \
#  make -s -C contrib && echo '[Ok] make contrib' && \
#  make -s check-world && echo '[Ok] make check-world' && \
  make -s prefix
```

Дает ворнинг, а не ошибку.
```text
/container/postgrespro/build/./../src/backend/utils/misc/guc_tables.c:4497:17: 
warning: initialization of 'int64 *' {aka 'long int *'} from incompatible pointer type 'int *' [-Wincompatible-pointer-types]
 4497 |                 &max_wal_segments_prealloc,
      |                 ^
/container/postgrespro/build/./../src/backend/utils/misc/guc_tables.c:4497:17: 
note: (near initialization for 'ConfigureNamesInt64[10].variable')
```

Но если добавить в настройки `CFLAGS='-std=c17 -Werror=incompatible-pointer-types'` получим ошибку:
```text
/container/postgrespro/build/./../src/backend/utils/misc/guc_tables.c:4497:17: error: initialization of 'int64 *' {aka 'long int *'} from incompatible pointer type 'int *' [-Werror=incompatible-pointer-types]
 4497 |                 &max_wal_segments_prealloc,
      |                 ^
/container/postgrespro/build/./../src/backend/utils/misc/guc_tables.c:4497:17: note: (near initialization for 'ConfigureNamesInt64[10].variable')
cc1: some warnings being treated as errors
```

Если получается как ниже, запусти второй раз. Надо понять почему порой не видит этого хедера.
```text
3.1)
[Ok] configure
In file included from /container/postgrespro/build/./../src/include/postgres.h:47,
                 from /container/postgrespro/build/./../src/port/path.c:18:
/container/postgrespro/build/./../src/include/utils/elog.h:80:10: fatal error: utils/errcodes.h: No such file or directory
   80 | #include "utils/errcodes.h"
      |          ^~~~~~~~~~~~~~~~~~
compilation terminated.
```

Пробуем поднять все ворнинги - CFLAGS += -Werror


### By installcheck

Замечаний нет на дефолтах GUC и с.без патчем
```bash
PATCH_BY_TASK 13400 1
```

### By tap-tests

#### Commit:
```bash
COMMIT_BY_TASK 13400 2
COMMIT_BY_TASK 13400 3.2
```

Commit:
```text
$ COMMIT_BY_TASK 13400 2
PGPRO-13400-ent-17 91e05b9d6359b839d9c0251fb7c46287b5bd02a9
```

Target: `make -s -C src/bin/pg_upgrade check PROVE_FLAGS='--timer'`

Error:
```text
[Ok] make all
# +++ tap check in src/bin/pg_upgrade +++
[07:57:48] t/001_basic.pl .......... ok       74 ms ( 0.00 usr  0.00 sys +  0.05 cusr  0.02 csys =  0.07 CPU)
[07:57:48] t/002_pg_upgrade.pl ..... 12/? 
#   Failed test 'run of pg_upgrade --check for an already running old server'
#   at t/002_pg_upgrade.pl line 477.
[07:57:48] t/002_pg_upgrade.pl ..... 15/? 
#   Failed test 'pg_upgrade_output.d/ removed after pg_upgrade success'
#   at t/002_pg_upgrade.pl line 498.
[07:57:48] t/002_pg_upgrade.pl ..... 20/? # Looks like you failed 2 tests of 21.
[07:57:48] t/002_pg_upgrade.pl ..... Dubious, test returned 2 (wstat 512, 0x200)
Failed 2/21 subtests 
[07:58:52] t/003_logical_slots.pl .. ok     8197 ms ( 0.01 usr  0.00 sys +  0.44 cusr  0.67 csys =  1.12 CPU)
[07:59:01] t/004_subscription.pl ... ok     7944 ms ( 0.00 usr  0.00 sys +  0.49 cusr  0.77 csys =  1.26 CPU)
[07:59:08] t/005_cfs_upgrade.pl .... ok      639 ms ( 0.00 usr  0.00 sys +  0.06 cusr  0.08 csys =  0.14 CPU)
[07:59:09] t/005_replication.pl .... ok     2441 ms ( 0.00 usr  0.00 sys +  0.18 cusr  0.44 csys =  0.62 CPU)
[07:59:12]

Test Summary Report
-------------------
t/002_pg_upgrade.pl   (Wstat: 512 (exited 2) Tests: 21 Failed: 2)
  Failed tests:  14, 16
  Non-zero exit status: 2
Files=6, Tests=59, 84 wallclock secs ( 0.02 usr  0.01 sys +  4.73 cusr  5.06 csys =  9.82 CPU)
Result: FAIL
make: *** [Makefile:62: check] Error 1
```

Провал тестов на системе:
```text
Fedora release 42 (Adams)
NAME="Fedora Linux"
VERSION="42 (KDE Plasma Desktop Edition)"
RELEASE_TYPE=stable
ID=fedora
VERSION_ID=42
VERSION_CODENAME=""
PLATFORM_ID="platform:f42"
PRETTY_NAME="Fedora Linux 42 (KDE Plasma Desktop Edition)"
ANSI_COLOR="0;38;2;60;110;180"
LOGO=fedora-logo-icon
CPE_NAME="cpe:/o:fedoraproject:fedora:42"
DEFAULT_HOSTNAME="fedora"
HOME_URL="https://fedoraproject.org/"
DOCUMENTATION_URL="https://docs.fedoraproject.org/en-US/fedora/f42/"
SUPPORT_URL="https://ask.fedoraproject.org/"
BUG_REPORT_URL="https://bugzilla.redhat.com/"
REDHAT_BUGZILLA_PRODUCT="Fedora"
REDHAT_BUGZILLA_PRODUCT_VERSION=42
REDHAT_SUPPORT_PRODUCT="Fedora"
REDHAT_SUPPORT_PRODUCT_VERSION=42
SUPPORT_END=2026-05-13
VARIANT="KDE Plasma Desktop Edition"
VARIANT_ID=kde
Fedora release 42 (Adams)
Fedora release 42 (Adams)
```

идет от доработки по https://jira.postgrespro.ru/browse/PGPRO-7118

Patch исправляет ошибку:
```git diff
diff --git a/src/bin/pg_upgrade/t/002_pg_upgrade.pl b/src/bin/pg_upgrade/t/002_pg_upgrade.pl
index 8faba1daa8e..fc133fe13f5 100644
--- a/src/bin/pg_upgrade/t/002_pg_upgrade.pl
+++ b/src/bin/pg_upgrade/t/002_pg_upgrade.pl
@@ -478,8 +478,9 @@ command_ok(
        [
                'pg_upgrade', '--no-sync',        '-d', $oldnode->data_dir,
                '-D',         $newnode->data_dir, '-b', $oldbindir,
-               '-B',         $newbindir,         '-p', $oldnode->port,
-               '-P',         $newnode->port,     '--check'
+               '-B',         $newbindir,         '-s', $newnode->host,
+               '-p',         $oldnode->port,     '-P', $newnode->port,
+               '--check'
        ],
        'run of pg_upgrade --check for an already running old server');
```

Сделаем, patch:
```bash
pgit \
&& git diff src/bin/pg_upgrade/t/002_pg_upgrade.pl > ${PPG_NOTES}/patch/tasks/pgpro-13400/t_002_pg_upgrade.patch
```


Investigation:
```text
# Исключим tap тест pg_upgrade?! не проходит, видимо в мейке рекурсия
make -C src/bin check PROVE_FLAGS='--timer' PROVE_TESTS=$(filter-out pg_upgrade%,$(PROVE_TESTS))

# исключили тест обновления системы. postgrespro/src/bin/pg_upgrade/t/002_pg_upgrade.off-pl

# All tests successful.
# Files=13, Tests=330, 13 wallclock secs ( 0.06 usr  0.02 sys +  2.39 cusr  1.84 csys =  4.31 CPU)
# Result: PASS
```









### By source code


-- Initialize the first WAL segment on new timeline.

-- This func must be called ONCE on system install.  It creates pg_control and the initial XLOG segment.
-- bootstrapping - самозагрузка

BootStrapXLOG        -> 
XLogInitNewTimeline  ->
XLogWrite            -> XLogFileInit                  -> XLogFileInitInternal
XLogWalRcvWrite      -> 

StartupXLOG          ->
CreateCheckPoint     -> PreallocXlogFiles             -> XLogFileInitInternal
CreateRestartPoint   ->

BackgroundWriterMain -> PreallocXlogFilesFromBgwriter -> XLogFileInitInternal

```bash
# GIT_PG_COMMIT=1 && \
set -e && \
pgbld && \
  rm -rf .jomikk && \
# *
  (make -i -s clean && echo '[OK] make clean' || echo '[Skip] make clean') && \
pgit && \
  echo "GIT_PG_COMMIT=${GIT_PG_COMMIT}" && \
#  git fetch origin && \
#  set_git_by_pgpro_13400 ${GIT_PG_COMMIT} && \
#  git checkout -f -B ${PGBRANCH} ${PGCOMMIT} && \
#  cat .jomikk/GNUmakefile-Addon/GNUmakefile.addon >> GNUmakefile.in && \
#  echo ".jomikk/" >> .gitignore && \
#  echo "build/" >> .gitignore && \
  git status && \
  git_pg_version && \
# **
#  $(test "${PGBRANCH}"='PGPRO-13400-ent-16' && git apply .jomikk/tasks/pgpro-13400/pgpro-13400-ent-16.patch) && \
  (test -d build || mkdir build) && \
pgbld && \
  CFLAGS='-std=c17' ./../configure \
  --prefix=${PPG_SRV}/${GIT_PG_VERSION}/Server \
  --with-pgport=51099 \
  --quiet && echo '[Ok] configure' && \
  make -s all && echo '[Ok] make all' && \
#  make -s check && echo '[Ok] make check' && \
#  make -s -C contrib && echo '[Ok] make contrib' && \
#  make -s check-world && echo '[Ok] make check-world' && \
  make -s prefix && \
pgbld && \
  (make -i -s stop && echo '[OK] make stop' || echo '[Skip] make stop') && \
  (make -i -s delete && echo '[OK] make delete' || echo '[Skip] make delete') && \
  make -s install && echo '[OK] make install' && \
  INITDB_PARAMS='--wal-segsize=1' make -s init && echo '[OK] make init' && \
  make -s start && echo '[OK] make start' && \
  make status && \
  make -s prefix
```

Re-compile after code changes

```bash
pgit && \
  echo $$(cat echo $$(cat .git_pg_version))
  echo "GIT_PG_COMMIT=${GIT_PG_COMMIT}" && \
#  git fetch origin && \
#  set_git_by_pgpro_13400 ${GIT_PG_COMMIT} && \
#  git checkout -f -B ${PGBRANCH} ${PGCOMMIT} && \
#  cat .jomikk/GNUmakefile-Addon/GNUmakefile.addon >> GNUmakefile.in && \
#  echo ".jomikk/" >> .gitignore && \
#  echo "build/" >> .gitignore && \
  git status && \
  git_pg_version && \
# **
#  $(test "${PGBRANCH}"='PGPRO-13400-ent-16' && git apply .jomikk/tasks/pgpro-13400/pgpro-13400-ent-16.patch) && \
#  (test -d build || mkdir build) && \
pgbld && \
  make -s all && echo '[Ok] make all' && \
  make -s prefix && \
pgbld && \
  (make -i -s stop && echo '[OK] make stop' || echo '[Skip] make stop') && \
  (make -i -s delete && echo '[OK] make delete' || echo '[Skip] make delete') && \
  make -s install && echo '[OK] make install' && \
  INITDB_PARAMS='--wal-segsize=1' make -s init && echo '[OK] make init' && \
pgdat && \  
  sed -i -E 's/^[#[:space:]]*log_min_messages[[:space:]]*=[[:space:]]*\w+/log_min_messages = debug/' postgresql.conf && \
  sed -n -E '/^[#[:space:]]*log_min_messages[[:space:]]*=[[:space:]]*\w+/p' postgresql.conf && \
  make -s start && echo '[OK] make start' && \
  make status && \
  make -s prefix
```




```mermaid
graph TD;
    A-->B;
    A-->C;
    B-->D;
    C-->D;
```











build-dir:
	test -d build && echo "[Ok] build dir is exist" || (mkdir build && echo "[Ok] build dir is created")

build-addon:
	cp -f addon.mk build/addon.mk


Check `# Reset patch.`
#  make -s check-world && echo '[Ok] make check-world' && \




#### Notes
```
# *
# - Команда make -i -s clean запускает configure, если запущена после git checkout
  - rm на репозитории, лучше не делать, сходит с ума IDE CLion, лучше игнорить ошибку от make clean, если нечего очищать.
    rm -rf * && echo '[OK] build clean' && \
  - За && \ не должно быть пробелов, иначе воспринимает как команду которой нет в bash.
  
# **
# - Патчи на ветке и коммите подразумевают исправление ошибок при тестировании
 
# ***
# 
```




##### Подготовка нагрузочных тестов.

Launch from folder - build:

```bash

$ cd && cd Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build

$ cd .. && git apply --check .jomikk/tasks/pgpro-13400/set_max_wal_segments_prealloc_64.patch ; cd build
  
$ cd .. && git apply    .jomikk/tasks/pgpro-13400/set_max_wal_segments_prealloc_64.patch && cd build
$ cd .. && git apply -R .jomikk/tasks/pgpro-13400/set_max_wal_segments_prealloc_64.patch && cd build
    

$ mpg delete && echo '[Ok] mpg delete' && \
  make clean -s && echo '[OK] make clean' && \
  CFLAGS='-std=c17' ./../configure --prefix=${PPG_SRV}/${GIT_PG_VERSION}/Server --quiet && echo '[Ok] configure' && \
  make all -s && echo '[Ok] make all' && \
  make install -s && echo '[Ok] make install' 
  
$ mpg init && mpg + 

# Show log_min_messages into postgresql.conf
$ sed -n -E '/^[#[:space:]]*log_min_messages[[:space:]]*=[[:space:]]*\w+/p' ~/Development/Postgres/17.5b/Data/postgresql.conf

# Set  log_min_messages = debug into postgresql.conf
$ sed -i -E 's/^[#[:space:]]*log_min_messages[[:space:]]*=[[:space:]]*\w+/log_min_messages = debug/' ~/Development/Postgres/17.5b/Data/postgresql.conf

$ mpg r 

$ cp -f ../.jomikk/tasks/pgpro-13400/pgpro-13400.* ${PPG_SRV}/${GIT_PG_VERSION}/Server/bin/ && echo '[Ok] copy test'

$ pgbin &&

$ ./pgpro-13400.sh


```

# Очистить swap 
$ sudo swapoff -a     # Отключаем все swap-разделы/файлы
$ sudo swapon -a      # Включаем swap обратно







```
## check, installcheck -------------------------------------------------------------------------------------------------

# Show log_min_messages into postgresql.conf
$ sed -n -E '/^[#[:space:]]*log_min_messages[[:space:]]*=[[:space:]]*\w+/p' ~/Development/Postgres/17.5b/Data/postgresql.conf

# Set  log_min_messages = debug into postgresql.conf
$ sed -i -E 's/^[#[:space:]]*log_min_messages[[:space:]]*=[[:space:]]*\w+/log_min_messages = debug/' ~/Development/Postgres/17.5b/Data/postgresql.conf


# Очистить swap 
$ sudo swapoff -a     # Отключаем все swap-разделы/файлы
$ sudo swapon -a      # Включаем swap обратно



## Launch with Valgrind (all tests) -----------------------------------------------------------------------------------

$ cd && cd Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build

$ git apply --check ~/Development/Postgres/Patch/valgrind/valgrind_ent-17.patch
$ git apply ~/Development/Postgres/Patch/valgrind/valgrind_ent-17.patch

$ CFLAGS='-std=c17' \
  CPPFLAGS="-DUSE_VALGRIND -Og" \
  ./../configure --prefix=${PPG_SRV}/${GIT_PG_VERSION}/Server \
  --enable-debug --enable-tap-tests --enable-cassert --with-icu

$ make -s -j8 

$ make check

$ make -s -j8 -C contrib

$ make check-world



## ! Собираем с 
# git.postgrespro.ru/pgpro-dev/postgrespro/src/backend/utils/misc/guc_tables.c:4424 -> max_wal_segments_prealloc, boot_val 0
# и повторяем tab тесты, смотрим...

$ mpg delete

$ make clean -s

$ CFLAGS='-std=c17' ./../configure --prefix=${PPG_SRV}/${GIT_PG_VERSION}/Server --enable-tap-tests

$ make all

$ make -C src/bin check PROVE_FLAGS='--timer'
```

## Appendix

```bash

echo "Запускаем задачи..."

sleep 10 &
pid1=$!  # Сохраняем PID первого процесса

sleep 5 &
pid2=$!  # Сохраняем PID второго процесса

echo "Будем ждать только процесс $pid1 (10 секунд)..."

wait $pid1 # Ждём только завершения первого sleep

echo "Первый процесс завершился. Второй процесс ($pid2), вероятно, уже тоже закончился."



```

```bash
#  Slave1 - не нужно если запускаем на слайве - pg_basebackup
   pgit \
&&   make -f addon.mk -s prefix stop \
&&   NODE=slave1 \
&&   echo \
"primary_conninfo = 'host=localhost port=51069 user=replicator password=123456'
primary_slot_name = 'slave1_slot'" > ${PPG_SRV}/r-cluster/${NODE}/$(cat .git_pg_version)/Server/../Data/postgresql.auto.conf \
&&   echo '[Ok] recovery.conf' \
&&   make -f addon.mk -s restart
```



```bash
   pgit \
&&   cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # 
     # make -f addon.mk -s conf \
     PPG_CONF=(
       'wal_level = replica     # Включить репликацию'
       'max_wal_senders = 8     # Минимальное количество WAL слотов'
       'wal_keep_segments = 64  # Количество сохраняемых WAL сегментов'
       'hot_standby = on        # Включить горячее резервное копирование'
       'wal_log_hints = on'
       'synchronous_commit = on'
     ) \
&&	 for item in "${PPG_CONF[@]}"; do \
       clean_line=$(echo "$item" | sed 's/#.*$//' | xargs); \
       echo "$clean_line"; \
       param=$(echo "$clean_line" | cut -d'=' -f1); \
       value=$(echo "$clean_line" | cut -d'=' -f2); \
       echo "Param: $$param, Value: $$value"; \
       PARAM="$param" VALUE="$value" make -f addon.mk -s conf; \
	 done \
&&   echo '[OK]'        
```

```bash
   pgit \
&&   cp -f ${PPG_MAKE_ADDON} ${PPG_GIT}/addon.mk \
&&   # 
     # make -f addon.mk -s conf \
     PPG_CONF=(
       'wal_level = replica     # Включить репликацию'
       'max_wal_senders = 8     # Минимальное количество WAL слотов'
       'wal_keep_segments = 64  # Количество сохраняемых WAL сегментов'
       'hot_standby = on        # Включить горячее резервное копирование'
       'wal_log_hints = on'
       'synchronous_commit = on'
     ) \
&&   for item in "${PPG_CONF[@]}"; do ITEM="$item" make -f addon.mk -s item-conf; done \
&&   echo '[OK]'        
```



```sql
-- console - master

SELECT
    relname AS table_name,
    relpages AS pages,
    --pg_size_pretty(relpages * current_setting('block_size')::int) AS size,
    reltuples AS estimated_rows
FROM pg_class c
         JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE relname = 'dat';

SELECT pid, application_name, state, sync_state
FROM pg_stat_replication;

vacuum;

select current_timestamp;

set max_wal_segments_prealloc = 64;

select setting, current_setting(setting) value
from (
         values
             ('log_destination'),
             ('logging_collector'),
             ('log_directory'),
             ('log_filename'),
             ('log_min_messages'),
             ('log_min_duration_statement'),
             ('log_line_prefix'),
             ('shared_buffers'),
             ('max_wal_segments_prealloc')

     ) as t(setting);


insert into dat(pid, n)
values(2,1);

SELECT pg_current_wal_lsn();

CHECKPOINT;

select * from dat where pid = 2;

SELECT *
FROM pg_ls_waldir();


set search_path = postgres,public;

select count(1) from  dat;

select * from stat;
```

```sql
-- console slave

SELECT
    relname AS table_name,
    relpages AS pages,
    --pg_size_pretty(relpages * current_setting('block_size')::int) AS size,
    reltuples AS estimated_rows
FROM pg_class c
         JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE relname = 'dat';
select * from dat where pid = 1;

SELECT pg_last_wal_receive_lsn();

select now()-pg_last_xact_replay_timestamp();


SELECT pg_wal_replay_pause();  -- Приостановить
SELECT pg_wal_replay_resume(); -- Возобновить (это главное!)


&& echo "configure -diff -merge" >> .gitattributes \
&& echo "config.status -diff -merge" >> .gitattributes \

set search_path = postgres,public;

select count(1) from  dat;

select * from stat;



```