select version();

CREATE SCHEMA partition_by_ref_schema;

SET search_path = partition_by_ref_schema, public;

-- =====================================================================================================================

drop table if exists parents cascade;

create table parents
(
    parent serial,
    parent_info varchar(64),
    parent_date date,
    constraint parents_pk primary key (parent)
) partition by range(parent_date);
--> [0A000] ERROR: unique constraint on partitioned table must include all partitioning columns
--> Detail: PRIMARY KEY constraint on table "parents" lacks column "parent_date" which is part of the partition key.

create table parents
(
    parent serial,
    parent_date date,
    parent_info varchar(64),
    constraint parents_pk primary key (parent, parent_date)
) partition by range (parent_date);
--> Ok

create table part_1_parents partition of parents for values from ('2025-01-01') TO ('2025-04-01');
create table part_2_parents partition of parents for values from ('2025-04-01') TO ('2025-07-01');
create table part_3_parents partition of parents for values from ('2025-07-01') TO ('2025-10-01');
create table part_4_parents partition of parents for values from ('2025-10-01') TO ('2026-01-01');
create table part_5_parents partition of parents for values from ('2026-01-01') TO ('2026-02-01');

insert into parents(parent_date, parent_info)
     select ('2025-01-01'::date + (random()*365)::int)::date, gen_random_uuid()::varchar(36)
       from generate_series(1, 500);

explain analyse
         select * from parents where parent = 5;
/* стратегия верная, иду по всем секциям, так как глобального индексирования нет, и ищу попадание в индекс на партиции.
Append  (cost=4.16..47.57 rows=10 width=154) (actual time=0.013..0.041 rows=1 loops=1)
  ->  Bitmap Heap Scan on part_1_parents parents_1  (cost=4.16..9.50 rows=2 width=154) (actual time=0.013..0.013 rows=1 loops=1)
        Recheck Cond: (parent = 5)
        Heap Blocks: exact=1
        ->  Bitmap Index Scan on part_1_parents_pkey  (cost=0.00..4.16 rows=2 width=0) (actual time=0.003..0.003 rows=1 loops=1)
              Index Cond: (parent = 5)
  ->  Bitmap Heap Scan on part_2_parents parents_2  (cost=4.16..9.50 rows=2 width=154) (actual time=0.008..0.008 rows=0 loops=1)
        Recheck Cond: (parent = 5)
        ->  Bitmap Index Scan on part_2_parents_pkey  (cost=0.00..4.16 rows=2 width=0) (actual time=0.007..0.007 rows=0 loops=1)
              Index Cond: (parent = 5)
  ->  Bitmap Heap Scan on part_3_parents parents_3  (cost=4.16..9.50 rows=2 width=154) (actual time=0.005..0.005 rows=0 loops=1)
        Recheck Cond: (parent = 5)
        ->  Bitmap Index Scan on part_3_parents_pkey  (cost=0.00..4.16 rows=2 width=0) (actual time=0.004..0.004 rows=0 loops=1)
              Index Cond: (parent = 5)
  ->  Bitmap Heap Scan on part_4_parents parents_4  (cost=4.16..9.50 rows=2 width=154) (actual time=0.008..0.008 rows=0 loops=1)
        Recheck Cond: (parent = 5)
        ->  Bitmap Index Scan on part_4_parents_pkey  (cost=0.00..4.16 rows=2 width=0) (actual time=0.003..0.003 rows=0 loops=1)
              Index Cond: (parent = 5)
  ->  Bitmap Heap Scan on part_5_parents parents_5  (cost=4.16..9.50 rows=2 width=154) (actual time=0.005..0.005 rows=0 loops=1)
        Recheck Cond: (parent = 5)
        ->  Bitmap Index Scan on part_5_parents_pkey  (cost=0.00..4.16 rows=2 width=0) (actual time=0.004..0.004 rows=0 loops=1)
              Index Cond: (parent = 5)
Planning Time: 0.281 ms
Execution Time: 0.100 ms
*/

explain analyse
         select * from parents where parent = 5 and parent_date = '2025-01-18'::date;
