
## Vanilla


```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/0/
mkdir -p ${task} ${task}/tmp

export pg=vanilla
export up=origin/master

cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.5432") || echo "[None] <pid> by socket .s.PGSQL.5432"

  test -d ${pg} || git clone git@github.com:postgres/postgres.git ${pg}
  
  cd ${pg} && (
    # ! Need UDP for: git fetch 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${up}
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    git --no-pager tag | grep 'REL_18'
    
      mkdir -p build
      cd build && (
        echo "configure ..."
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
        CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
          --enable-debug --enable-tap-tests --enable-cassert \
          --quiet --prefix=$(pwd)/install
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
        # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
        #   --enable-debug --enable-tap-tests \
        #   --without-readline --without-zlib --without-icu \
        #   --quiet --prefix=$(pwd)/install
        
        echo "install ..."
        make -sj$(nproc) install-world-bin
        
        cd install && (
          file ./bin/initdb
          
          ./bin/initdb -D ./data -k
          
          echo "PGDATA : ${PGDATA}"
     
          export LOG=./data/postgresql.logfile
          export CONF=./data/postgresql.conf
          sed -i "s/^#\?unix_socket_directories = .*$/unix_socket_directories = '\/home\/jomikk\/task\/0\/tmp'/" ${CONF} 
          sed -n '/^unix_socket_directories/{=;p}' ${CONF}
                   
          ./bin/pg_ctl start -D ./data -l ${LOG}
          ./bin/psql --pset=pager=off \
                      -h "${task}/tmp" \
                      -d 'postgres' \
                      -c "select pg_backend_pid(), version(); 
                          select name, setting from pg_settings where name = 'unix_socket_directories'; "
          # Не останавливаем для проведения installcheck
          # ./bin/pg_ctl stop -D ./data
        )
        # cd ..
        # make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 PGHOST='/home/jomikk/task/jmk-1/tmp' || echo "-- [TAP ERR] --"
      ) 
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```



## 1.1. Logical Structure of Database Cluster

A database cluster is a collection of databases managed by a PostgreSQL server.

A PostgreSQL server runs on a single host and manages a single database cluster.

A database is a collection of database objects. In the relational database theory, 
a database object is a data structure used to store or reference data.

Databases themselves are also database objects and are logically separated from each other. 

All the database objects in PostgreSQL are internally managed by respective object identifiers (OIDs), 
which are unsigned 4-byte integers. 

The relations between database objects and their respective OIDs are stored in appropriate system catalogs, 
depending on the type of objects. 

> [Docs, Chapter 52. System Catalogs](https://www.postgresql.org/docs/current/catalogs.html)
> [Docs, Глава 52. Системные каталоги](https://postgrespro.ru/docs/postgresql/18/catalogs)

```sql
-- Список объектов системного каталога
select
    c.oid,
    c.relname, -- Имя системного каталога
    c.relkind,
    pg_catalog.obj_description(c.oid) as description,
    pg_catalog.pg_size_pretty(pg_catalog.pg_total_relation_size(c.oid)) as size
from
    pg_catalog.pg_class c
where
    c.relnamespace = 'pg_catalog'::regnamespace
order by
    c.oid;
```

Опрос системных каталогов дает представление об объектах в кластере баз данных, включая сами базы данных кластера.

```sql
-- базы данных в этом кластере
select 
    oid,    -- OID базы данных определяет директорию файлов объектов базы данных datname в директории base кластера. 
    datname 
from pg_database;

-- 
select * from pg_namespace;

-- таблицы, индексы, последовательности, представления («отношения»)
select relnamespace, relfilenode, oid, relname, * from pg_class;
```


Вопросы:
> 1) По отношению к системному каталогу не говорят таблица системного каталога. Правильно ли понимать, что 
> говоря - системный каталог и подразумевается таблица (куча) хранящая это каталог или это нечто другое?
> 2) Иерархия системных каталогов (by docs - lists the system catalogs). 
> Или как связаны системные каталоги между собой? Как обычные таблицы?
> 3) Как связаны pg_database.oid и pg_class.oid? 
> Уникальны в пределах всего кластера PostgreSQL и не имеют прямой ссылочной связи (нет внешнего ключа)


