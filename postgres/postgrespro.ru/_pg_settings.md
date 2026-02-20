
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