/* фильтр, а не попадание в индекс (Возможно мало данных и последовательно сканирование более приемлемая стратегия), партицию определил правильно?!
Seq Scan on part_1_parents parents  (cost=0.00..3.86 rows=1 width=45) (actual time=0.027..0.036 rows=1 loops=1)
  Filter: ((parent = 5) AND (parent_date = '2025-01-18'::date))
  Rows Removed by Filter: 123
Planning Time: 0.137 ms
Execution Time: 0.056 ms
*/

drop table if exists children cascade;

create table children
(
    child serial, -- добавить primary key,
    parent int,
    parent_date date,
    child_info varchar(64),
    constraint children_fk foreign key(parent,parent_date) references parents(parent, parent_date)
) partition by reference(children_fk);

insert into children(parent, parent_date, child_info)
     select parent, parent_date, gen_random_uuid()::varchar(36)
from parents, generate_series(1,2);

explain analyse
         select * from parents p inner join children c on p.parent = c.parent and p.parent_date = c.parent_date where p.parent = 27;

-- =====================================================================================================================

drop table if exists parents2 cascade;

create table parents2
(
    parent serial,
    parent_g int generated always as (parent) stored,
    parent_date  date,
    parent_info  varchar(64),
    constraint parents2_pk  primary key (parent, parent_date)
) partition by range (parent_date);
--> Ok

create table part_1_parents2 partition of parents2 for values from ('2025-01-01') TO ('2025-04-01');
create table part_2_parents2 partition of parents2 for values from ('2025-04-01') TO ('2025-07-01');
create table part_3_parents2 partition of parents2 for values from ('2025-07-01') TO ('2025-10-01');
create table part_4_parents2 partition of parents2 for values from ('2025-10-01') TO ('2026-01-01');
create table part_5_parents2 partition of parents2 for values from ('2026-01-01') TO ('2026-02-01');

insert into parents2(parent_date, parent_info)
--     select parent_date, parent_info from parents;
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
/* не совсем ожидаемая стратегия, по глабальному ключу идем за датой , это дает первичный ключ и понимание какая конкретная секция дочерней таблицы нам нужна.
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

select * from children2;

-- ++++++++++++++++++++++++++++++++++++++++++++++

drop table if exists parents cascade;

create table parents
(
    parent serial primary key,
    parent_date date,
    name int,
    status varchar(10),
    amount decimal(10, 2) default 0,
    constraint parents_names_fk  foreign key(name) references names(name)
);

create or replace function get_name()
    returns int AS $$
begin
  return ( random() * (select nms-1 from configure) )::int + 1;
end
$$ LANGUAGE plpgsql;

create or replace function get_parent_date()
    returns date AS $$
begin
    return ('2025-01-01'::date + (random()*365)::int )::date;
end
$$ LANGUAGE plpgsql;

create or replace function get_status()
    returns varchar(10) AS $$
begin
    return case when random() > 0.4 then 'mom' else 'dad' end;
end
$$ LANGUAGE plpgsql;


insert into parents(parent_date, name, status)
select get_parent_date(),
       get_name(),
       get_status()
 from generate_series(1, (select prn from configure));


select count(1) from parents;
select * from parents limit 100;

-- ++++++++++++++++++++++++++++++++++++++++++++++

drop table if exists children cascade;

create table children
(
    child serial primary key,
    parent int,
    toy int,
    units decimal(6, 0),
    constraint children_parents_fk foreign key(parent) references parents(parent),
    constraint children_toys_fk foreign key(toy) references toys(toy)
);

create or replace function get_toy()
    returns int AS $$
begin
    return ( random() * (select tys-1 from configure) )::int + 1;
end
$$ LANGUAGE plpgsql;

create or replace function get_units()
    returns int AS $$
begin
    return (random() * 20)::decimal(6, 0) + 1.0;
end
$$ LANGUAGE plpgsql;

insert into children(parent, toy, units)
select o.parent ,get_toy(), get_units()
  from parents o,
      generate_series(1, (random()*(select cld from configure))::int );

select count(1) from children;

-- ++++++++++++++++++++++++++++++++++++++++++++++

explain analyse select *
  from parents p
 inner join names n on n.name = p.name
where p.parent = 5;
/* ожидаемо
Hash Join  (cost=8.31..12.84 rows=1 width=60) (actual time=0.034..0.047 rows=1 loops=1)
  Hash Cond: (n.name = p.name)
  ->  Seq Scan on names n  (cost=0.00..4.00 rows=200 width=41) (actual time=0.008..0.018 rows=200 loops=1)
  ->  Hash  (cost=8.29..8.29 rows=1 width=19) (actual time=0.011..0.012 rows=1 loops=1)
        Buckets: 1024  Batches: 1  Memory Usage: 9kB
        ->  Index Scan using parents_pkey on parents p  (cost=0.28..8.29 rows=1 width=19) (actual time=0.008..0.008 rows=1 loops=1)
              Index Cond: (parent = 5)
Planning Time: 0.164 ms
Execution Time: 0.065 ms
*/