Глоссарий:
A database cluster - кластер баз данных
A database objects - объекты баз данных


## 1.2. Physical Structure of Database Cluster

A database cluster is basically a single directory, referred to as **base directory**. 

A tablespace in PostgreSQL is a single directory that contains some data outside the base directory.

> [Docs, 66.1. Database File Layout](https://www.postgresql.org/docs/current/storage-file-layout.html)
> [Docs, 66.1. Размещение файлов базы данных](https://postgrespro.ru/docs/postgresql/18/storage-file-layout)

Subdirectory **global** containing cluster-wide tables, such as pg_database

A file **postgresql.auto.conf** used for storing configuration parameters that are set by ALTER SYSTEM.

A file **postmaster.opts** recording the command-line options the server was last started with.

A lock file **postmaster.pid** recording the current postmaster process ID (PID), cluster data directory path, 
postmaster start timestamp, port number, Unix-domain socket directory path (could be empty), 
first valid listen_address (IP address or *, or empty if not listening on TCP), 
and shared memory segment ID (this file is not present after server shutdown)

A database is a subdirectory under the **base subdirectory**.

The database directory names are identical to the respective OIDs.

```bash
# Посмотрим директории соответствующие бд из системного каталога - pg_database
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/0/ pg=vanilla

cd ${task}/${pg}/build/install && (
  echo "base directory:"
    ls -ld ./data/base
    ls -la ./data/base
  echo "databases:"
    ./bin/psql --pset=pager=off \
                -h "${task}/tmp" \
                -d 'postgres' \
                -c "select oid, datname, datctype, datcollate from pg_database order by oid; "
        
)
cd -
```

Each table or index whose size is less than 1GB is stored in a single file under the database directory to which it belongs. 
Tables and indexes are internally managed by individual OIDs, while their data files are managed by the variable, relfilenode. 
The relfilenode values of tables and indexes basically but not always match the respective OIDs

```bash
# Посмотрим директории соответствующие бд из системного каталога - pg_database
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/0/ pg=vanilla

cd ${task}/${pg}/build/install && (
  echo "databases:"
    ./bin/psql --pset=pager=off \
                -h "${task}/tmp" \
                -d 'postgres' \
                -c "drop table if exists some_table1;
                    create table some_table1(id int);
                    select relname, oid, relfilenode from pg_class where relname like 'some_table1';
                    select pg_relation_filepath('some_table1');
                    commit;
                    truncate some_table1;
                    select relname, oid, relfilenode from pg_class where relname like 'some_table1';
                    select pg_relation_filepath('some_table1'); "
)
cd -
```

Мгновенное удаление всех данных: `TRUNCATE some_table1` удалит все строки, которые были в таблице some_table1. 
Сама таблица, её структура (колонки, индексы, ограничения) и права доступа к ней полностью сохраняются,
счётчик последовательности останется на текущем значении. При `TRUNCATE some_table1 RESTART IDENTITY;` данные удалятся, 
и счётчик последовательности сбросится. Следующая вставка начнёт нумерацию заново.

The maximum file size of tables and indexes can be changed using the configuration, 
option `–with-segsize` when building PostgreSQL.

A tablespace in PostgreSQL is an additional data area outside the **base directory**.


Глоссарий:
the layout of a database cluster - структура кластера баз данных



## ? Разделяемая память и локи

Функция _PG_init()
Расширения PostgreSQL представляют собой обычные динамические библиотеки. 
По умолчанию они подгружаются бэкендом по мере надобности. Например, когда пользователь вызывает функцию, предоставляемую расширением. 
При таком поведении системы выделить разделяемую память из расширения несколько затруднительно.

Обойти проблему можно при помощи конфигурационного параметра shared_preload_libraries. 
В нем указывается список динамических библиотек, которые postmaster должен подгрузить во время запуска СУБД. 
Если библиотека экспортирует функцию _PG_init(), происходит ее вызов. 
Из этой функции расширение может зарегистрировать колбэки, запустить фоновый процесс (background worker), и так далее.

Заметьте, что вызов _PG_init() происходит всегда при загрузке библиотеки. 
Определить, была ли библиотека загружена при помощи shared_preload_libraries, 
можно по значению process_shared_preload_libraries_in_progress.

Таким образом, типичный код _PG_init() будет выглядеть как-то так:

#include <postgres.h>
#include <miscadmin.h>
#include <utils/builtins.h>

/* ... */

void
_PG_init(void)
{
if(!process_shared_preload_libraries_in_progress)
elog(FATAL, "Please use shared_preload_libraries");

    elog(INFO, "extension loaded");
}

Вдумчивый читатель на данном этапе мог заметить небольшую проблему.

Дело в том, что для тестирования расширений до сих мор мы использовали простые SQL-тесты. 
Но для такого расширения применить их будет непросто. 
Ведь тест упадет при попытке сделать CREATE EXTENSION, и контроля над postgresql.conf у нас нет.

Это одна из причин, почему PostgreSQL поддерживает второй тип тестов, так называемые TAP-тесты. 
Эти тесты пишутся на языке Perl с использованием фреймворка Test::More. 
Писать их не намного сложнее SQL-тестов, даже если вы не знакомы с синтаксисом Perl. 
В рамках этого поста на TAP-тестах мы подробно останавливаться не будем. 
Заинтересованные читатели могут ознакомиться с полным кодом тестов по ссылке:
https://github.com/afiskon/postgresql-extensions/blob/main/006-shared-memory/t/001_basic.pl. 
Исходники классов, предоставляемых PostgreSQL для написания TAP-тестов, находятся в каталоге src/test/perl.

Fun fact! В самом PostgreSQL есть способ запускать SQL-тесты с измененным postgresql.conf. 
Однако это не работает для сторонних расширений.




```bash
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./configure \
    --enable-debug --enable-tap-tests --enable-injection-points \
    --quiet --prefix=$(pwd)/install
      
  echo "install-world-bin ..."
  make -sj$(nproc) world-bin
  make -s -C src/test/modules/injection_points install

  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery PROVE_TESTS=t/018_page_repair.pl
  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery PROVE_TESTS=t/018_page_repair_failure.pl
  # PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress

 echo "$(pwd)/ci_base/postmaster.log"
 grep VALGRINDERROR ci_base/postmaster.log
```


Postmaster (главный процесс PostgreSQL) выдает BackendID. Его можно сравнить с номером "места" или "слота", который выделяется каждому новому дочернему процессу (бэкенду) при подключении.

В контексте логов Virtual Transaction ID (VTXID) состоит из двух частей и выглядит как BackendID/LocalXID (например, 20/1). Вот что означают эти части:

BackendID (первая часть): Его как раз и присваивает Postmaster каждому новому подключению. Это идентификатор "слота" для дочернего процесса.

LocalXID (вторая часть): Это порядковый номер транзакции, который увеличивается в рамках одного бэкенда. В вашем логе 20/1, а затем 20/2 у одного PID показывает, что это вторая транзакция, выполненная тем же самым подключением.

Поэтому логика такая: Postmaster управляет слотами для подключений (BackendID). Когда приходит новое подключение, оно получает свой BackendID и начинает выполнять транзакции, каждая из которых получает увеличивающийся LocalXID. Именно эта пара и формирует VTXID (XID:[(0)] VTXID:20/1 в вашем логе).

Интересно, что BackendID и MyBackendId в коде — это одно и то же. Это глобальный счетчик, который Postmaster инкрементирует для нового бэкенда, и он может повторно использоваться после завершения работы предыдущего бэкенда с таким же ID.
