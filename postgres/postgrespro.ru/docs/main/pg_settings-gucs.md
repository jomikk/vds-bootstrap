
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



```sql
-- https://postgrespro.ru/docs/postgrespro/18/view-pg-file-settings
     
-- Посмотреть контекст и категорию gucs
    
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

-- https://postgrespro.ru/docs/enterprise/18/runtime-config-preset
select * from pg_settings where context='internal';

-- https://postgrespro.ru/docs/enterprise/18/runtime-config-developer
select * from pg_settings where context='backend';
```


```bash
export pg=ent-16 test=p1

declare -A gucs=(
    [u1]="user:work_mem:16MB"
    [u2]="user:maintenance_work_mem:8MB"
    [p1]="postmaster:huge_page_size:4MB"
    [p2]="postmaster:min_dynamic_shared_memory:160MB"
    [s1]="sighup:log_rotation_size:160MB"
    [s2]="sighup:autovacuum_vacuum_threshold:5"
)

cd ~/task/7219/${pg}/build/install/ && (
  echo "pwd : $(pwd)"
  
  if [[ -n "${gucs[$test]}" ]]; then
    IFS=':' read -r context guc value <<< "${gucs[$test]}"
    export context guc value
  else
    echo "Unknown test : $test"
    exit 1
  fi
  
  export log=./data/postgresql.logfile
  export conf=./data/postgresql.conf

  export stmt="
               select 'current_setting' as method, '${guc}' as name, current_setting('${guc}') as value;
               select 'pg_file_settings' as method, name, setting as value, applied, error  
                 from pg_file_settings where name = '${guc}';
             "
             
  get-guc() {
    sed -n "/^#\?${guc}/{=;p}" ${conf}
    echo
    ./bin/psql --pset=pager=off -d "postgres" -c "${stmt}"
  }
       
  echo "Get guc (by ${conf}):"
  get-guc
 
  echo "Try set guc :"
  sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}  
  # Для gucs из контекста (pg_file_settings.context) postmaster, 
  # не проходит проверка применимости значения, совпадает с ванильным поведением,
  # при установке того же значения проверка проходит успешно.
  get-guc
             
  echo "Restart ... "
  ./bin/pg_ctl restart -D ./data -l ${log}
  
  echo; echo "Check guc :"
  get-guc
)
cd -
```

```text
Антон Мельников (26.03.2026 13:22):
Нормальное поведение. 
Вот это:
postgres=# select 'pg_file_settings' as method, name, setting as value, applied, error from pg_file_settings where name = 'huge_page_size';
method            | name           | value | applied |error
------------------+----------------+-------+---------+------------------------------
 pg_file_settings | huge_page_size | 4MB   | f       | setting could not be applied
(1 row)
после того, как новое значение huge_page_size записано в postgresql.conf означает, 
что новое значение не может быть применено без перезагрузки сервера.
Можно убедиться, что применение нового значения запланировано и ожидается:
postgres=# SELECT name, setting, pending_restart FROM pg_settings WHERE name = 'huge_page_size';
name            | setting | pending_restart 
----------------+---------+-----------------
 huge_page_size | 0       | t
(1 row)

Антон Мельников (26.03.2026 13:28):
На первый взгляд есть некая логическая кривость в описании столбца applied

applied bool
True if the value can be applied successfully

Тут по смыслу получается, это относится только к применению без перезагрузки сервера.
Но упоминание об этом есть дальше по тексту:
If an individual setting cannot be applied (e.g., invalid value, or the setting cannot be changed after server start)

Если бы это была наша документация, то я бы предложил сделать более четкие и однозначные формулировки. А для ванилы не знаю, стоит ли этим заморачиваться
```