create index children_parent_idx on children(parent);
reindex index children_parent_idx;

-- по общему индексу родитель-ребенок
explain analyse select *
from parents p
         inner join children c on c.parent = p.parent
where c.child = 5;
/*
Nested Loop  (cost=0.70..16.75 rows=1 width=36) (actual time=0.041..0.043 rows=1 loops=1)
  ->  Index Scan using children_pkey on children c  (cost=0.42..8.44 rows=1 width=17) (actual time=0.011..0.012 rows=1 loops=1)
        Index Cond: (child = 50)
  ->  Index Scan using parents_pkey on parents p  (cost=0.28..8.29 rows=1 width=19) (actual time=0.026..0.026 rows=1 loops=1)
        Index Cond: (parent = c.parent)
Planning Time: 0.164 ms
Execution Time: 0.060 ms
*/

-- становится хорошо после добавления  children_parent_idx
select *
  from parents p
 inner join children c on c.parent = p.parent
where p.parent = 5;

select sum(c.units)
  from parents p
         inner join children c on c.parent = p.parent
where p.parent_date < '2025-02-01'::date;


select p.parent_date, sum(c.units)
from parents p
         inner join children c on c.parent = p.parent
where p.parent_date < '2025-12-01'::date
group by p.parent_date;

-- =====================================================================================================================
-- секционирование.

drop table if exists parents2 cascade;

create table parents2
(
    parent serial primary key,
    parent_date date,
    name int,
    status varchar(10),
    amount decimal(10, 2) default 0,
    --constraint parent_parent_date_pk  primary key (parent, parent_date),
    constraint parents2_names_fk  foreign key(name) references names(name)
) partition by range (parent_date);
--> [0A000] ERROR: unique constraint on partitioned table must include all partitioning columns
--> Detail: PRIMARY KEY constraint on table "parents2" lacks column "parent_date" which is part of the partition key.

create table parents2
(
    parent serial,
    parent_date date,
    name int,
    status varchar(10),
    amount decimal(10, 2) default 0,
    constraint parent2_parent_parent_date_pk  primary key (parent, parent_date),
    constraint parents2_names_fk  foreign key(name) references names(name)
) partition by range (parent_date);
--> Ok

create table part_1_parents2 partition of parents2 for values from ('2025-01-01') TO ('2025-02-01');
create table part_2_parents2 partition of parents2 for values from ('2025-02-01') TO ('2025-03-01');
create table part_3_parents2 partition of parents2 for values from ('2025-03-01') TO ('2025-04-01');
create table part_4_parents2 partition of parents2 for values from ('2025-04-01') TO ('2025-05-01');
create table part_5_parents2 partition of parents2 for values from ('2025-05-01') TO ('2025-06-01');
create table part_6_parents2 partition of parents2 for values from ('2025-06-01') TO ('2025-07-01');
create table part_7_parents2 partition of parents2 for values from ('2025-07-01') TO ('2025-08-01');
create table part_8_parents2 partition of parents2 for values from ('2025-08-01') TO ('2025-09-01');
create table part_9_parents2 partition of parents2 for values from ('2025-09-01') TO ('2025-10-01');
create table part_10_parents2 partition of parents2 for values from ('2025-10-01') TO ('2025-11-01');
create table part_11_parents2 partition of parents2 for values from ('2025-11-01') TO ('2025-12-01');
create table part_12_parents2 partition of parents2 for values from ('2025-12-01') TO ('2026-01-01');
create table part_13_parents2 partition of parents2 for values from ('2026-01-01') TO ('2026-02-01');


insert into parents2(parent_date, name, status)
select parent_date, name, status from parents;



