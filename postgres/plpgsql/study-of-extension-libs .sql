
-- низкоуровневое исследование страниц баз данных
-- https://postgrespro.ru/docs/postgrespro/17/pageinspect

-- https://edu.postgrespro.ru/dba2/dba2_05_mvcc_vacuum.html

CREATE EXTENSION pageinspect;





select pg_backend_pid();

select * from pg_database;


create table data2(c1 varchar(10), c2 varchar(10));

select relfilenode from pg_class where relname= 'data2';

insert into data2 values ('abc', '123');

checkpoint;

update data2
 set c1='def', c2 = '456';


select * from data2;

--Как обычно, используем расширение pageinspect...

CREATE EXTENSION pageinspect;