
-- =====================================================================================================================
-- case by one-dimension the PARTITION BY RANGE

drop table if exists orders1 cascade;

-- Different order of columns in table/partition key for orders table and orders_3 partition.
CREATE TABLE orders1 (
                        extra        int,
                        customer_id  bigint,
                        order_date   date,
                        CONSTRAINT orders_pk PRIMARY KEY(order_date)
) PARTITION BY RANGE(order_date);
--> completed in 16 ms

CREATE TABLE part_1_orders1 PARTITION OF orders1 FOR VALUES FROM ('2026-01-01') TO ('2026-04-01');
--> completed in 14 ms

CREATE TABLE part_2_orders1 PARTITION OF orders1 FOR VALUES FROM ('2026-02-01') TO ('2026-05-01');
--> ERROR: partition "part_2_orders_1" would overlap partition "part_1_orders_1"

insert into orders1 values (1,11,'2026-01-25');
--> 1 row affected in 17 ms

insert into orders1 values (1,11,'2026-05-25');
--> ERROR: no partition of relation "orders1" found for row
--> Detail: Partition key of the failing row contains (order_date) = (2026-05-25).


-- =====================================================================================================================
-- case by two-dimension the PARTITION BY RANGE

drop table if exists orders2;

create table orders2_row_pk
(
    extra        int,
    order_date   date
);

-- Different order of columns in table/partition key for orders table and orders_3 partition.
CREATE TABLE orders2 (
                         extra        int,
                         customer_id  bigint,
                         order_date   date,
                         CONSTRAINT orders2_pk PRIMARY KEY(order_date, extra)
) PARTITION BY RANGE(order_date, extra);
--> completed in 6 ms

CREATE TABLE part_11_orders2 PARTITION OF orders2 FOR VALUES FROM ('2026-01-01', 1) TO ('2026-04-01', 100);
--> completed in 15 ms

--CREATE TABLE part_12_orders2 PARTITION OF orders2 FOR VALUES FROM ('2026-01-01', 100) TO ('2026-04-01', 200);
--> ERROR: partition "part_12_orders2" would overlap partition "part_11_orders2"

--CREATE TABLE part_21_orders2 PARTITION OF orders2 FOR VALUES FROM ('2026-04-01', 1) TO ('2026-08-01', 100);
-->  ERROR: partition "part_21_orders2" would overlap partition "part_11_orders2"

CREATE TABLE part_22_orders2 PARTITION OF orders2 FOR VALUES FROM ('2026-04-01', 100) TO ('2026-08-01', 200);
--> completed in 14 ms

--CREATE TABLE part_33_orders2 PARTITION OF orders2 FOR VALUES FROM ('2026-03-01', 100) TO ('2026-04-01', 200);

insert into orders2 values (150,11,'2026-01-25');
-- > 1 row affected in 14 ms

insert into orders2 values (25,11,'2026-04-25');
--> 1 row affected in 13 ms

select * from part_11_orders2;
--> INSERT INTO public.part_11_orders2 (extra, customer_id, order_date) VALUES (150, 11, '2026-01-25');

select * from part_22_orders2;
--> INSERT INTO public.part_22_orders2 (extra, customer_id, order_date) VALUES (25, 11, '2026-04-25');

-- it is problem? Как-будто смотрит только на первое значение ключа.
-- https://postgrespro.ru/docs/postgrespro/current/functions-comparisons#ROW-WISE-COMPARISON

select row('2026-01-01'::date, 1) < row( '2026-01-25'::date, 150),  row( '2026-01-25'::date, 150) < ('2026-04-01'::date, 100);

create or replace function row_lt(anyelement, anyelement)
    returns boolean AS $$
declare
    r1 record;
    r2 record;
    f1 text;
    f2 text;
    field_name text;
begin

    raise info 'into function row_lt ... ';
    -- Get the first row's fields
    r1 := $1;
    -- Get the second row's fields
    r2 := $2;

    -- Check if the rows have the same type
    IF pg_typeof($1) != pg_typeof($2) THEN
        raise exception 'Cannot compare rows of different types';
    END IF;

    -- Compare field by field
    FOR field_name IN
        SELECT attname
        FROM pg_attribute
        WHERE attrelid = pg_typeof($1)::text::regclass
          AND attnum > 0
          AND NOT attisdropped
        ORDER BY attnum
        LOOP
            raise notice 'comparation %field_name',field_name;

            EXECUTE format('SELECT ($1).%I::text, ($2).%I::text', field_name, field_name)
                INTO f1, f2
                USING r1, r2;

            -- If fields are different, return comparison
--             IF f1 IS DISTINCT FROM f2 THEN
--                 RETURN (f1 < f2) OR (f1 IS NULL AND f2 IS NOT NULL);
--             END IF;
        END LOOP;

    -- All fields equal
    RETURN false;
END;
$$ LANGUAGE plpgsql; -- IMMUTABLE;

drop operator <(anyelement, anyelement);


CREATE OPERATOR <@ (
    LEFTARG = anyelement,
    RIGHTARG = anyelement,
    PROCEDURE = row_lt,
    COMMUTATOR = <@
    );

CREATE TABLE myrow (
                        d date,
                        i integer
);