explain analyse select *
                from parents2 p
                       --  inner join names n on n.name = p.name
                where p.parent = 5;
/* обалдеть...
Hash Join  (cost=43.66..48.57 rows=16 width=71) (actual time=0.118..0.133 rows=1 loops=1)
  Hash Cond: (n.name = p.name)
  ->  Seq Scan on names n  (cost=0.00..4.00 rows=200 width=41) (actual time=0.010..0.020 rows=200 loops=1)
  ->  Hash  (cost=43.46..43.46 rows=16 width=31) (actual time=0.095..0.096 rows=1 loops=1)
        Buckets: 1024  Batches: 1  Memory Usage: 9kB
        ->  Append  (cost=0.00..43.46 rows=16 width=31) (actual time=0.056..0.094 rows=1 loops=1)
              ->  Seq Scan on part_1_parents2 p_1  (cost=0.00..2.50 rows=1 width=19) (actual time=0.009..0.009 rows=0 loops=1)
                    Filter: (parent = 5)
                    Rows Removed by Filter: 120
              ->  Seq Scan on part_2_parents2 p_2  (cost=0.00..2.44 rows=1 width=19) (actual time=0.008..0.008 rows=0 loops=1)
                    Filter: (parent = 5)
                    Rows Removed by Filter: 115
              ->  Seq Scan on part_3_parents2 p_3  (cost=0.00..2.42 rows=1 width=19) (actual time=0.007..0.007 rows=0 loops=1)
                    Filter: (parent = 5)
                    Rows Removed by Filter: 114
              ->  Seq Scan on part_4_parents2 p_4  (cost=0.00..2.38 rows=1 width=19) (actual time=0.007..0.007 rows=0 loops=1)
                    Filter: (parent = 5)
                    Rows Removed by Filter: 110
              ->  Seq Scan on part_5_parents2 p_5  (cost=0.00..2.50 rows=1 width=19) (actual time=0.007..0.007 rows=0 loops=1)
                    Filter: (parent = 5)
                    Rows Removed by Filter: 120
              ->  Seq Scan on part_6_parents2 p_6  (cost=0.00..2.66 rows=1 width=19) (actual time=0.007..0.007 rows=0 loops=1)
                    Filter: (parent = 5)
                    Rows Removed by Filter: 133
              ->  Seq Scan on part_7_parents2 p_7  (cost=0.00..2.56 rows=1 width=19) (actual time=0.007..0.007 rows=0 loops=1)
                    Filter: (parent = 5)
                    Rows Removed by Filter: 125
              ->  Seq Scan on part_8_parents2 p_8  (cost=0.00..2.60 rows=1 width=19) (actual time=0.004..0.007 rows=1 loops=1)
                    Filter: (parent = 5)
                    Rows Removed by Filter: 127
              ->  Seq Scan on part_9_parents2 p_9  (cost=0.00..2.70 rows=1 width=19) (actual time=0.007..0.007 rows=0 loops=1)
                    Filter: (parent = 5)
                    Rows Removed by Filter: 136
              ->  Seq Scan on part_10_parents2 p_10  (cost=0.00..2.62 rows=1 width=19) (actual time=0.007..0.007 rows=0 loops=1)
                    Filter: (parent = 5)
                    Rows Removed by Filter: 130
              ->  Seq Scan on part_11_parents2 p_11  (cost=0.00..2.65 rows=1 width=19) (actual time=0.007..0.007 rows=0 loops=1)
                    Filter: (parent = 5)
                    Rows Removed by Filter: 132
              ->  Seq Scan on part_12_parents2 p_12  (cost=0.00..2.70 rows=1 width=19) (actual time=0.008..0.008 rows=0 loops=1)
                    Filter: (parent = 5)
                    Rows Removed by Filter: 136
              ->  Bitmap Heap Scan on part_13_parents2 p_13  (cost=4.18..12.64 rows=4 width=66) (actual time=0.004..0.004 rows=0 loops=1)
                    Recheck Cond: (parent = 5)
                    ->  Bitmap Index Scan on part_13_parents2_pkey  (cost=0.00..4.18 rows=4 width=0) (actual time=0.002..0.002 rows=0 loops=1)
                          Index Cond: (parent = 5)
Planning Time: 0.907 ms
Execution Time: 0.164 ms
*/

