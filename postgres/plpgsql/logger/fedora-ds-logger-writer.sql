select version();

/*
deleting windows character \r - carriage return (CR)
gawk '{gsub("\r","")}1'  postgresql-2024-10-08_165017.log > log165017.txt
*/

-- =====================================================================================================================
drop table if exists rti_temp;

create temporary table if not exists rti_temp(number_of serial, line varchar(4000));

-- Replace into C:/pg.develop/Task_share_new-TP2024-10-16-13h44m14s038.rti newline on unix style E'\b'
copy rti_temp(line)
from E'/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/log165017.txt' --Task_share_new-TP2024-10-16-13h44m14s038.rti'
with (format text, delimiter E'\b', encoding 'utf-8');

-- =====================================================================================================================

select *,
       unnest(cast(regexp_match(line,'(\d{4}-\d{2}-\d{2}\s\d{2}:\d{2}:\d{2})') as timestamp[]))
  from rti_temp
 where number_of < 3000
 order by  rti_temp.number_of;




drop table if exists rti_file;
drop table if exists rti_data;

create table if not exists rti_file( number_of serial primary key, lines_in int, file varchar(255) unique);

-- номер файла в данных не содержится!!!!
create table if not exists rti_data( id bigint primary key, line varchar(2000));

create or replace
  function Cantor(p bigint, q bigint)
returns bigint
as $$
   begin
     return (select ((p + q)*(p + q) - (3 * p + q) + 2) / 2);
   end
$$
language plpgsql;
-- =====================================================================================================================
drop table if exists rti_temp;

create temporary table if not exists rti_temp(number_of serial, line varchar(2000));

-- Replace into C:/pg.develop/Task_share_new-TP2024-10-16-13h44m14s038.rti newline on unix style E'\b'
copy rti_temp(line)
from E'C:/pg.develop/data/files/RecalcAction.rti' --Task_share_new-TP2024-10-16-13h44m14s038.rti'
with (format text, delimiter E'\b', encoding 'win1251');

insert into rti_file
       (
        lines_in,
        file
       )
select max(number_of),
       E'C:/pg.develop/data/files/RecalcAction.rti' --Task_share_new-TP2024-10-16-13h44m14s038.rti'
  from rti_temp;


select * from rti_file;




insert into rti_data
       (
        id,
        line
       )
select Cantor( f.number_of, t.number_of),
       line
  from rti_temp      t
 inner join rti_file f
         on f.file = E'C:/pg.develop/data/files/RecalcAction.rti'; --Task_share_new-TP2024-10-16-13h44m14s038.rti';
-- =====================================================================================================================

-- 500 rows retrieved starting from 1 in 157 ms (execution: 138 ms, fetching: 19 ms)
-- rti_data
with
line(id)
as
(
 select Cantor(f.number_of, g)
   from rti_file                            f
  inner join generate_series(1, f.lines_in) g
     on 1=1
  where  f.file = E'C:/pg.develop/data/files/RecalcAction.rti'
)
select row_number() over (order by d.id), d.id, d.line
  from rti_data  d
 inner join line l
         on l.id = d.id
 order by d.id;

-- 500 rows retrieved starting from 1 in 1 m 4 s 91 ms (execution: 1 m 4 s 65 ms, fetching: 26 ms)
 select  row_number() over (order by d.id), d.id, d.line
   from rti_file                            f
  inner join generate_series(1, f.lines_in) g
          on 1=1
  inner join  rti_data                      d
          on d.id = Cantor(f.number_of, g)
  where  f.file = E'C:/pg.develop/data/files/RecalcAction.rti';
-- =====================================================================================================================




drop table if exists blog_regex_type;

create table blog_regex_type(id serial primary key, brief varchar(32), unique(brief));

delete from blog_regex_type;

insert into blog_regex_type(brief)
values('Term'),('Delimiter');

select * from blog_regex_type;

create table blog_regex_type_v2(brief varchar(32) primary key);

insert into blog_regex_type_v2(brief)
values('Term'),('Delimiter');


select id from blog_regex_type where brief = 'Term';


drop table if exists blog_regex;

create table blog_regex
(
    id serial primary key,
    regex_type int references blog_regex_type(id),
    brief varchar(16) unique,
    pattern varchar(255)
);

insert into blog_regex(regex_type, brief, pattern)
values ((select id from blog_regex_type where brief = 'Term'), 'NestLevel', 'NestLevel\s*=\s*\d+');
-- Need -> values ('Term', 'NestLevel', 'NestLevel\s*=\s*\d+');  ?

select * from blog_regex;

create table blog_regex_v2
(
    regex_type varchar(32) references blog_regex_type_v2(brief),
    brief varchar(16) primary key,
    pattern varchar(255)
);

insert into blog_regex_v2(regex_type, brief, pattern)
values ('Term', 'NestLevel', 'NestLevel\s*=\s*\d+');

select * from blog_regex_v2;

select pattern from blog_regex_v2 where brief = 'NestLevel';



drop table if exists rti_data;

create table rti_data(id serial, line varchar(2000), context varchar(32));

-- Replace into C:/pg.develop/Task_share_new-TP2024-10-16-13h44m14s038.rti newline on unix style E'\b'
copy rti_data (line)
from E'C:/pg.develop/data/files/Task_share_new-TP2024-10-16-13h44m14s038.rti'
with (format text, delimiter E'\b', encoding 'win1251');


select * from rti_data;


select id,
       regexp_match(line,'(\d{2}\.\d{2}\.\d{4}\s\d{2}:\d{2}:\d{2}\.\d{3,})(\t)'),
       regexp_match(line,'NestLevel\s*=\s*\d+'),
       regexp_match(line,'(\d{2})(\d{2})(\d{2})'),
       cardinality(regexp_match(line,'(\d{2})(\d{2})'))
  from rti_data
 where id < 30


select count(1) from Numbs
