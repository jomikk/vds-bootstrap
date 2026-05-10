
#### 4.1. Лексическая структура

[Link](https://postgrespro.ru/docs/postgresql/current/sql-syntax-lexical)

```sql
create table notebook(note text);

-- Параметр определяет, будет ли обратная косая черта в обычных строковых константах ('...') восприниматься буквально
select *
  from pg_settings
 where name = 'standard_conforming_strings';

-- нет перевода строки
insert into notebook select 'Hello\nworld!';
-- перевод строки по \n
insert into notebook select E'Hello\nworld 2!';

update pg_settings
   set setting = 'off'
 where name = 'standard_conforming_strings';

-- перевод строки по \n
insert into notebook select 'Hello\nworld 3! (off)';
-- нет перевода строки, экранировка \\
insert into notebook select E'Hello\\nworld 4! (off)';

select * from notebook;

```

```sql

select 'pg_file_settings' as method, name, setting as value, applied, error
from pg_file_settings where name = 'huge_page_size';

select * from pg_settings  where name in ('huge_page_size', 'autovacuum_vacuum_threshold', 'work_mem');


select * from pg_settings where context='user' ;--and source='configuration file';
select * from pg_settings where context='postmaster' ;--and source='configuration file';

-- https://postgrespro.ru/docs/enterprise/18/runtime-config-preset
select * from pg_settings where context='internal';

-- https://postgrespro.ru/docs/enterprise/18/runtime-config-developer
select * from pg_settings where context='backend';

-- https://postgrespro.ru/docs/enterprise/18/runtime-config-logging#RUNTIME-CONFIG-LOGGING-WHERE
-- https://postgrespro.ru/docs/enterprise/18/runtime-config-vacuum#RUNTIME-CONFIG-AUTOVACUUM
-- ...
select category, count(*) from pg_settings where context='sighup' group by category;


-- https://postgrespro.ru/docs/enterprise/18/runtime-config?lang=en
-- https://postgrespro.ru/docs/enterprise/18/runtime-config?lang=ru
select context, category, count(*),
       (select string_agg(t.name,',')
          from pg_settings t
         where (t.context, t.category) = (tt.context, tt.category)
           and t.name in ('huge_page_size', 'autovacuum_vacuum_threshold', 'work_mem'))
  from pg_settings tt
 group by context, category
 order by context, category;


select context, count(*) from pg_settings group by context;



```