drop table if exists parents3 cascade;

create table parents3
(
    parent serial,
    parent_g int generated always AS (parent) stored,
    parent_date date,
    name int,
    status varchar(10),
    amount decimal(10, 2) default 0,
    constraint parents3_parent_parent_date_pk  primary key (parent, parent_date),
    constraint parents3_names_fk  foreign key(name) references names(name)
) partition by range (parent_date);
--> Ok

create table part_1_parents3 partition of parents3 for values from ('2025-01-01') TO ('2025-02-01');
create table part_2_parents3 partition of parents3 for values from ('2025-02-01') TO ('2025-03-01');
create table part_3_parents3 partition of parents3 for values from ('2025-03-01') TO ('2025-04-01');
create table part_4_parents3 partition of parents3 for values from ('2025-04-01') TO ('2025-05-01');
create table part_5_parents3 partition of parents3 for values from ('2025-05-01') TO ('2025-06-01');
create table part_6_parents3 partition of parents3 for values from ('2025-06-01') TO ('2025-07-01');
create table part_7_parents3 partition of parents3 for values from ('2025-07-01') TO ('2025-08-01');
create table part_8_parents3 partition of parents3 for values from ('2025-08-01') TO ('2025-09-01');
create table part_9_parents3 partition of parents3 for values from ('2025-09-01') TO ('2025-10-01');
create table part_10_parents3 partition of parents3 for values from ('2025-10-01') TO ('2025-11-01');
create table part_11_parents3 partition of parents3 for values from ('2025-11-01') TO ('2025-12-01');
create table part_12_parents3 partition of parents3 for values from ('2025-12-01') TO ('2026-01-01');
create table part_13_parents3 partition of parents3 for values from ('2026-01-01') TO ('2026-02-01');


-- Что будет быстрее с parents или parents2?
insert into parents3(parent_date, name, status)
select parent_date, name, status from parents;

insert into parents3(parent_date, name, status)
select parent_date, name, status from parents2;



CREATE EXTENSION pgpro_gbtree;

CREATE INDEX parents3_name_gidx ON parents3 USING gbtree (name);
CREATE INDEX parents3_parent_gidx ON parents3 USING gbtree (parent_g);

explain analyse select *
                from parents3 p
                       --  inner join names n on n.name = p.name
                where p.parent_g = 5;
/*
Hash Join  (cost=8.29..13.05 rows=1 width=41) (actual time=0.165..0.177 rows=1 loops=1)
  Hash Cond: (n.name = p.name)
  ->  Seq Scan on names n  (cost=0.00..4.00 rows=200 width=41) (actual time=0.007..0.018 rows=200 loops=1)
  ->  Hash  (cost=8.29..8.29 rows=0 width=0) (actual time=0.142..0.142 rows=1 loops=1)
        Buckets: 1024  Batches: 1  Memory Usage: 9kB
        ->  Index Scan using parents2_parent_idx on parents2 p  (cost=0.28..8.29 rows=0 width=0) (actual time=0.139..0.140 rows=1 loops=1)
              Index Cond: (parent_g = 5)
Planning Time: 0.137 ms
Execution Time: 0.193 ms
*/




create index parents_paernt_idx on parents(parent);
reindex index parents_paernt_idx;

explain analyse select *
                from parents2 p
                         inner join names n on n.name = p.name
                where p.parent = 5;
/* индекс не помог */


explain analyse select *
                from parents2 p
                         inner join names n on n.name = p.name
                where p.parent = 5
                  and p.parent_date = '2025-08-29';

-- свободно переместил
explain analyse update parents2
                   set parent_date = '2025-01-29'
                 where parent = 5
                   and parent_date = '2025-08-29';

-- ++++++++++++++++++++++++++++++++++++++++++++++

drop table if exists children2 cascade;

create table children2
(
    child serial,
    parent int,
    parent_date date,
    toy int,
    units decimal(6, 0),
    constraint children2_parents2_fk foreign key(parent,parent_date) references parents2(parent, parent_date),
    constraint children2_toys_fk foreign key(toy) references toys(toy)
) partition by reference(children2_parents2_fk);

/* ! партиции видны в обозревателе бд как обычные таблицы */