select row('2026-01-01'::date, 1::int) < row( '2026-01-25'::date, 150::int),  ( '2026-01-25'::date, 150::int) OPERATOR(public.<) ('2026-04-01'::date, 100::int) ;

CREATE TABLE people (
                        id integer,
                        name text,
                        age integer
);
SET search_path = public;

-- Compare rows
SELECT ((10, 'Alice', 30)::people <@ (2, 'Bob', 125)::people);

SELECT ((10, 'Alice', 30)::people < (2, 'Bob', 125)::people);

SELECT (10, 'Alice', 30)::people OPERATOR(public.<) (2, 'Bob', 125)::people;

SELECT row_lt((10, 'Alice', 30)::people, (2, 'Bob', 125)::people);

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


-- =====================================================================================================================

-- =====================================================================================================================
-- case the PARTITION BY RANGE

drop table if exists configure;

create table configure
(
  id int default 1,
  cst int default 0,
  ord int default 0,
  itm int default 0,
  constraint configure_check check ( id = 1 )
);

insert into configure(cst, ord, itm) values (200,1500000, 500);

update configure
   set cst = 200,  -- Количество пользователей сайта
       prd = 2000, -- Количество товаров на сайте
       ord = 1500, -- Количество заказов на сайте
       itm = 30,    -- Среднее количество товаров в заказе
       cnt = 20             -- Среднее количество товара в позиции товара

 where id = 1;

-- ++++++++++++++++++++++++++++++++++++++++++++++

drop table if exists customers cascade ;

create table customers
(
  customer_id serial primary key,
  email varchar(200),
  postcode decimal(6,0)
);

insert into customers
    (email, postcode)
select  md5(random()::text) || '@gmail.com', (random() * 1000000)::int from generate_series(1, (select cst from configure));

select * from customers;

-- ++++++++++++++++++++++++++++++++++++++++++++++

drop table if exists orders cascade;

create table orders
(
  order_id serial primary key,
  customer_id int,
  order_date date,
  status varchar(50),
  total_amount decimal(10, 2) default 0,
  constraint orders_customers_pk  foreign key(customer_id) references customers(customer_id)
); --partition by range (order_date);


insert into orders(customer_id, order_date, status)
select (random() * (select cst-1 from configure))::int+1,
       ('2025-01-01'::date + (random()*365)::int)::date,
       case when random() > 0.3 then 'Done' else 'Processing' end
  from generate_series(1, (select ord from configure));


select count(1) from orders;

-- ++++++++++++++++++++++++++++++++++++++++++++++

drop table if exists order_items cascade;

create table order_items
(
    order_item_id serial primary key,
    order_id int,
    count int,
    cost decimal(32,2),
    constraint order_items_orders_pk  foreign key(order_id) references orders(order_id)
); --partition by range (order_date);

create index order_items_orders_idx on order_items(order_id);
reindex index order_items_orders_idx;

insert into order_items(order_id, count, cost)
select o.order_id ,(random() * 20)::int + 1,(random()*1000)::decimal(32,2)
  from orders o,
       generate_series(1, (random()*(select itm from configure))::int );

select count(1) from order_items;


select *
  from orders o
 inner join customers c on c.customer_id = o.customer_id
where o.order_id = 5;

select *
from orders o
         inner join order_items oi on o.order_id = oi.order_id
where o.order_id = 5;

select sum(oi.cost)
from orders o
         inner join order_items oi on o.order_id = oi.order_id
where o.order_date < '2025-12-01'::date;


select o.order_date, sum(oi.cost) --over()
from orders o
         inner join order_items oi on o.order_id = oi.order_id
where o.order_date < '2025-02-01'::date
group by o.order_date;




select random(), 0.1::int, ('2025-08-05'::date + (random()*365)::int), (random()*1000);


select t from generate_series(1, (random() * 10)::int) as t;


-- ++++++++++++++++++++++++++++++++++++++++++++++

drop table if exists configure;

create table configure
(
    id int default 1,
    nms int default 0,   -- Количество имен
    tys int default 0,   -- Количество игрушек
    prn int default 0,   -- Количество родителей
    cld int default 0,   -- Среднее количество детей у одного родителя
    constraint configure_check check ( id = 1 )
);

insert into configure(nms, tys, prn, cld) values (200,2000, 15000000, 500);

update configure
set nms = 200,
    tys = 2000,
    prn = 1500,
    cld = 500
where id = 1;

-- ++++++++++++++++++++++++++++++++++++++++++++++

drop table if exists names cascade ;

create table names
(
    name serial primary key,
    label varchar(36)
);

create or replace function get_label()
    returns varchar(36) AS $$
begin
    return gen_random_uuid()::varchar(36);
end
$$ LANGUAGE plpgsql;

insert into names(label)
select get_label()
from generate_series(1, (select nms from configure));

select * from names;



drop table if exists parents2 cascade;

create table parents2
(
    parent serial primary key,
    parent_date date,
    name int,
    status varchar(10),
    amount decimal(10, 2) default 0,
    --constraint parent_parent_date_pk  primary key (parent, parent_date),
    constraint parent_name_fk  foreign key(name) references names(name)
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
    constraint parent_parent_date_pk  primary key (parent, parent_date),
    constraint parent_name_fk  foreign key(name) references names(name)
) partition by range (parent_date);
--> Ok








