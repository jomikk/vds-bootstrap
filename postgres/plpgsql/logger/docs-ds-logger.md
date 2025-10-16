
## Введение.

По умолчанию протоколирование и регистрация ошибок (журнал) работы кластера баз данных postgres производится в поток 
stderr операционной системы размещения кластера. 
Доступ пользователей и разработчиков к потоку stderr операционной системы кластера, как правило, сильно ограничен
или закрыт. 
Необходимо перенаправить запись журнала в простой текстовый файл (plain text) включив сборщик сообщений (logging collector).

Местоположения и порядок записи журнала (журналов) определяется настройками кластера баз данных в файле postgresql.conf.

Подробную информацию и описание опций, можно почерпнуть в разделе 19.8 или 20.8 (в зависимости от версии ПГ) 
из документации сообщества разработчиков postgres на базу данных по ссылкам:

+ [Версия 17](https://www.postgresql.org/docs/17/runtime-config-logging.html)
+ [Версия 16](https://www.postgresql.org/docs/16/runtime-config-logging.html)

Используя системное представление можно выяснить текущий файл журнала и его местоположение:
```SQL
select pg_current_logfile();
```

## Необходимые настройки *postgresql.conf*.

Проверка и корректировка параметров сборщика сообщений кластера баз данных затрагивает три условных 
раздела файла конфигурации кластера.

### Раздел параметров отчетности и логирования (REPORTING AND LOGGING).

Проверить текущие значения параметров:

```sql
-- REPORTING AND LOGGING
select setting, current_setting(setting) value
  from (
         values
           ('log_destination'),
           ('logging_collector'),
           ('log_directory'),
           ('log_filename'),
           ('log_min_messages'),
           ('log_min_duration_statement'),
           ('log_line_prefix')
       ) as t(setting);
```

Требуемые значения параметров раздела:

```txt
postgresql.conf:

  #------------------------------------------------------------------------------
  # REPORTING AND LOGGING
  #------------------------------------------------------------------------------

  # Метод записи журнала (methods for logging server messages):
  log_destination = 'sdterr'

  # Выключатель сборщика сообщений (enables the logging collector)
  logging_collector = 'on'

  # Местоположение файлов журнала (absolute path, or relative to the cluster data directory)
  log_directory = '_logger'

  # Шаблон имени файла журнала
  log_filename = 'postgresql-%Y-%m-%d_%H%M%S.log'
  
  # Минимальный уровень логирования журнала
  log_min_messages = info
  
  # Минимальная длительность оператора (в миллисекундах) журнала
  log_min_duration_statement = 5000
  
  # Префикс записи журнала
  log_line_prefix = '%t [%p]: user=%u,db=%d,app=%a,client=%h '
```

**Замечание:** От параметра *log_line_prefix* зависит система регулярных выражений и очередность их применения 
для распознавания и интерпретации значений параметров из записи журнала кластера. 
Смена параметра должна проводится по согласованию и связываться 
с соответствующей системой регулярных выражений. Такая работа производится вручную.

### Раздел параметров клиентских сеансов по умолчанию (CLIENT CONNECTION DEFAULTS).

Проверить список загружаемых разделяемых библиотек:

```sql
-- CLIENT CONNECTION DEFAULTS
select setting, current_setting(setting) value
  from (
         values
           ('shared_preload_libraries'),
           ('session_preload_libraries')
       ) as t(setting);
```

Параметр *session_preload_libraries* должен содержать разделяемую библиотеку auto_explain Такахиро Итагаки, 
такая загрузка обычно используется для загрузки отладочной или профилирующих библиотек в избранных сеансах.  
Перенос значения в параметр *shared_preload_libraries* приведет к загрузке библиотеки при запуске кластера.
Больше описания в [документации](www.postgresql.org/docs/17/runtime-config-client.html#RUNTIME-CONFIG-CLIENT-PRELOAD).

Если запрос вернул параметры с пустым списком или списком, в котором нет библиотеки auto_explain, 
запрос определение параметров определяющих режим работы библиотеки будет так же пустым: 

```sql
-- auto_explain
select setting, current_setting(setting) value
  from (
         values
           ('auto_explain.log_min_duration'),
           ('auto_explain.log_analyze'),
           ('auto_explain.log_buffers'),
           ('auto_explain.log_wal'),
           ('auto_explain.log_timing'),
           ('auto_explain.log_verbose'),
           ('auto_explain.log_nested_statements')
       ) as t(setting)
where exists (select 1
               from (
                     values
                       ('shared_preload_libraries'),
                       ('session_preload_libraries')
                    ) as tt(setting)
              where current_setting(tt.setting) like '%auto_explain%')
;
```

Некоторые параметры могут быть изменены без перезагрузки кластера из сессии с подходящими правами, например: 

```sql
select set_config('auto_explain.log_min_duration', '5000', false);
```

В ином случае будет выведено сообщение об ошибке:

```sql
select set_config('log_rotation_age', '2d', false);
-- Output -- [55P02] ERROR: parameter "log_rotation_age" cannot be changed now

select set_config('max_connections', '102', false);
-- Output -- [55P02] ERROR: parameter "max_connections" cannot be changed without restarting the server
```

Требуемые значения параметров разделяемой библиотеки - auto_explain:

```txt
postgresql.conf:
    
  #------------------------------------------------------------------------------
  # CLIENT CONNECTION DEFAULTS
  #------------------------------------------------------------------------------
  
  # - Загрузка разделяемых библиотек при запуске сервера
  # - Shared Library Preloading -  
  
  # Разделяемая библиотека Такахиро Итагаки - auto_explain. 
  shared_preload_libraries = 'auto_explain'
    
  # - Settings of auto_explain

  auto_explain.log_min_duration = 5000  # интересно рассмотреть случай когда auto_explain.log_min_duration > log_min_duration_statement 

  auto_explain.log_analyze = true

  auto_explain.log_buffers = true
  auto_explain.log_wal = true
  auto_explain.log_timing = true
  auto_explain.log_verbose = true
  auto_explain.log_nested_statements = true
```

Необходимо отметить независимость применения параметров *log_min_duration_statement* и *auto_explain.log_min_duration*
возможно установить значения:

```txt
postgresql.conf:
  
  log_min_duration_statement = 0
  ...
  auto_explain.log_min_duration = 5000 
```

При таких значениях сборщик сообщений будет фиксировать в журнал все выполняемые инструкции, а для запросов 
длящихся более 5 секунд через библиотеку auto_explain актуальный план выполнения запроса. 

### Параметры оптимизации запросов (QUERY TUNING).


```txt
postgresql.conf:
  
  #------------------------------------------------------------------------------
  # QUERY TUNING
  #------------------------------------------------------------------------------
  
  # - Planner Method Configuration -
  
  #enable_async_append = on
  enable_bitmapscan = off
  #enable_gathermerge = on
  #enable_hashagg = on
  enable_hashjoin = off
  #enable_incremental_sort = on
  #enable_indexscan = on
  #enable_indexonlyscan = on
  enable_material = off
  enable_memoize = off
  enable_mergejoin = off
  #enable_nestloop = on
  #enable_parallel_append = on
  #enable_parallel_hash = on
  #enable_partition_pruning = on
  #enable_partitionwise_join = off
  #enable_partitionwise_aggregate = off
  #enable_seqscan = on
  #enable_sort = on
  #enable_tidscan = on
```


## Обработка журнал работы кластера.

### Область применения.

Описан процесс обработки журнала работы кластера в результате которого, данные журнала становятся объектами 
базы данных. В этом случае инструментом анализа журнала становиться интегрированная среда разработки 
(DBeaver, DataGrip, etc) для работы с данными, а языком анализа - язык SQL.

Подобный процесс обработки файлов трассировки (*.trc) MS SQL Server-а доступен в SQL Server Profiler, 
данные открытого в профилировщике файла, через меню File -> Save As -> Trace Table можно сохранить в таблице
с произвольным именем на тестовом сервере, осуществляя далее анализ средствами SQL на SSMS, например:

```sql
select min(tp.StartTime) as TraceStartTime,
       max(tp.EndTime)   as TraceEndTime
  from pTraceProfiler tp
```

Для обработки данных средствами postgres необходимо установить локальную копию.  

Через клиентский процесс мы обращаемся командой copy к одноименной утилите, 
которую запускает ПГ, и ей передаются путь к файлу, который, должен быть доступен для ПГ, 
будет ли это сетевой путь или хитрый локальный не столь важно.

### Установка локального сервера postgres.

По открытой [ссылке](https://github.com/theseus-rs/postgresql-binaries/releases/tag/17.0.0) 
(на момент написания руководства регистрация на github не требуется) загружаем бинарный пакет 17 версии СУБД postgres:

+ Для ОС Windows название бинарного пакета: postgresql-17.0.0-x86_64-pc-windows-msvc.zip
+ Для ОС Linux название бинарного пакета: postgresql-17.0.0-x86_64-unknown-linux-gnu.tar.gz

Создаем структуру директорий по следующему образцу:

- pg.develop
  - data
    - 17.0
  + pgsql
    + 17.0

Для ОС Windows описан процесс размещаем на диске C:\ для ОС Linux в домашней директории пользователя. 
    
Переносим содержание архива в *\pg.develop\pgsql\17.0*, ожидаемая структура 

+ [pg.develop]
  + [data]
    + [17.0]
  + [pgsql]
    + [17.0]
      + [bin]  
      + [include]  
      + [lib]
      + [share]
      + COPYRIGHT    
      + LICENSE  
      + README.md

Если необходимы сообщения главного процесса сервера postgres на английском языке - удалите директорию *\share\locale*  

Инициализация кластера  

ОС Windows:

```txt

/> Set-Location C:\pg.develop\pgsql\17.0\bin

/> Set-Content -Path .\def_pass.txt -Value '123456xyZ' -Encoding 'ascii'

/> .\initdb --pgdata='C:\pg.develop\data\17.0' --locale=ru_RU.utf8 --username='pgdevelop' --auth=md5 --pwfile=def_pass.txt
```

ОС Linux: 

```txt

$ cd ~/pg.develop/pgsql/17.0/bin

$ echo '123456xyZ' > def_pass1.txt

$ ./initdb -D ~/pg.develop/data/17.0 --locale=ru_RU.utf8 --username='pgdevelop' --auth=md5 --pwfile=def_pass.txt
``` 

Запуск/остановка/перезагрузка/проверка

ОС Windows: 

```text

```


ОС Linux: 


```txt
$ cd ~/pg.develop/pgsql/17.0/bin/

$ ./pg_ctl start -D ~/pg.develop/data/17.0 --log='pgdevelop.log' --timeout=120 --options='-h localhost -p 50170'

$ ./pg_ctl stop -D ~/pg.develop/data/17.0

$ ./pg_ctl restart -D ~/pg.develop/data/17.0

$ ./pg_ctl status -D ~/pg.develop/data/17.0
```


### Обработка журнал.

```sql
-- =====================================================================================================================
   -- 1. Creation of the database objects for processing logger's.
-- =====================================================================================================================
drop table if exists log_raw;
drop table if exists log_regex;
drop table if exists log_prefix;
drop table if exists log_file;
drop table if exists log_data;

drop function if exists uploader;
-- =====================================================================================================================
create unlogged 
       table if not exists log_raw (item serial, line text);
create table if not exists log_regex (brief varchar(16) primary key, pattern varchar(255));  
create table if not exists log_prefix (brief varchar(16) primary key, pattern varchar(255));
create table if not exists log_file (id serial, path text unique);
create table if not exists log_data
(
  item int4 primary key,
  next int4 references log_data(item),
  head int,   -- head over line or position over line as start next find pattern
  tp timestamp,   -- time point
  tz varchar(3),  -- timezone
  pid bigint,
  usr text,
  db text,
  app text,
  client text,
  label text,
  duration numeric,
  stack text,
  message text
); 

create or replace function uploader(file text) returns int 
as
$$
begin
  execute format('copy log_raw(line) from %L with (format text, delimiter E''\b'', encoding ''utf-8'')', file);

  return (select count(1) from log_raw);
end
$$
language plpgsql;
-- =====================================================================================================================

insert into log_regex
  (brief, pattern)
values
  ('tp', '(\d{4}-\d{2}-\d{2}\s\d{2}:\d{2}:\d{2})\s+'),
  ('tz', '(...)\s+'),
  ('pid', '\[(\d+)\]:\s+'),
  ('user', 'user=(\[?\w*\]?),'),
  ('db', 'db=(\[?\w*\]?),'),
  ('app', 'app=(\[?\w*\]?),'),
  ('client', 'client=(\[?[0-9.]*\]?)\s+'),
  ('label', '([A-Z]+):\s+'),

  ('duration',  '\s*duration:\s*([0-9]+[.]?[0-9]*)\s*ms'),
  ('statement',  '\s*SQL statement\s*"(\w+\s\w*)')
;
-- =====================================================================================================================
insert
  into log_prefix(brief, pattern)
select 'log_line_prefix',
       tp.pattern || tz.pattern || p.pattern || u.pattern || b.pattern || a.pattern || c.pattern || lb.pattern
  from (values (1)) as t
 inner join log_regex tp
         on tp.brief in ('tp')
 inner join log_regex tz
         on tz.brief in ('tz')
 inner join log_regex p
         on p.brief in ('pid')
 inner join log_regex u
         on u.brief in ('user')
 inner join log_regex b
         on b.brief in ('db')
 inner join log_regex a
         on a.brief in ('app')
 inner join log_regex c
         on c.brief in ('client')
 inner join log_regex lb
         on lb.brief in ('label')
;

select * from log_prefix;

-- =====================================================================================================================
   -- 2. Processing files of logger for upload to analyze.
-- =====================================================================================================================
/*
Go to folder consist files logger.

View your list of files for processing by:

$ ls -l | awk '$9 ~ /^post\w+/ {print $9}'

Next step is created list command for replace \r  from newline windows

echo '#!/bin/sh' > norm.sh | ls -l | awk -v q="'" '$9 ~ /^post\w+/ {print "gawk "q"{gsub(\"\\r\",\"\")}1"q" "$9" > norm-"$9}' >> norm.sh | chmod u+rwx norm.sh

View list command:

$ cat norm.sh

And execute them:

$ ./norm.h

And created list for values:

d() { pwd;} |  echo "$(d)" | ls -l | awk -v q="'" -v dir="$(d)" '$9 ~ /^\w+/ {print "("q""dir"/"$9""q")"}'

ls -l | awk -v q="'" '$9 ~ /^norm-post\w+/ {print ",("q$9q")"}'

deleting windows character \r - carriage return (CR)
gawk '{gsub("\r","")}1'  postgresql-2024-10-08_165017.log > log165017.txt
*/

-- =====================================================================================================================
   -- 3. Let's indicate the list of files to analyze.
-- =====================================================================================================================
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-08_000000.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-08_165017.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_000000.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_061404.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_061610.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_061816.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_062023.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_062228.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_062435.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_062642.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_062849.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_063056.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_063303.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_063514.log');

-- Range of possible identifiers.
select coalesce(min(id),0) as min,
       coalesce(max(id),0) as max
  from log_file
;
-- =====================================================================================================================
   -- 4. Upload files of logger into database.
-- =====================================================================================================================
-- Count rows by log_temp and log_raw
select 'log_raw' as tb, count(1) as rows from log_raw;

-- upload to log_raw
select uploader(path) as count_line
  from log_file
 where id between 1 and 14
;
-- =====================================================================================================================
vacuum full;
-- =====================================================================================================================
delete from log_data;

insert
  into log_data
       (
           item,
           next,
           head,
           tp,
           tz,
           pid,
           usr,
           db,
           app,
           client,
           label
       )
select t.item,
       t.item,
       length(regexp_substr(t.line, p.pattern)),
       cast(regexp_substr(t.line,  p.pattern, 1, 1, 'i', 1) as timestamp),
       cast(regexp_substr(t.line,  p.pattern, 1, 1, 'i', 2) as varchar(3)),
       cast(regexp_substr(t.line,  p.pattern, 1, 1, 'i', 3) as bigint),
       regexp_substr(t.line,  p.pattern, 1, 1, 'i', 4),
       regexp_substr(t.line,  p.pattern, 1, 1, 'i', 5),
       regexp_substr(t.line,  p.pattern, 1, 1, 'i', 6),
       regexp_substr(t.line,  p.pattern, 1, 1, 'i', 7),
       regexp_substr(t.line,  p.pattern, 1, 1, 'i', 8)
       --,t.line
  from      log_raw    t
 inner join log_prefix p
         on p.brief in ('log_line_prefix')
 where regexp_count(t.line, p.pattern, 1) = 1
--   and t.item < 300
 order by t.item;
-- =====================================================================================================================
update log_data
   set next = (select min(p.item) from log_data p where p.item > log_data.item);
-- =====================================================================================================================
update log_data l
   set duration = (select round(cast(regexp_substr(r.line, dr.pattern, 1, 1, 'i', 1) as numeric)/1000.0, 3)
                     from log_data c
                    inner join log_raw r
                            on r.item between l.item and l.next
                    inner join log_regex dr
                            on dr.brief in ('duration')
                    where l.label = 'LOG'
                      and c.label = 'CONTEXT'
                      and c.item  = l.next
                      and regexp_count(r.line,dr.pattern, 1) = 1)
;
-- =====================================================================================================================
update log_data c
   set stack = (select string_agg(regexp_substr(r.line, st.pattern, 1, 1, 'i', 1), ' [=> ')
                     from      log_data l
                    inner join log_raw r
                            on r.item between c.item and c.next
                     inner join log_regex st
                            on st.brief in ('statement')
                    where l.label = 'LOG'
                      and c.label = 'CONTEXT'
                      and c.item  = l.next
                      and regexp_count(r.line,st.pattern, 1) = 1
                      --and l.item in (218560, 221205, 231448)
                    group by l.item --, r.item
                    );
-- =====================================================================================================================
update log_data d
   set message = (select string_agg(cast(case when tt.item = d.item then substr(tt.line, d.head) else tt.line end as text), chr(10))
                    from (select * from log_raw t
                   where t.item between d.item and (d.next - 1)
                   order by t.item) tt
                 )
 where d.item in
 (
select l.item
  from      log_data l
 inner join log_data c
         on c.item = l.next
        and c.label = 'CONTEXT'
  where l.label = 'LOG'
    and l.duration is not null
  union
 select c.item
  from      log_data l
 inner join log_data c
         on c.item = l.next
        and c.label = 'CONTEXT'
  where l.label = 'LOG'
    and l.duration is not null);
-- =====================================================================================================================
-- =====================================================================================================================
select * from log_data order by item;
-- =====================================================================================================================
-- Logger
select  l.item,
        l.tp,
        l.pid,
        l.duration,
        l.label,
        c.label,
        c.stack,
        l.message,
        c.message
  from      log_data l
 inner join log_data c
         on c.item = l.next
        and c.label = 'CONTEXT'
  where l.label = 'LOG'
    and l.duration is not null
 order by l.item;
-- =====================================================================================================================


```