insert into children2(parent, parent_date, toy, units)
select p.parent, p.parent_date, c.toy, c.units
  from children c
 inner join parents2 p
         on c.parent = p.parent;


explain analyse select *
from parents2 p
         inner join children2 c on c.parent = p.parent
where p.parent = 5;
/* жесть полная по всем партициям */

SET pg_hint_plan.enable_hint = on;
SET pg_hint_plan.enable_hint_table = on;

explain analyse /*+ IndexScan(part_8_parents2 part_8_parents2_parent_idx) */ select *
                  from parents2 p
               --  inner join children2 c on c.parent = p.parent
                 where p.parent = 5
                   and p.parent_date = '2025-08-29';




drop table if exists children3 cascade;

create table children3
(
    child serial,
    parent int,
    parent_date date,
    toy int,
    units decimal(6, 0),
    constraint children3_parents3_fk foreign key(parent,parent_date) references parents3(parent, parent_date),
    constraint children3_toys_fk foreign key(toy) references toys(toy)
) partition by reference(children3_parents3_fk);

/* ! партиции видны в обозревателе бд как обычные таблицы */

insert into children3(parent, parent_date, toy, units)
select p.parent, p.parent_date, c.toy, c.units
from children c
         inner join parents2 p
                    on c.parent = p.parent;



select * from children2_part_7_parents2;

drop table children2_part_7_parents2 cascade;

select * from pg_class where relname in ('children2_part_5_parents2','part_5_parents2','children2_part_2_parents2','part_8_parents2','parents2', 'children2');

SELECT * FROM pg_partitioned_table
WHERE parenttablename = 'parents2';


SELECT
    p.relname AS partition_name,
    pp.relname AS parent_table,
    pg_get_expr(c.relpartbound, c.oid) AS partition_bound,
    pg_get_partkeydef(p.oid) AS partition_key,
*
FROM pg_inherits i
         JOIN pg_class p ON i.inhrelid = p.oid
         JOIN pg_class pp ON i.inhparent = pp.oid
         JOIN pg_partitioned_table pt ON pp.oid = pt.partrelid
         JOIN pg_class c ON p.oid = c.oid
WHERE pp.relname in ('parents2', 'children2');

SELECT  c.oid::pg_catalog.regclass,
        c.relpersistence,
        c.relkind,
        i.inhdetachpending,
        pg_catalog.pg_get_expr(c.relpartbound, c.oid)
FROM    pg_catalog.pg_class c, pg_catalog.pg_inherits i
WHERE   c.oid = i.inhrelid --AND i.inhparent = ANY($1)
ORDER BY pg_catalog.pg_get_expr(c.relpartbound, c.oid) = 'DEFAULT',
         c.oid::regclass::text COLLATE "C";


select * from pg_partitioned_table;



CREATE UNIQUE INDEX global_index ON parents2(parent) GLOBAL;


create or replace function get_name()
    returns int AS $$
begin
    return ( random() * (select nms-1 from configure) )::int + 1;
end
$$ LANGUAGE plpgsql;

create or replace function get_parent_date()
    returns date AS $$
begin
    return ('2025-01-01'::date + (random()*365)::int )::date;
end
$$ LANGUAGE plpgsql;

create or replace function get_status()
    returns varchar(10) AS $$
begin
    return case when random() > 0.4 then 'mom' else 'dad' end;
end
$$ LANGUAGE plpgsql;


insert into parents2(parent_date, name, status)
select get_parent_date(),
       get_name(),
       get_status()
from generate_series(1, (select prn from configure));


select count(1) from parents;
select * from parents limit 100;














-- =====================================================================================================================
-- =====================================================================================================================
-- =====================================================================================================================
-- case by two-dimension the PARTITION BY RANGE

drop table if exists orders3;

-- Different order of columns in table/partition key for orders table and orders_3 partition.
CREATE TABLE orders3 (
                         extra        int,
                         customer_id  bigint,
                         order_date   date,
                         CONSTRAINT orders3_pk PRIMARY KEY(order_date, extra)
) PARTITION BY RANGE(order_date);
--> completed in 6 ms

CREATE TABLE part_1_orders3 PARTITION OF orders3 FOR VALUES FROM ('2026-01-01') TO ('2026-04-01')
    PARTITION BY RANGE (extra);
--> completed in 15 ms

CREATE TABLE part_11_orders3 PARTITION OF part_1_orders3 FOR VALUES FROM (1) TO (100);
--> completed in 15 ms

CREATE TABLE part_12_orders3 PARTITION OF part_1_orders3 FOR VALUES FROM (100) TO (200);
--> completed in 15 ms


CREATE TABLE part_2_orders3 PARTITION OF orders3 FOR VALUES FROM ('2026-04-01') TO ('2026-08-01')
    PARTITION BY RANGE (extra);
--> completed in 15 ms

CREATE TABLE part_21_orders3 PARTITION OF part_2_orders3 FOR VALUES FROM (1) TO (100);
--> completed in 15 ms

CREATE TABLE part_22_orders3 PARTITION OF part_2_orders3 FOR VALUES FROM (100) TO (200);
--> completed in 15 ms

insert into orders3 values (50,11,'2026-01-25');


--insert into orders3 values (150,11,'2026-01-25');
-- > 1 row affected in 14 ms

insert into orders3 values (25,11,'2026-04-25');
--> 1 row affected in 13 ms

select * from part_1_orders3;

select * from part_11_orders3;
--> (50,11,'2026-01-25');

select * from part_12_orders3;

select * from part_2_orders3;

select * from part_21_orders3;
--> (25,11,'2026-04-25');

select * from part_22_orders3;



select * from orders3 where order_date = '2026-01-25'; --, extra;

select * from orders3 where extra = 50;

select * from orders3 where order_date = '2026-01-25' and extra = 50;



CREATE TABLE order3_items (extra        int,
                             order_date  date,
                             product_id  bigint,
                             unit_price  numeric,
                             quantity    bigint,
                             CONSTRAINT order3_items_fk FOREIGN KEY(order_date, extra) REFERENCES orders3(order_date, extra)
) PARTITION BY REFERENCE(order3_items_fk);


insert into order3_items values (50,'2026-01-25', 123,18.34,12345678);


select product_id, unit_price
    from orders3 o
 inner join order3_items oi
    on oi.extra = o.extra
-- and oi.order_date = o.order_date;





drop table if exists orders cascade ;

CREATE TABLE orders
(
    order_id     serial, -- de-facto is primary key
    customer_id  bigint,
    order_date   date
    --CONSTRAINT orders_parent_pk PRIMARY KEY(order_id, order_date)
) PARTITION BY RANGE(order_date);

CREATE INDEX  orders_serial_index ON orders (order_id);

CREATE TABLE orders_part_1 PARTITION OF orders FOR VALUES FROM ('2026-01-01') TO ('2026-04-01');
CREATE TABLE orders_part_2 PARTITION OF orders FOR VALUES FROM ('2026-04-01') TO ('2026-07-01');
CREATE TABLE orders_part_3 PARTITION OF orders FOR VALUES FROM ('2026-07-01') TO ('2026-10-01');
CREATE TABLE orders_part_4 PARTITION OF orders FOR VALUES FROM ('2026-10-01') TO ('2027-01-01');

insert into orders (customer_id, order_date)
select cst,dt
from generate_series('2026-01-01'::timestamp, '2026-12-31'::timestamp,'20 day'::interval) as dt,
     generate_series(1,3) as cst;

explain select * from orders where order_date = '2026-05-21';
/*
Seq Scan on orders_part_2 orders  (cost=0.00..33.12 rows=9 width=16)
  Filter: (order_date = '2026-05-21'::date)
*/

explain select * from orders where order_id = 27;
/*
Append  (cost=4.22..59.24 rows=36 width=16)
  ->  Bitmap Heap Scan on orders_part_1 orders_1  (cost=4.22..14.76 rows=9 width=16)
        Recheck Cond: (order_id = 27)
        ->  Bitmap Index Scan on orders_part_1_order_id_idx  (cost=0.00..4.22 rows=9 width=0)
              Index Cond: (order_id = 27)
  ->  Bitmap Heap Scan on orders_part_2 orders_2  (cost=4.22..14.76 rows=9 width=16)
        Recheck Cond: (order_id = 27)
        ->  Bitmap Index Scan on orders_part_2_order_id_idx  (cost=0.00..4.22 rows=9 width=0)
              Index Cond: (order_id = 27)
  ->  Bitmap Heap Scan on orders_part_3 orders_3  (cost=4.22..14.76 rows=9 width=16)
        Recheck Cond: (order_id = 27)
        ->  Bitmap Index Scan on orders_part_3_order_id_idx  (cost=0.00..4.22 rows=9 width=0)
              Index Cond: (order_id = 27)
  ->  Bitmap Heap Scan on orders_part_4 orders_4  (cost=4.22..14.76 rows=9 width=16)
        Recheck Cond: (order_id = 27)
        ->  Bitmap Index Scan on orders_part_4_order_id_idx  (cost=0.00..4.22 rows=9 width=0)
              Index Cond: (order_id = 27)
Ожидалось что просто возьмет по индексу orders_serial_index, но таблица и индекс виртуальны,
потому идет по секциям.
 */


explain select * from orders where order_date = '2026-05-21' and order_id = 27;

/*
Bitmap Heap Scan on orders_part_2 orders  (cost=1.32..8.57 rows=1 width=16)
  Recheck Cond: (order_id = 27)
  Filter: (order_date = '2026-05-21'::date)
  ->  Bitmap Index Scan on orders_part_2_order_id_idx  (cost=0.00..1.32 rows=9 width=0)
        Index Cond: (order_id = 27)
*/

CREATE INDEX  oorders_part_2_index ON orders_part_2 (order_date);

explain select * from orders where order_date = '2026-05-21' and order_id = 27;
/*
Seq Scan on orders_part_2 orders  (cost=0.00..1.23 rows=1 width=16)
  Filter: ((order_date = '2026-05-21'::date) AND (order_id = 27))
*/
-- =====================================================================================================================
-- =====================================================================================================================
-- =====================================================================================================================


CREATE TABLE orders2
(
    order_id     serial, -- de-facto is primary key
    customer_id  bigint,
    order_date   date,
    CONSTRAINT orders_parent_pk PRIMARY KEY(order_id, order_date)
) PARTITION BY RANGE(order_date);

--CREATE INDEX  orders_serial_index ON orders (order_id);

CREATE TABLE orders2_part_1 PARTITION OF orders2 FOR VALUES FROM ('2026-01-01') TO ('2026-04-01');
CREATE TABLE orders2_part_2 PARTITION OF orders2 FOR VALUES FROM ('2026-04-01') TO ('2026-07-01');
CREATE TABLE orders2_part_3 PARTITION OF orders2 FOR VALUES FROM ('2026-07-01') TO ('2026-10-01');
CREATE TABLE orders2_part_4 PARTITION OF orders2 FOR VALUES FROM ('2026-10-01') TO ('2027-01-01');

insert into orders2 (customer_id, order_date)
select cst,dt
from generate_series('2026-01-01'::timestamp, '2026-12-31'::timestamp,'20 day'::interval) as dt,
     generate_series(1,3) as cst;

explain select * from orders2 where order_date = '2026-05-21';

explain select * from orders2 where order_id = 27;

explain select * from orders2 where order_date = '2026-05-21' and order_id = 27;
/*
Seq Scan on orders_part_2 orders  (cost=0.00..1.23 rows=1 width=16)
  Filter: ((order_date = '2026-05-21'::date) AND (order_id = 27))
*/

























drop table if exists orders_parent ;

CREATE TABLE orders_parent (
                               order_date   date,
                               customer_id  bigint,
                               CONSTRAINT orders_parent_pk PRIMARY KEY(customer_id)
) PARTITION BY RANGE(order_date);


CREATE TABLE orders_parent3 (
                                order_date   date ,
                                customer_id  bigint,
                                CONSTRAINT orders_parent_pk PRIMARY KEY(customer_id, order_date)
) PARTITION BY RANGE(order_date);

CREATE TABLE orders_parent4 (
                                order_date   date ,
                                customer_id  serial --,
    --CONSTRAINT orders_parent_pk PRIMARY KEY(customer_id, order_date)
) PARTITION BY RANGE(order_date);

CREATE TABLE orders_parent4 (
                                order_date   date ,
                                customer_id  serial

    --CONSTRAINT orders_parent_pk PRIMARY KEY(customer_id, order_date)
) PARTITION BY RANGE(order_date);


create   INDEX  users_email_unique_index ON orders_parent4 (customer_id)
