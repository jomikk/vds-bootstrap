
-- =====================================================================================================================
-- Issue 14980
-- =====================================================================================================================


/*
## Секционирование по ссылке на глобальный уникальный индекс

Реализована возможность секционирования по ссылке на глобальный уникальный индекс.

Пример:
```sql
-- Родительская секционированная таблица
CREATE TABLE orders (
                        order_id bigint,
                        order_date date,
                        customer_id int,
                        order_status int,
                        order_total numeric,
                        CONSTRAINT orders_pk PRIMARY KEY (order_date)
) PARTITION BY RANGE (order_date);

CREATE TABLE q1_2026 PARTITION OF orders FOR VALUES FROM ('2026-01-01') TO ('2026-04-01');
CREATE TABLE q2_2026 PARTITION OF orders FOR VALUES FROM ('2026-04-01') TO ('2026-07-01');
CREATE TABLE q3_2026 (
                         customer_id int,
                         order_id bigint,
                         order_status int,
                         order_total numeric,
                         order_date date NOT NULL
) PARTITION BY RANGE(order_date);
CREATE TABLE q3_2026_1 PARTITION OF q3_2026 FOR VALUES FROM ('2026-07-01') TO ('2026-08-01');
CREATE TABLE q3_2026_2 PARTITION OF q3_2026 FOR VALUES FROM ('2026-08-01') TO ('2026-09-01');
CREATE TABLE q3_2026_3 PARTITION OF q3_2026 FOR VALUES FROM ('2026-09-01') TO ('2026-10-01');
ALTER TABLE orders ATTACH PARTITION q3_2026 FOR VALUES FROM ('2026-07-01') TO ('2026-10-01');
CREATE TABLE q4_2026 PARTITION OF orders FOR VALUES FROM ('2026-10-01') TO ('2027-01-01');

-- Глобальный уникальный индекс
CREATE UNIQUE INDEX orders_gidx ON orders USING gbtree (order_id);

-- "Дочерняя" таблица, секционированная по ссылке на глобальный уникальный
-- индекс "родительской" таблицы
CREATE TABLE order_items (
                             order_id bigint,
                             product_id int,
                             unit_price numeric,
                             quantity int,
                             CONSTRAINT order_items_fk FOREIGN KEY (order_id) REFERENCES orders(order_id)
) PARTITION BY REFERENCE (order_items_fk);

\d+ order_items
Partitioned table "public.order_items"
            Column   |  Type   | Collation | Nullable | Default | Storage | Compression | Stats target | Description
------------+---------+-----------+----------+---------+---------+-------------+--------------+-------------
 order_id   | bigint  |           |          |         | plain   |             |              |
 product_id | integer |           |          |         | plain   |             |              |
 unit_price | numeric |           |          |         | main    |             |              |
 quantity   | integer |           |          |         | plain   |             |              |
Partition key: REFERENCE (order_items_fk)
Foreign-key constraints:
    "order_items_fk" FOREIGN KEY (order_id) REFERENCES orders(order_id)
Partitions: order_items_q1_2026,
            order_items_q2_2026,
            order_items_q3_2026_1,
            order_items_q3_2026_2,
            order_items_q3_2026_3,
            order_items_q4_2026

INSERT INTO orders (order_id, customer_id, order_date, order_status, order_total) VALUES
                                                                                      (101, 501, '2026-01-01', 3, 110), (102, 502, '2026-02-01', 1, 75),
                                                                                      (103, 501, '2026-04-15', 2, 45), (104, 503, '2026-08-08', 1, 70),
                                                                                      (105, 502, '2026-12-01', 1, 20);

INSERT INTO order_items (order_id, product_id, unit_price, quantity) VALUES
                                                                         (101, 10001, 100, 10), (103, 10001, 110, 3), (102, 10005, 90, 20),
                                                                         (104, 10002, 140, 5), (103, 10002, 1000, 1);

-- После исключения, должна остаться одна секция "order_items_q2_2026"
EXPLAIN (COSTS OFF) SELECT * FROM order_items WHERE order_id = 103 ORDER BY order_id, product_id;
QUERY PLAN
---------------------------------------------------
 Sort
   Sort Key: order_items.product_id
   ->  Seq Scan on order_items_q2_2026 order_items
         Filter: (order_id = 103)
(4 rows)

-- Две записи
SELECT * FROM order_items WHERE order_id = 103 ORDER BY order_id, product_id;

order_id | product_id | unit_price | quantity
----------+------------+------------+----------
      103 |      10001 |        110 |        3
      103 |      10002 |       1000 |        1
(2 rows)

-- После исключения, должны остаться две секции: "order_items_q1_2026" и "order_items_q3_2026_2"
EXPLAIN (COSTS OFF) SELECT * FROM order_items WHERE order_id = 102 OR order_id = 104 ORDER BY order_id, product_id;
QUERY PLAN
---------------------------------------------------------------
 Sort
   Sort Key: order_items.order_id, order_items.product_id
   ->  Append
         ->  Seq Scan on order_items_q1_2026 order_items_1
               Filter: ((order_id = 102) OR (order_id = 104))
         ->  Seq Scan on order_items_q3_2026_2 order_items_2
               Filter: ((order_id = 102) OR (order_id = 104))
(7 rows)

-- Две записи
SELECT * FROM order_items WHERE order_id = 102 OR order_id = 104 ORDER BY order_id, product_id;

order_id | product_id | unit_price | quantity
----------+------------+------------+----------
      102 |      10005 |         90 |       20
      104 |      10002 |        140 |        5
(2 rows)
```
Секционирование по ссылке на глобальный уникальный индекс имеет некоторые ограничения:
* [x] В "родительской" таблице запрещено перемещать записи из одной секции в другую. При попытке это сделать выдаётся ошибка вида
```
ERROR: cannot route tuple because exists partition reference to global index from table "..."
                                                                                  ```
Это ограничение связано с тем, что при перемещении записи из одной секции "родительской" таблицы в другую требуется выполнить аналогичное перемещение записи во всех "дочерних" таблицах, ссылающихся на глобальные индексы "родительской" таблицы.
Но пока в postgres не существует такого ограничения целостности, с помощью которого можно было бы выполнить эту операцию. Существующий FOREIGN KEY для этого не годится, т.к. значение глобального индекса при перемещении записи не меняется.
* [x] В планировщике, в процессе планирования запроса для секционированной по ссылке на глобальный индекс таблице, при поиске секции используется текущая секция "родительской" таблицы, в котором лежит значение глобального индекса. Если впоследствии эта запись будет удалена и значение глобального индекса будет добавлено в другую секцию "родительской" таблицы, запрос необходимо будет спланировать заново.
* [x] Для секционированной по ссылке на глобальный индекс "дочерней" таблицы есть особенность при построении плана запроса, которая необходима для обработки ограничений ссылочной целостности. Принцип обработки ограничений ссылочной целостности состоит в следующем: вначале меняется/удаляется запись "родительской" таблицы, а затем (с помощью триггера) соответствующие изменения производятся в "дочерней" таблице. Запрос к "дочерней" таблице для определения нужной секции  пытается по ссылке найти запись в "родительской" таблице, но ничего не находит (т.к. там запись была изменена/удалена ранее) и не знает, где ему искать данные. Для того, чтобы запрос для "дочерней" таблицы всё же смог обработать операцию по ссылочной целостности, добавлена проверка: если в глобальном индексе "родительской" таблицы есть запись с ключевым значением внешней ссылки, а в самой "родительской" таблице её нет (т.е. мы не можем определить секцию "дочерней" таблицы), то в план запроса включаются ВСЕ секции "дочерней" таблицы.

*/

select version();

-- https://postgrespro.ru/docs/enterprise/18/pgpro-gbtree
-- контриб ентерпрайза
create extension pgpro_gbtree;


-- ---------------------------------------------------------------------------------------------------------------------
drop table if exists orders cascade;
create table orders
(
    order_id     bigint primary key ,
    order_date   date,
    order_status int,
    order_total  numeric,
    order_info   text,
    customer_id  int
);
create unique index orders_gidx on orders using gbtree (order_id);
-- [42809] ERROR: cannot create a global index on non-partitioned table "orders"
-- Расширение работает только для:
-- Глобальный индекс создаётся для одного или нескольких столбцов секционированной таблицы


-- ---------------------------------------------------------------------------------------------------------------------
drop table if exists orders cascade;
create table orders
(
  order_id     bigint,
  order_date   date,
  order_status int,
  order_total  numeric,
  order_info   text,
  customer_id  int,

-- [c.1]
--  constraint orders_pk primary key (order_date)
-- [c.2]
  constraint orders_pk primary key (order_id, order_date)
)
-- [p.1]
partition by range (order_date);
-- [p.2]
-- partition by range (order_id, order_date);

-- [i.1]
-- create unique index orders_gidx on orders using gbtree (order_id);
-- [i.2]
create unique index orders_gidx on orders using gbtree (customer_id, order_id);

-- Глобальный индекс создаётся для одного или нескольких столбцов секционированной таблицы и не включает ключ секционирования.

-- [c.2] + [p.1] + [i.1] -> [[0A000] ERROR: primary key column "order_id" cannot be part of global index]
-- Пояснение за ошибку
/*
Официальная дока по gbtree - https://postgrespro.ru/docs/enterprise/18/pgpro-gbtree
и фактически повторяшка в виде contrib/pgpro_gbtree/README.md

В документе README.md есть строка
* В глобальный индекс не могут входить столбцы первичного ключа.
Наверное, это оно. Возможно, в документации об этом забыли написать.
Это ограничение, скорее всего, надо будет снять в новой задаче, т.е. один клиент жаловался.
*/


-- ---------------------------------------------------------------------------------------------------------------------
drop table if exists orders cascade;
create table orders
(
    order_id     bigint,
    order_gid    bigint generated always as (order_id) stored,
    order_date   date,
    order_status int,
    order_total  numeric,
    order_info   text,
    customer_id  int,

-- [c.1]
-- constraint orders_pk primary key (order_date)
-- [c.2]
   constraint orders_pk primary key (order_id, order_date)
)
-- [p.1]
   partition by range (order_date);
-- [p.2]
-- partition by range (order_id, order_date);

-- [i.1]
-- create unique index orders_gidx on orders using gbtree (order_id);
-- [i.2]
create unique index orders_gidx on orders using gbtree (order_gid);

-- ---------------------------------------------------------------------------------------------------------------------
drop table if exists grid cascade;

create table grid(x bigint, y bigint)
       partition by range (x,y);

create table rectangle1 partition of grid (check (x between 1 and 5 and y between 1 and 5)) for values from (1, 1) to (6, 2);

insert into rectangle1(x, y) select 5,5;
-- ok
insert into rectangle1(x, y) select 5,6;
-- [23514] ERROR: new row for relation "rectangle1" violates check constraint "rectangle1_check"
--   Detail: Failing row contains (5, 6).

create table rectangle3 partition of grid (check (x between 1 and 5 and y between 6 and 10)) for values from (1, 6) to (6, 11);
-- [42P17] ERROR: partition "rectangle3" would overlap partition "rectangle1"


create table rectangle2 partition of grid (check (x between 5 and 10 and y between 1 and 5)) for values from (5, 8) to (11, 8);
    --for values from (MINVALUE, MINVALUE ) to (MAXVALUE, MAXVALUE);
create table rectangle3 partition of grid (check (x between 1 and 4 and y between 8 and 10)) for values from (11, 8) to (12, 11);
    -- for values from (MINVALUE, MINVALUE ) to (MAXVALUE, MAXVALUE);
create table rectangle4 partition of grid (check (x between 5 and 10 and y between 8 and 10)) for values from (13, 8) to (14, 11);
    -- for values from (MINVALUE, MINVALUE ) to (MAXVALUE, MAXVALUE);


insert into rectangle1(x, y) select 1,5;

insert into grid(x, y)
select x, y from generate_series(1,10) as x, generate_series(1,10) as y;

insert into rectangle3(x, y) select 11,8;

select x, y, tableoid::regclass as partition from grid order by x, y;


select (select count(*) from rectangle1) as r1,
       (select count(*) from rectangle2) as r2;

select * from rectangle2 where x = 10 and y < 10;


/*
Где в коде смотреть, что нельзя изменить логику сравнения для партиционирования — PostgreSQL
и всегда использует встроенное лексикографическое сравнение записей.

Основное место — src/backend/partitioning/partbounds.c

Макрос для сравнения двух диапазонов значений.
```c
#define compare_range_bounds(partnatts, partsupfunc, partcollations, \
							 bound1, bound2) \
	(partition_rbound_cmp(partnatts, partsupfunc, partcollations, \
						  (bound1)->datums, (bound1)->kind, (bound1)->lower, \
						  bound2))
```

Функция partition_rbound_cmp() — ключевая для сравнения значений границ (build/pgpro/src/backend/partitioning/partbounds.c:3548)

Где - partsupfunc — это функции сравнения типов данных (например, btint4cmp для int4), а не пользовательские операторы.

~/Documents/PostgreSQL partition comparison logic is fixed - DeepSeek.pdf

-- Посмотреть, какие функции используются для типа int4
SELECT amproc.amprocfamily, amproc.amproc, amproc.amproclefttype, amproc.amprocrighttype,
       proc.proname, typ.typname
FROM pg_amproc amproc
         JOIN pg_proc proc ON proc.oid = amproc.amproc
         JOIN pg_type typ ON typ.oid = amproc.amproclefttype
WHERE amproc.amprocfamily IN (
    SELECT opc.opcfamily
    FROM pg_opclass opc
             JOIN pg_opfamily oprf ON opc.opcfamily = oprf.oid
    WHERE opc.opcintype = 'int4'::regtype AND opc.opcmethod = (SELECT oid FROM pg_am WHERE amname = 'btree'));
);


Файл: src/backend/parser/gram.y

Добавляем в определение PartitionBoundSpec:
yacc
PartitionBoundSpec:
            /* existing syntax */
        |   /* ADD: custom operator syntax */
            FOR VALUES FROM '(' expr_list ')' TO '(' expr_list ')'
            OPERATOR '(' qual_Op ')'  /* <- new */
            {
                /* ... parse and store operator ... */
            }

*/


-- ---------------------------------------------------------------------------------------------------------------------
set search_path = public;

drop type if exists grid cascade ;

create type grid as (x int, y int);

create table grid_template of grid;

insert into grid_template select 1,1;

select * from grid_template;

create table grid_inherits () inherits (grid_template);

insert into grid_inherits select 2,1;

select * from grid_inherits;

drop function if exists grid_lt cascade;

create or replace
    function grid_lt(g1 grid, g2 grid)
    returns boolean
    language plpgsql
    immutable
as $$
begin
    return g1.x < g2.x and g1.y < g2.y;
end;
$$;

create operator public.< (
    leftarg = grid,
    rightarg = grid,
    procedure = grid_lt
    );

select row(20, 3)::grid < row(4, 5)::grid;  -- true

-- ---------------------------------------------------------------------------------------------------------------------
create or replace
    function row_lt(r1 anyelement, r2 anyelement)
    returns boolean
as $$
declare
    comp boolean;
    result boolean;
    attname text;
begin
    raise info 'Into function row_lt ... ';

    -- Check if the rows have the same type
    if pg_typeof(r1) != pg_typeof(r2) then
        raise exception 'Cannot compare rows of different types';
    end if;

    -- Compare field by field
    result := true;
    for attname in select a.attname
                   from pg_catalog.pg_attribute a
                   where a.attrelid = pg_typeof(r1)::text::regclass
                     and a.attnum > 0
                     and not a.attisdropped
                   order by a.attnum
        loop
            raise notice 'Compare %', attname;

            execute format('select ($1).%I < ($2).%I', attname, attname)
                into comp
                using r1, r2;

            raise notice 'Result compare %', comp;

            result := (result and comp);

        end loop;

    return result;
end;
$$ language plpgsql; -- IMMUTABLE;

drop operator <(anyelement, anyelement);

create operator public.<
(
  leftarg = anyelement,
  rightarg = anyelement,
  procedure = row_lt
  -- commutator = <
);

select row_lt(row(2, 3)::grid, row(4, 5)::grid);

select row(2, 3)::grid operator(public.<) row(4, 5)::grid;

-- ? select row(2, 3)::grid < row(4, 5)::grid;

-- ---------------------------------------------------------------------------------------------------------------------
create extension pgpro_gbtree;

drop table orders cascade;

-- родительская секционированная таблица
create table orders (
                        order_id bigint,
                        order_date date,
                        customer_id int,
                        order_status int,
                        order_total numeric,
                        constraint orders_pk primary key (order_date)
) partition by range (order_date);

create table q1_2026 partition of orders for values from ('2026-01-01') to ('2026-04-01');
create table q2_2026 partition of orders for values from ('2026-04-01') to ('2026-07-01');
create table q3_2026 (
                         customer_id int,
                         order_id bigint,
                         order_status int,
                         order_total numeric,
                         order_date date not null
) partition by range(order_date);

create table q3_2026_1 partition of q3_2026 for values from ('2026-07-01') to ('2026-08-01');
create table q3_2026_2 partition of q3_2026 for values from ('2026-08-01') to ('2026-09-01');
create table q3_2026_3 partition of q3_2026 for values from ('2026-09-01') to ('2026-10-01');

alter table orders attach partition q3_2026 for values from ('2026-07-01') to ('2026-10-01');

create table q4_2026 partition of orders for values from ('2026-10-01') to ('2027-01-01');

-- глобальный уникальный индекс
create unique index orders_gidx on orders using gbtree (order_id);

-- "дочерняя" таблица, секционированная по ссылке на глобальный уникальный
-- индекс "родительской" таблицы
create table order_items (
                             order_id bigint,
                             product_id int,
                             unit_price numeric,
                             quantity int,
                             constraint order_items_fk foreign key (order_id) references orders(order_id)
) partition by reference (order_items_fk);




-- ---------------------------------------------------------------------------------------------------------------------

insert into grid(x, y)
select x, y from generate_series(1,10) as x, generate_series(1,10) as y;

select x, y, tableoid::regclass as partition from grid order by x, y;


select (select count(*) from rectangle1) as r1,
       (select count(*) from rectangle2) as r2;

select * from rectangle2 where x = 10 and y < 10;



-- Тестирование
create type grid as (x int, y int);


create or replace
    function grid_lt(g1 grid, g2 grid)
    returns boolean
    language plpgsql
    immutable
as $$
begin
    return g1.x < g2.x and g1.y < g2.y;
end;
$$;

create operator public.< (
    leftarg = grid,
    rightarg = grid,
    procedure = grid_lt
    );

-- Тест
select row(20, 3)::grid < row(4, 5)::grid;  -- true


select row(2, 3)::grid < row(4, 5)::grid;
-- [42725] ERROR: operator is not unique: grid < grid
--   Hint: Could not choose a best candidate operator. You might need to add explicit type casts.
--   Position: 24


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


















create table part_orders_1 partition of orders for values from ('2026-01-01') to ('2026-04-01');

insert into orders (order_id, order_date, order_status, order_total, order_info, customer_id)
values (100001, '2026-02-01', 3, 1103,'order_info', 501);

insert into orders (order_id, order_date, order_status, order_total, order_info, customer_id)
values (100002, '2026-02-01', 3, 1103,'order_info', 501);

insert into orders (order_id, order_date, order_status, order_total, order_info, customer_id)
values (100003, '2026-02-01', 3, 1103,'order_info', 501);

insert into orders (order_id, order_date, order_status, order_total, order_info, customer_id)
values (100003, '2026-02-02', 3, 1103,'order_info', 501);


create unique index orders_gidx on orders using gbtree (customer_id);


------------------------------------------------------
-- Test for partitioning by reference to global index.
--



-- Action 1
select pg_backend_pid(), version();

-- https://postgrespro.ru/docs/enterprise/18/pgpro-gbtree
-- контриб ентерпрайза
create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders (
    order_id bigint,
    order_range int,
    customer_id int,
    order_status int,
    order_total numeric,
    constraint order_range_pk primary key(order_range)
)partition by range(order_range);

create table p1 partition of orders for values from (1) to (1000000);
create table p2 partition of orders for values from (1000000) to (10000000);
create table p3 partition of orders for values from (10000000) to (100000000);
create table p4 partition of orders for values from (100000000) to (1000000000);
create table p5 partition of orders for values from (1000000000) to (2000000000);

-- Action 2
select category, setting
  from pg_settings
 where name = 'data_directory';

select 'orders' as object, pg_relation_filepath('orders') as path
union select 'p1' as object, pg_relation_filepath('p1') as path
union select 'p2' as object, pg_relation_filepath('p2') as path
union select 'p3' as object, pg_relation_filepath('p3') as path
union select 'p4' as object, pg_relation_filepath('p4') as path
union select 'p5' as object, pg_relation_filepath('p5') as path;


-- Action 3
insert into orders(order_id, order_range)
select g.item * 2, g.item
   from  generate_series(1, 10_000_000)  g(item);
--    from  generate_series(1, 100000000)  g(item);
-- from  generate_series(1, 1000000000)  g(item);


-- Action 4
create unique index orders_gidx on orders using gbtree (order_id);

-- Action 5
-- alter table orders add constraint orders_id_pk primary key (order_id,order_range);

-- Action 5
select pg_relation_filepath('orders_gidx');


-- check 1 (Action 1+3)
drop table if exists orders cascade;

select 'orders' as object, pg_relation_filepath('orders') as path
union select 'p1' as object, pg_relation_filepath('p1') as path
union select 'p2' as object, pg_relation_filepath('p2') as path
union select 'p3' as object, pg_relation_filepath('p3') as path
union select 'p4' as object, pg_relation_filepath('p4') as path
union select 'p5' as object, pg_relation_filepath('p5') as path
union select 'orders_gidx' as object, pg_relation_filepath('orders_gidx');


-- find . -iname "31827"
vacuum;
-- find . -iname "31827"


-- check 2 (init db, Action 1+3)
drop table if exists order_items;
create table order_items (
    items_id bigint,
    order_id bigint,
    product_id int,
    price numeric,
    quantity int,
    constraint order_items_fk foreign key(order_id) references orders(order_id)
) partition by reference(order_items_fk);


insert into order_items(items_id, order_id)
select g.item * 3, g.item * 2
from  generate_series(1, 10_000_000)  g(item);
-- from  generate_series(1, 100000000)  g(item);
-- from  generate_series(1, 1000000000)  g(item);
/*
2026-04-07 14:55:30.550 MSK [113608] LOG:  checkpoint starting: wal
2026-04-07 14:55:34.344 MSK [122327] LOG:  automatic vacuum of table "postgres.public.p4": index scans: 0
	pages: 0 removed, 4864865 remain, 3581832 scanned (73.63% of total), 0 eagerly scanned
	tuples: 0 removed, 899999991 remain, 0 are dead but not yet removable, oldest xmin: 1340
	removable cutoff: 1340, which was 0 XIDs old when operation ended
	new relfrozenxid: 1334, which is 3 XIDs ahead of previous value
	frozen: 0 pages from table (0.00% of total) had 0 tuples frozen
	visibility map: 3581832 pages set all-visible, 0 pages set all-frozen (0 were all-visible)
	index scan not needed: 0 pages from table (0.00% of total) had 0 dead item identifiers removed
	avg read rate: 27.154 MB/s, avg write rate: 27.257 MB/s
	buffer usage: 3596698 hits, 3568500 reads, 3581946 dirtied
	WAL usage: 3581836 records, 3582000 full page images, 29572979626 bytes, 9673 buffers full
	system usage: CPU: user: 82.07 s, system: 35.42 s, elapsed: 1026.68 s
2026-04-07 14:55:47.559 MSK [113608] LOG:  checkpoint complete: wrote 3 buffers (0.0%), wrote 0 SLRU buffers; 0 WAL file(s) added, 0 removed, 33 recycled; write=16.930 s, sync=0.028 s, total=17.009 s; sync files=3, longest=0.024 s, average=0.010 s; distance=540699 kB, estimate=541320 kB; lsn=69/815C65A0, redo lsn=69/7A05E0E8
2026-04-07 15:05:30.759 MSK [113608] LOG:  checkpoint starting: time
2026-04-07 15:09:08.889 MSK [113608] LOG:  checkpoint complete: wrote 2558 buffers (15.6%), wrote 1 SLRU buffers; 0 WAL file(s) added, 0 removed, 7 recycled; write=218.102 s, sync=0.009 s, total=218.131 s; sync files=63, longest=0.006 s, average=0.001 s; distance=120547 kB, estimate=499243 kB; lsn=69/9F1C9B50, redo lsn=69/81616DF8
2026-04-07 15:09:17.226 MSK [113608] LOG:  checkpoint starting: wal
2026-04-07 15:11:55.822 MSK [113607] LOG:  client backend (PID 113985) was terminated by signal 9: Killed
2026-04-07 15:11:55.822 MSK [113607] DETAIL:  Failed process was running: insert into order_items(items_id, order_id)
	select g.item * 3, g.item * 2
	from  generate_series(1, 1000000000)  g(item)
2026-04-07 15:11:55.823 MSK [113607] LOG:  terminating any other active server processes
2026-04-07 15:11:55.830 MSK [113607] LOG:  all server processes terminated; reinitializing
2026-04-07 15:11:56.865 MSK [113607] LOG:  Start CFS version 0.55 supported compression algorithms pglz,zlib GC enabled
2026-04-07 15:11:56.868 MSK [124525] LOG:  database system was interrupted; last known up at 2026-04-07 15:09:08 MSK
2026-04-07 15:11:56.889 MSK [124525] LOG:  database system was not properly shut down; automatic recovery in progress
2026-04-07 15:11:56.892 MSK [124525] LOG:  redo starts at 69/81616DF8
2026-04-07 15:12:01.748 MSK [124525] LOG:  unexpected pageaddr 69/7CE14000 in WAL segment 0000000100000069000000BC, LSN 69/BCE14000, offset 14761984
2026-04-07 15:12:01.748 MSK [124525] LOG:  redo done at 69/BCE13F90 system usage: CPU: user: 3.96 s, system: 0.75 s, elapsed: 4.85 s
2026-04-07 15:12:01.755 MSK [124529] LOG:  checkpoint starting: end-of-recovery immediate wait
2026-04-07 15:12:02.331 MSK [124529] LOG:  checkpoint complete: wrote 16278 buffers (99.4%), wrote 3 SLRU buffers; 0 WAL file(s) added, 0 removed, 59 recycled; write=0.392 s, sync=0.055 s, total=0.578 s; sync files=14, longest=0.017 s, average=0.004 s; distance=974836 kB, estimate=974836 kB; lsn=69/BCE14048, redo lsn=69/BCE14048
2026-04-07 15:12:02.337 MSK [113607] LOG:  database system is ready to accept connections
2026-04-07 15:12:02.338 MSK [124539] LOG:  starting background freezer (disabled)

$ sudo dmesg
[23806.207648] oom-kill:constraint=CONSTRAINT_NONE,nodemask=(null),cpuset=/,mems_allowed=0,global_oom,
   task_memcg=/user.slice/user-1000.slice/user@1000.service/app.slice/app-org.kde.konsole-3633.scope/tab(3658).scope,
   task=postgres,pid=113985,uid=1000
[23806.207668] Out of memory: Killed process 113985 (postgres) total-vm:24382324kB,
   anon-rss:20615220kB, file-rss:232kB, shmem-rss:124860kB, UID:1000 pgtables:47252kB oom_score_adj:200

*/


-- =====================================================================================================================
-- Playback 1
-- =====================================================================================================================
select pg_backend_pid() as pid, version();

-- посмотрим потребление памяти по значениям:
-- 500_000, 1_000_000, 1_500_000, 2_000_000, 2_500_000, 3_000_000, 3_500_000,
-- 4_000_000, 4_500_000, 5_000_000, 5_500_000, 6_000_000, 6_500_000, 7_000_000

set test.rows = 7_000_000;

create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders (
                        order_id int,
                        order_range int,
                        constraint order_range_pk primary key(order_range)
) partition by range(order_range);

create table p1 partition of orders for values from (1) to (1_000_000);
create table p2 partition of orders for values from (1_000_000) to (10_000_000);
create table p3 partition of orders for values from (10_000_000) to (100_000_000);
create table p4 partition of orders for values from (100_000_000) to (1_000_000_000);

insert into orders(order_id, order_range)
select g.item, g.item
from  generate_series(1, current_setting('test.rows', true)::int) g(item);

create unique index orders_gidx on orders using gbtree (order_id);

create table order_items (
                             items_id int,
                             order_id int,
                             constraint order_items_fk foreign key(order_id) references orders(order_id)
) partition by reference(order_items_fk);

insert into order_items(items_id, order_id)
select g.item, g.item
from  generate_series(1, current_setting('test.rows', true)::int) g(item);


-- Для просмотра контекста потребления памяти используем в другой сессии с указанием pid скрипт
create or replace function check_memory_growth(pid int)
    returns void
as $$
declare
    r record;
begin
    while true
        loop
            raise notice 'pg_log_backend_memory_contexts : ';
            perform pg_log_backend_memory_contexts(pid);
            perform pg_sleep(10);
        end loop;
end;
$$ language plpgsql;

select check_memory_growth(113985);

/*
2026-04-07 14:55:30.550 MSK [113608] LOG:  checkpoint starting: wal
2026-04-07 14:55:34.344 MSK [122327] LOG:  automatic vacuum of table "postgres.public.p4": index scans: 0
	pages: 0 removed, 4864865 remain, 3581832 scanned (73.63% of total), 0 eagerly scanned
	tuples: 0 removed, 899999991 remain, 0 are dead but not yet removable, oldest xmin: 1340
	removable cutoff: 1340, which was 0 XIDs old when operation ended
	new relfrozenxid: 1334, which is 3 XIDs ahead of previous value
	frozen: 0 pages from table (0.00% of total) had 0 tuples frozen
	visibility map: 3581832 pages set all-visible, 0 pages set all-frozen (0 were all-visible)
	index scan not needed: 0 pages from table (0.00% of total) had 0 dead item identifiers removed
	avg read rate: 27.154 MB/s, avg write rate: 27.257 MB/s
	buffer usage: 3596698 hits, 3568500 reads, 3581946 dirtied
	WAL usage: 3581836 records, 3582000 full page images, 29572979626 bytes, 9673 buffers full
	system usage: CPU: user: 82.07 s, system: 35.42 s, elapsed: 1026.68 s
2026-04-07 14:55:47.559 MSK [113608] LOG:  checkpoint complete: wrote 3 buffers (0.0%), wrote 0 SLRU buffers; 0 WAL file(s) added, 0 removed, 33 recycled; write=16.930 s, sync=0.028 s, total=17.009 s; sync files=3, longest=0.024 s, average=0.010 s; distance=540699 kB, estimate=541320 kB; lsn=69/815C65A0, redo lsn=69/7A05E0E8
2026-04-07 15:05:30.759 MSK [113608] LOG:  checkpoint starting: time
2026-04-07 15:09:08.889 MSK [113608] LOG:  checkpoint complete: wrote 2558 buffers (15.6%), wrote 1 SLRU buffers; 0 WAL file(s) added, 0 removed, 7 recycled; write=218.102 s, sync=0.009 s, total=218.131 s; sync files=63, longest=0.006 s, average=0.001 s; distance=120547 kB, estimate=499243 kB; lsn=69/9F1C9B50, redo lsn=69/81616DF8
2026-04-07 15:09:17.226 MSK [113608] LOG:  checkpoint starting: wal
2026-04-07 15:11:55.822 MSK [113607] LOG:  client backend (PID 113985) was terminated by signal 9: Killed
2026-04-07 15:11:55.822 MSK [113607] DETAIL:  Failed process was running: insert into order_items(items_id, order_id)
	select g.item * 3, g.item * 2
	from  generate_series(1, 1000000000)  g(item)
2026-04-07 15:11:55.823 MSK [113607] LOG:  terminating any other active server processes
2026-04-07 15:11:55.830 MSK [113607] LOG:  all server processes terminated; reinitializing
2026-04-07 15:11:56.865 MSK [113607] LOG:  Start CFS version 0.55 supported compression algorithms pglz,zlib GC enabled
2026-04-07 15:11:56.868 MSK [124525] LOG:  database system was interrupted; last known up at 2026-04-07 15:09:08 MSK
2026-04-07 15:11:56.889 MSK [124525] LOG:  database system was not properly shut down; automatic recovery in progress
2026-04-07 15:11:56.892 MSK [124525] LOG:  redo starts at 69/81616DF8
2026-04-07 15:12:01.748 MSK [124525] LOG:  unexpected pageaddr 69/7CE14000 in WAL segment 0000000100000069000000BC, LSN 69/BCE14000, offset 14761984
2026-04-07 15:12:01.748 MSK [124525] LOG:  redo done at 69/BCE13F90 system usage: CPU: user: 3.96 s, system: 0.75 s, elapsed: 4.85 s
2026-04-07 15:12:01.755 MSK [124529] LOG:  checkpoint starting: end-of-recovery immediate wait
2026-04-07 15:12:02.331 MSK [124529] LOG:  checkpoint complete: wrote 16278 buffers (99.4%), wrote 3 SLRU buffers; 0 WAL file(s) added, 0 removed, 59 recycled; write=0.392 s, sync=0.055 s, total=0.578 s; sync files=14, longest=0.017 s, average=0.004 s; distance=974836 kB, estimate=974836 kB; lsn=69/BCE14048, redo lsn=69/BCE14048
2026-04-07 15:12:02.337 MSK [113607] LOG:  database system is ready to accept connections
2026-04-07 15:12:02.338 MSK [124539] LOG:  starting background freezer (disabled)

$ sudo dmesg
[23806.207648] oom-kill:constraint=CONSTRAINT_NONE,nodemask=(null),cpuset=/,mems_allowed=0,global_oom,
   task_memcg=/user.slice/user-1000.slice/user@1000.service/app.slice/app-org.kde.konsole-3633.scope/tab(3658).scope,
   task=postgres,pid=113985,uid=1000
[23806.207668] Out of memory: Killed process 113985 (postgres) total-vm:24382324kB,
   anon-rss:20615220kB, file-rss:232kB, shmem-rss:124860kB, UID:1000 pgtables:47252kB oom_score_adj:200

*/


-- =====================================================================================================================
-- Playback 2
-- =====================================================================================================================
select pg_backend_pid() as pid, version();

-- Так утечки нет и на ent-master

-- 500_000, 1_000_000, 1_500_000, 2_000_000, 2_500_000, 3_000_000, 3_500_000,
-- 4_000_000, 4_500_000, 5_000_000, 5_500_000, 6_000_000, 6_500_000,

set test.rows = 7_000_000;

create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders (
                        order_id int,
                        order_range int,
                        constraint order_range_pk primary key(order_range)
) partition by range(order_range);

create table p1 partition of orders for values from (1) to (1_000_000);
create table p2 partition of orders for values from (1_000_000) to (10_000_000);
create table p3 partition of orders for values from (10_000_000) to (100_000_000);
create table p4 partition of orders for values from (100_000_000) to (1_000_000_000);

insert into orders(order_id, order_range)
select g.item, g.item
    from generate_series(1, current_setting('test.rows', true)::int) g(item);

create unique index orders_gidx on orders using gbtree (order_id);

create table order_items (
                             items_id int,
                             order_id int,
                             constraint order_items_fk foreign key(order_id) references orders(order_range)
) partition by reference(order_items_fk);

insert into order_items(items_id, order_id)
select g.item, g.item
    from generate_series(1, current_setting('test.rows', true)::int) g(item);


-- =====================================================================================================================
-- Playback 3
-- =====================================================================================================================
select pg_backend_pid() as pid, version();


set test.rows = 6_000_000;

create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create temp table orders (
  order_id int,
  order_range int,
  constraint order_range_pk primary key(order_range)
)partition by range(order_range);

create temp table p1 partition of orders for values from (1) to (1_000_000);
create temp table p2 partition of orders for values from (1_000_000) to (10_000_000);
create temp table p3 partition of orders for values from (10_000_000) to (100_000_000);
create temp table p4 partition of orders for values from (100_000_000) to (1_000_000_000);

insert into orders(order_id, order_range)
select g.item, g.item
from  generate_series(1, current_setting('test.rows', true)::int) g(item);

create unique index orders_gidx on orders using gbtree (order_id);

select schemaname, tablename, tableowner, tablespace from pg_tables where tablename like 'order%';

create temp table order_items (
  items_id int,
  order_id int,
  constraint order_items_fk foreign key(order_id) references orders(order_id)
) partition by reference(order_items_fk);
-- [0A000] ERROR: cannot specify default tablespace for partitioned relations

create UNLOGGED table order_items (
                                  items_id int,
                                  order_id int,
                                  constraint order_items_fk foreign key(order_id) references orders(order_id)
) partition by reference(order_items_fk);
-- [0A000] ERROR: cannot specify default tablespace for partitioned relations


insert into order_items(items_id, order_id)
select g.item, g.item
from  generate_series(1, current_setting('test.rows', true)::int) g(item);

-- ----------------------------------------------------------------------------

select * from pg_config where name in ('PGPRO_EDITION', 'PGPRO_VERSION');


select pg_backend_pid() as pid, version();

-- посмотрим потребление памяти по значениям:
-- 500_000, 1_000_000, 1_500_000, 2_000_000, 2_500_000, 3_000_000, 3_500_000,
-- 4_000_000, 4_500_000, 5_000_000, 5_500_000, 6_000_000, 6_500_000, 7_000_000

set test.rows = 7_000_000;

create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders (
                        order_id int,
                        order_range int,
                        constraint order_range_pk primary key(order_range)
) partition by range(order_range);

create table p1 partition of orders for values from (1) to (1_000_000);
create table p2 partition of orders for values from (1_000_000) to (10_000_000);
create table p3 partition of orders for values from (10_000_000) to (100_000_000);
create table p4 partition of orders for values from (100_000_000) to (1_000_000_000);

insert into orders(order_id, order_range)
select g.item, g.item
from  generate_series(1, current_setting('test.rows', true)::int) g(item);

create unique index orders_gidx on orders using gbtree (order_id);

create table order_items (
                             items_id int,
                             order_id int,
                             constraint order_items_fk foreign key(order_id) references orders(order_id)
) partition by reference(order_items_fk);

insert into order_items(items_id, order_id)
select g.item, g.item
from  generate_series(1, current_setting('test.rows', true)::int) g(item);

select * from order_items;

select 'orders' as object, pg_relation_filepath('orders') as path
union select 'p1' as object, pg_relation_filepath('p1') as path
union select 'p2' as object, pg_relation_filepath('p2') as path
union select 'p3' as object, pg_relation_filepath('p3') as path
union select 'p4' as object, pg_relation_filepath('p4') as path
-- union select 'p5' as object, pg_relation_filepath('p5') as path
union select 'orders_gidx' as object, pg_relation_filepath('orders_gidx');



set test.rows = 7_000_000;

create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders ( order_id int, order_range int primary key) partition by range(order_range);


create table p1 partition of orders for values from (1) to (1_000_000);
create table p2 partition of orders for values from (1_000_000) to (10_000_000);
create table p3 partition of orders for values from (10_000_000) to (100_000_000);
create table p4 partition of orders for values from (100_000_000) to (1_000_000_000);

insert into orders(order_id, order_range)
select g.item, g.item
from  generate_series(1, current_setting('test.rows', true)::int) g(item);


create unique index orders_gidx on p1 using gbtree (order_range);
create unique index orders_gidx on p1 using gbtree (order_id);

create unique index orders_gidx on orders using gbtree (order_id,order_id);
--  column "order_id" of global index cannot be duplicated

create unique index orders_gidx1 on orders using gbtree (order_id);

-- Проверили, что нет утечки памяти от того что в случае когда поле индекса не найдено нет pfree(attname),
-- которое есть только когда нашли
do $$
declare
    item int = 0;
begin
    while true
        loop
            raise notice 'item : %', item;
            item := item + 1;
            begin
               create unique index orders_gidx on orders using gbtree (order_id);
            exception
               when others then
                  raise notice 'exception by create unique index orders_gidx';
            end;
            perform pg_sleep(1);
        end loop;
end;
$$;


-- =====================================================================================================================
-- Playback 4
-- =====================================================================================================================
create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders ( order_id int, order_range int primary key) partition by range(order_range);

create table p1 partition of orders for values from (minvalue ) to (0);

create table ext_p2 (order_id int, order_range int primary key) partition by range(order_range);
alter table orders attach partition ext_p2 for values from (0) to (maxvalue);

drop table if exists t1;
create table t1 (order_range int primary key);

-- Executable action 1 or 2


-- Action 1, build on the task branch (17912-ent-master)
create unique index p1_gidx on p1 using gbtree (order_range);
-- [42809] ERROR: cannot create a global index on non-partitioned table "p1"
-- But, this is 'partition of'
create unique index t1_gidx on t1 using gbtree (order_range);
-- [42809] ERROR: cannot create a global index on non-partitioned table "t1"
create unique index ext_p2_gidx on ext_p2 using gbtree (order_range);
-- [42809] ERROR: cannot create a global index on partition


-- Action 2, apply the patch and build on the task branch (17912-ent-master)
/*
diff --git a/src/backend/commands/indexcmds.c b/src/backend/commands/indexcmds.c
index 21733d4a58d..48fb059b33c 100644
--- a/src/backend/commands/indexcmds.c
+++ b/src/backend/commands/indexcmds.c
@@ -615,11 +615,11 @@ DefineIndex(Oid tableId,
 	{
 		global_index = true;

-		if (get_rel_relkind(tableId) != RELKIND_PARTITIONED_TABLE)
+		/*if (get_rel_relkind(tableId) != RELKIND_PARTITIONED_TABLE)
 			ereport(ERROR,
 					(errcode(ERRCODE_WRONG_OBJECT_TYPE),
 					 errmsg("cannot create a global index on non-partitioned table \"%s\"",
-							get_rel_name(tableId))));
+							get_rel_name(tableId))));*/

 		if (stmt->indexIncludingParams)
 		{
*/
create unique index p1_gidx on p1 using gbtree (order_range);
-- [42809] ERROR: cannot create a global index on partition


-- Note: Compare the error message of actions 1 and 2

-- =====================================================================================================================
-- =====================================================================================================================

-- Action 1
create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders ( order_id int, order_range int primary key);

create unique index orders_gidx on orders using gbtree (order_id);
-- build/pgpro/src/backend/commands/indexcmds.c:618
-- [42809] ERROR: cannot create a global index on non-partitioned table "orders"


-- Action 2
create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders ( order_id int, order_range int primary key) partition by range(order_range);

create unique index orders_gidx on orders using gbtree (order_id) INCLUDE (order_id);
-- build/pgpro/src/backend/commands/indexcmds.c:629
-- (into logfile) WARNING:  included columns are not supported for a global index


-- Action 3
create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders ( order_id int, order_range int primary key) partition by range(order_range);

create unique index CONCURRENTLY orders_gidx on orders using gbtree (order_id);
-- build/pgpro/src/backend/commands/indexcmds.c:636
-- [0A000] ERROR: cannot create a global index on partitioned table "orders" concurrently

-- =====================================================================================================================
-- Playback 5
-- =====================================================================================================================
create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders (
    order_id int,
    order_range int,
    order_text text,
    constraint orders_pk primary key(order_range)
) partition by range(order_range);

-- Action 1, build on the task branch (17912-ent-master) by commit '7006ad32639ef1b4fcd3b51d2deb8be01cc6f472'
create unique index orders_gidx on orders using gbtree (order_id);
-- Ok

-- Action 2, build on the task branch (17912-ent-master)
create unique index orders_gidx on orders using gbtree (order_id);
-- Ok

-- =====================================================================================================================
-- Playback 6
-- =====================================================================================================================
-- В текущей реализации расширения `pgpro_gbtree` нельзя создать глобальный индекс по колонке входящей в состав первичного ключа таблицы:
create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders (
    order_id int,
    order_range int,
    order_text text,
    constraint orders_pk primary key(order_id, order_range)
) partition by range(order_range);


-- Action 1, build on the task branch (17912-ent-master) by commit '7006ad32639ef1b4fcd3b51d2deb8be01cc6f472'
create unique index orders_gidx on orders using gbtree (order_id);
--[0A000] ERROR: primary key column "order_id" cannot be part of global index


-- Action 2, build on the task branch (17912-ent-master)
create unique index orders_gidx on orders using gbtree (order_id);
-- Ok

-- =====================================================================================================================
-- Playback 7
-- =====================================================================================================================
select * from pg_config where name in ('PGPRO_EDITION', 'PGPRO_VERSION','CONFIGURE');

SELECT pg_rotate_logfile();

select pg_backend_pid() as pid, version();


-- set test.rows = 7_000_000;
set test.rows = 14_000_000;
-- set test.rows = 14_000;

create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders (
    order_id int,
    order_range int,
    constraint orders_pk primary key(order_range)
) partition by range(order_range);

create table p1 partition of orders for values from (1) to (1_000_000);
create table p2 partition of orders for values from (1_000_000) to (10_000_000);
create table p3 partition of orders for values from (10_000_000) to (100_000_000);
create table p4 partition of orders for values from (100_000_000) to (1_000_000_000);

insert into orders(order_id, order_range)
select g.item, g.item
from  generate_series(1, current_setting('test.rows', true)::int) g(item);

-- Action 1
create unique index orders_gidx on orders using gbtree (order_id);

update orders
set order_id = order_range
where order_id > 10000;
--  4,000 rows affected in 86 ms

update orders
set order_id = order_range
where order_id > 10000;
-- [23505] ERROR: duplicate key value violates unique constraint "orders_gidx"
-- [2026-04-22 09:09:04] Detail: Key (order_id)=(10001) already exists (in partition "p1").

update p1
set order_id = order_range
where order_id > 10000;
-- 4,000 rows affected in 53 ms

select count(*) from orders where order_id = 10001;
-- 1 row retrieved starting from 1 in 373 ms (execution: 1 ms, fetching: 372 ms)


update orders set order_id = order_range where order_id > 10000;

select * from orders
where order_id = 10001;

-- Action 1, oom-kill ... Killed process 23188 (postgres) total-vm:26011676kB...
-- build on:
-- branch (ent-master) by current commit '5612d3cbef597f1f56a28b92daf418f0b42875cc'
-- and on the task branch - 17912-ent-master
create unique index orders_gidx on orders using gbtree (order_id);

-- Action 2, ok
create index orders_idx on orders using btree (order_id);

--Out of memory: Killed process

-- =====================================================================================================================
-- =====================================================================================================================

CREATE TABLE employees (
                           id SERIAL PRIMARY KEY,
                           name VARCHAR(100),
                           manager_id INT REFERENCES employees(id),
                           salary DECIMAL(10,2),
                           level INT DEFAULT 0
);

-- Вставляем тестовые данные
INSERT INTO employees (id, name, manager_id, salary) VALUES
                                                         (1, 'CEO', NULL, 200000),
                                                         (2, 'VP Sales', 1, 150000),
                                                         (3, 'VP Engineering', 1, 160000),
                                                         (4, 'Sales Manager', 2, 100000),
                                                         (5, 'Senior Dev', 3, 120000),
                                                         (6, 'Sales Rep', 4, 60000),
                                                         (7, 'Junior Dev', 5, 70000),
                                                         (8, 'Intern', 7, 40000);

-- Рекурсивный UPDATE: повышаем зарплату на 10% всем подчиненным VP Engineering (id=3)
-- и всем их подчиненным рекурсивно
WITH RECURSIVE subordinates AS (
    -- Базовый случай: сам VP Engineering
    SELECT id, manager_id, salary, 1 as depth
    FROM employees
    WHERE id = 3

    UNION ALL

    -- Рекурсивная часть: все подчиненные
    SELECT e.id, e.manager_id, e.salary, s.depth + 1
    FROM employees e
             INNER JOIN subordinates s ON e.manager_id = s.id
    WHERE s.depth < 10  -- ограничение глубины для безопасности
)
UPDATE employees e
SET
    salary = e.salary * 1.10,
    level = s.depth
FROM subordinates s
WHERE e.id = s.id
RETURNING e.id, e.name, e.salary AS new_salary, s.depth AS level;

-- =====================================================================================================================
-- =====================================================================================================================



-- Action 2, build on the task branch (17912-ent-master)
create unique index orders_idx1 on p1 using btree (order_id);
create unique index orders_idx2 on p2 using btree (order_id);


-- Action 2, build on the task branch (17912-ent-master)
create unique index orders_idx1 on p1 using btree (order_id);
create unique index orders_idx2 on p2 using btree (order_id);

-- Action 3, build on the task branch (17912-ent-master) and by commit '7006ad32639ef1b4fcd3b51d2deb8be01cc6f472'
create unique index orders_gidx on orders using gbtree (order_range);





-- триггера

create or replace function trg_orders_update_prefix()
    returns trigger as $$
begin
    new.order_text := 'TRG-' || new.order_text;
    return new;
end;
$$ language plpgsql;

create trigger orders_update_prefix
    before update of order_text on orders
    for each row
execute function trg_orders_update_prefix();

-- =====================================================================================================================
-- =====================================================================================================================

create materialized view mate_orders
as
select
    order_id,
    order_range,
    order_text
from orders;

select sum(order_id) as sum, 'by orders' as info from orders
union all
select sum(order_id) as sum, 'by mate_orders' as info from mate_orders;

-- GROUP BY 1, 2
-- WITH NO DATA;   -- <-- только структура, данные пустые

create unique index on mate_orders (order_id);









create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders (
    order_id int,
    order_range int,
    order_text text,
    constraint orders_pk primary key(order_id, order_range)
) partition by range(order_range);

create unique index orders_gidx on orders using gbtree (order_id);
--[0A000] ERROR: primary key column "order_id" cannot be part of global index

-- =====================================================================================================================
-- =====================================================================================================================

create extension if not exists pgpro_gbtree;

drop
    type if exists partkey cascade;
create
    type partkey as (x bigint, y bigint);


drop table if exists orders cascade;
create table orders (
                        order_id partkey,
                        order_range int,
                        order_text text,
                        constraint orders_pk primary key(order_range)
) partition by range(order_range);


-- Action 1, build on the task branch (17912-ent-master) by commit '7006ad32639ef1b4fcd3b51d2deb8be01cc6f472'
create unique index orders_gidx on orders using gbtree (order_id);
--[0A000] ERROR: primary key column "order_id" cannot be part of global index


-- Action 2, build on the task branch (17912-ent-master)
create unique index orders_gidx on orders using gbtree (order_id);
-- Ok

-- =====================================================================================================================
-- =====================================================================================================================

create extension if not exists pgpro_gbtree;

drop type if exists grid cascade ;
create type grid as (x int, y int);

-- create table grid_template of grid;

drop table if exists orders cascade;
create table orders ( order_id int, order_type grid , order_range int , constraint orders_pk primary key(order_range, order_type))
    partition by range(order_range, order_type);

create unique index orders_gidx on orders using gbtree (order_range);
create unique index orders_gidx2 on orders using gbtree (order_id);
create unique index orders_gidx3 on orders using gbtree (order_type);



create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders ( order_id int, order_range int primary key) partition by range(order_range);

create table p1 partition of orders for values from (minvalue ) to (0);

drop table if exists ext_p2;
create table ext_p2 (order_id int, order_range int primary key) partition by range(order_range);

-- Action 1
create unique index ext_p2_gidx on ext_p2 using gbtree (order_range);

-- Action 2
create unique index ext_p2_gidx on ext_p2 using gbtree (order_id);

-- One resault
alter table orders attach partition ext_p2 for values from (0) to (maxvalue);
-- [42809] ERROR: cannot attach table "ext_p2" because it contains global index
--   Detail: Table "ext_p2" contains global index "ext_p2_gidx".

drop table if exists t1;
create table t1 (order_range int primary key);

-- Executable action 1 or 2



-- Action 1, build on the task branch (17912-ent-master)
create unique index p1_gidx on p1 using gbtree (order_range);
-- [42809] ERROR: cannot create a global index on non-partitioned table "p1"
create unique index t1_gidx on t1 using gbtree (order_range);
-- [42809] ERROR: cannot create a global index on non-partitioned table "t1"






drop table test_part cascade ;
CREATE TABLE test_part (
                           id INT,
                           created_at DATE,
                           data TEXT
) PARTITION BY RANGE (created_at);

-- Создаем секцию
CREATE TABLE test_part_2024 PARTITION OF test_part
    FOR VALUES FROM ('2024-01-01') TO ('2025-01-01');

-- Пытаемся создать индекс напрямую на секции с указанием GLOBAL
-- Это вызовет ошибку в некоторых СУБД (Oracle) или при эмуляции
CREATE INDEX idx_global ON test_part_2024 using gbtree(id);


-- =====================================================================================================================
-- 16206
-- =====================================================================================================================

create extension if not exists pgpro_gbtree;

select * from pg_available_extension_versions where name like 'pgpro_gbtree';


CREATE TABLE t_range (i int PRIMARY KEY, t text, v int) PARTITION BY RANGE (i);

CREATE TABLE t_range_1 PARTITION OF t_range FOR VALUES FROM (1) TO (5);
CREATE TABLE t_range_2 PARTITION OF t_range FOR VALUES FROM (5) TO (10);

CREATE UNIQUE INDEX t_range_v_gidx ON t_range USING gbtree (v);

INSERT INTO t_range VALUES (1, 'one', 10);
INSERT INTO t_range VALUES (2, 'two', 20);
-- Conflict: updating a tuple in another partition
INSERT INTO t_range VALUES (8, 'three', 10) ON CONFLICT (v) DO UPDATE SET t = 'one-upsert-update';


select * from t_range;


-- =====================================================================================================================
-- Issue 18174
-- =====================================================================================================================

select version();


select name, context, usesuper, rolsuper
 from pg_settings, pg_user, pg_roles
where name = 'enable_part_by_ref'
  and usename = current_user
  and rolname = current_user;


select *
from pg_settings t
where t.name in ('enable_part_by_ref');

select context, category, count(*) as count_settings,
       (select string_agg(t.name,',') as included_here
        from pg_settings t
        where (t.context, t.category) = (tt.context, tt.category)
          and t.name in ('huge_page_size', 'autovacuum_vacuum_threshold', 'work_mem', 'enable_part_by_ref'))
from pg_settings tt
group by context, category
-- order by category, context ;
-- order by context, category;
order by included_here, context, category;


-- Что есть в файле конфигурации ПГ.
select * from pg_file_settings;



select pg_backend_pid();


set test.rows = 7_000;

drop table if exists orders cascade;
create table orders (oid int, range int, constraint pk primary key(range)) partition by range(range);

create table p1 partition of orders for values from (1) to (1_000_000);
create table p2 partition of orders for values from (1_000_000) to (10_000_000);
create table p3 partition of orders for values from (10_000_000) to (100_000_000);
create table p4 partition of orders for values from (100_000_000) to (1_000_000_000);

insert into orders(oid, range) select g.item, g.item
from generate_series(1, current_setting('test.rows', true)::int) g(item);

create index orders_gidx on orders using btree (oid);


create table items (iid int, oid int, constraint fk foreign key(oid) references orders(range)) partition by reference(fk);

insert into items(iid, oid) select g.item, g.item
from generate_series(1, current_setting('test.rows', true)::int) g(item);

select count(*) from items;




-- var 1

alter system set enable_part_by_ref = off;

select pg_reload_conf();

-- var 2 -- скриптов в postgresql.conf

set test.rows = 7_000;

create table items2 (iid int, oid int, constraint fk foreign key(oid) references orders(range)) partition by reference(fk);

insert into items(iid, oid) select g.item, g.item
from generate_series(1, current_setting('test.rows', true)::int) g(item);

select count(*) from items;

alter table items add info text;

update items
set info = 'info';


select * from items;


alter system set enable_part_by_ref = on;
select pg_reload_conf();
-- var 2 -- скриптов в postgresql.conf


create table items2 (iid int, oid int, constraint fk foreign key(oid) references orders(range)) partition by reference(fk);


insert into items(iid, oid) select g.item, g.item
from generate_series(1, current_setting('test.rows', true)::int) g(item);

select count(*) from items;



select * from pg_relation_filepath('p1');

select * from pg_class where relname in ( 'items', 'orders', 'p1' );


create table items7 (iid int, oid int, constraint fk foreign key(oid) references orders(range)) partition by reference(fk);
-- [XX000] ERROR: partitioning by reference is not switched on or not available in your license

delete from order_items;
alter system set enable_part_by_ref = on;
select pg_reload_conf();


do $$
    begin
        execute format('create table order_items (
                             items_id int,
                             order_id int,
                             constraint order_items_fk foreign key(order_id) references orders(order_range)
) partition by reference(order_items_fk);');
    end;
$$;


-- =====================================================================================================================
-- Issue 18154
-- =====================================================================================================================

select version();


select name, context, usesuper, rolsuper
from pg_settings, pg_user, pg_roles
where name = 'enable_btree_bulk_extension'
  and usename = current_user
  and rolname = current_user;



select *
from pg_settings t
where t.name in ('enable_btree_bulk_extension');

set enable_btree_bulk_extension = off;

select context, category, count(*) as count_settings,
       (select string_agg(t.name,',') as included_here
        from pg_settings t
        where (t.context, t.category) = (tt.context, tt.category)
          and t.name in ('huge_page_size', 'autovacuum_vacuum_threshold', 'work_mem', 'enable_btree_bulk_extension'))
from pg_settings tt
group by context, category
-- order by category, context ;
-- order by context, category;
order by included_here, context, category;


-- Что есть в файле конфигурации ПГ.
select * from pg_file_settings;



select pg_backend_pid();


drop table if exists test cascade;

create table if not exists test(t timestamp without time zone, id int, r int );


create index idx_test on test using btree (r);


insert into test select clock_timestamp(), g.id, (100000 * random())::int from generate_series(1,100000) as g(id);

insert into test select clock_timestamp(), g.id, (10000000 * random())::int from generate_series(1,1000000000) as g(id);



set enable_seqscan = off;
select * from test order by t;




SELECT (1000 * random())::int;




select * from pg_available_extensions

select * from pg_extension;

-- Что есть в файле конфигурации ПГ.
select * from pg_file_settings;

select name, context, usesuper, rolsuper
from pg_settings, pg_user, pg_roles
where name = 'enable_append_optimized'
  and usename = current_user
  and rolname = current_user;

set enable_append_optimized to on;

CREATE TABLE optimized_tbl (
    int_data INT
    ) WITH (append_optimized = true);
CREATE TABLE rows_source (int_data INT);
INSERT INTO rows_source SELECT generate_series(1, 1000);
ANALYZE rows_source;
EXPLAIN (COSTS OFF, TIMING OFF, SUMMARY OFF)
    INSERT INTO optimized_tbl
             SELECT int_data FROM rows_source;



select pg_current_atx_has_ancestor();


select name, context, usesuper, rolsuper
from pg_settings, pg_user, pg_roles
where name in ('bgfreezer_max_msg_size', 'bgfreezer_log', 'bgfreezer_pages_per_rel_to_clean')
  and usename = current_user
  and rolname = current_user;




select *
from pg_settings t
where t.name in ('bgfreezer_log');

-- PGPRO-18976
select pg_backend_pid(), version();


CREATE TABLE test (a int, b int, CONSTRAINT test_pk PRIMARY KEY (a, b))
    PARTITION BY RANGE (a, b);

CREATE TABLE test_ref (a int, b int,
                       CONSTRAINT test_ref_fk FOREIGN KEY (enable_bitmapscan, b) REFERENCES test(a, b)
) PARTITION BY REFERENCE(test_ref_fk);


CREATE EXTENSION IF NOT EXISTS pgpro_gbtree;

CREATE TABLE orders (
                        order_id int,
                        order_date date,
                        CONSTRAINT orders_pk PRIMARY KEY (order_date)
) PARTITION BY RANGE (order_date);

CREATE TABLE q1 PARTITION OF orders FOR VALUES FROM ('2026-01-01') TO ('2026-07-01');

CREATE UNIQUE INDEX orders_gidx ON orders USING gbtree (order_id);

CREATE TABLE order_items (
                             order_id bigint,
                             product_id int,
                             CONSTRAINT order_items_fk FOREIGN KEY (order_id) REFERENCES orders (order_id)
) PARTITION BY REFERENCE (order_items_fk);

SELECT * FROM order_items WHERE order_id = 103;

-- =====================================================================================================================
-- Issue 18976
-- =====================================================================================================================
-- Запросить дамп памяти для этого процесса


select pg_log_backend_memory_contexts(229200);

create or replace function check_memory_growth(pid int)
    returns void
as $$
declare
    r record;
begin
    while true
        loop
            raise notice 'pg_log_backend_memory_contexts : ';
            perform pg_log_backend_memory_contexts(pid);
            perform pg_sleep(5);
        end loop;
end;
$$ language plpgsql;




select check_memory_growth(22170);


SELECT pg_sleep(5);
select pg_backend_pid(), version();

-- TopTransactionContext

do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    null;
                    RAISE EXCEPTION 'create an exception';
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;


do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000
            loop
                begin
                    null;
                    -- create temp table t%d (id int);  -- ← остается в памяти
                    -- execute format('create temp table t%d (id int)', i);
                    -- execute format('insert into t%d select generate_series(1,1000000)', i);
                    raise exception 'Create an exception';
                exception when others then
                    execute format('drop table if exists  t%s;',i);
                --execute format('insert into t%d select generate_series(1,1000000)', i);
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'TopTransactionContext: %', pg_size_pretty(p_total_bytes);
    end $$;

do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 20000
            loop
              begin
                begin
                    null;
                    -- create temp table t%d (id int);  -- ← остается в памяти
                    -- execute format('create temp table t%d (id int)', i);
                    -- execute format('insert into t%d select generate_series(1,1000000)', i);
                    raise exception 'Create an exception';
                exception when others then
                    execute format('create temp table t%s (id int)',i);
                    --execute format('insert into t%d select generate_series(1,1000000)', i);
                end;
              exception when others then null;
              end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'TopTransactionContext: %', pg_size_pretty(p_total_bytes);
    end $$;
-- TopTransactionContext: 104 MB


do $$
    declare
        p_total_bytes_top bigint;
    begin
        for i in 1 .. 400000
            loop
                begin
                    -- Начинаем новую транзакцию
                    execute format('create temp table t%s (id int)', i);
                    -- execute format('insert into t%d select generate_series(1,100_000_000)', i);
                    commit; -- Очищает CurTransactionContext
                exception when others then
                    rollback;
                end;
            end loop;

        select sum(total_bytes) into p_total_bytes_top
        from pg_backend_memory_contexts;
        raise notice 'TopTransactionContext: %', pg_size_pretty(p_total_bytes_top);
    end $$;
-- for i in 1 .. 400000 : TopTransactionContext: 103 MB
-- completed in 19 m 23 s 199 ms

-- for i in 1 .. 1000000 : TopTransactionContext: 169 MB
-- completed in 1 h 22 m 28 s 125 ms

do $$
    declare
        p_total_bytes_top bigint;
    begin
        for i in 1 .. 400000
            loop
                begin
                    -- Начинаем новую транзакцию
                    execute format('create temp table t%s (id int)', i);
                    execute format('insert into t%d select generate_series(1,100_000_000)', i);
                    commit; -- Очищает CurTransactionContext
                exception when others then
                    rollback;
                end;
            end loop;

        select sum(total_bytes) into p_total_bytes_top
        from pg_backend_memory_contexts;
        raise notice 'CurTransactionContext: %', pg_size_pretty(p_total_bytes_top);
    end $$;
-- for i in 1 .. 400000 : CurTransactionContext: 103 MB
-- completed in 13 m 20 s 969 ms

-- for i in 1 .. 1000000 : CurTransactionContext: 169 MB
-- completed in 39 m 0 s 155 ms




do $$
    declare
        p_total_bytes bigint;
    begin
                begin
                    null;
                    RAISE EXCEPTION 'Искусственная ошибка';
                    raise notice 'Message 1: %', pg_size_pretty(p_total_bytes);
                exception when others then
                    raise notice 'Message 2: %', pg_size_pretty(p_total_bytes);
                end;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'TopTransactionContext: %', pg_size_pretty(p_total_bytes);
    end $$;




do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
--                 if true then
--                     begin  -- ← создает подтранзакцию (даже без exception?)
--                         -- код
--                     end;
--                 end if;
                begin
                    null;
                exception
                  when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;





select pg_size_pretty(sum(total_bytes)) from pg_backend_memory_contexts;

SELECT count(*) FROM pg_backend_memory_contexts
WHERE name LIKE '%SubTransaction%';
/*
2026-06-03 10:06:34.094 MSK [37741] LOG:  client backend (PID 37809) was terminated by signal 9: Killed
2026-06-03 10:06:34.094 MSK [37741] DETAIL:  Failed process was running: do $$
	    declare
	        p_total_bytes bigint;
	    begin
	        for i in 1 .. 20000000
	            loop
	                begin
	                    null;
	                exception
	                    when others then null;
	                end;
	            end loop;
	        select sum(total_bytes) into p_total_bytes
	        from pg_backend_memory_contexts;
	        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
	    end $$
2026-06-03 10:06:34.094 MSK [37741] LOG:  terminating any other active server processes
2026-06-03 10:06:34.095 MSK [37741] DEBUG:  updating PMState from PM_RUN to PM_WAIT_BACKENDS
2026-06-03 10:06:34.097 MSK [37741] DEBUG:  updating PMState from PM_WAIT_BACKENDS to PM_WAIT_DEAD_END
2026-06-03 10:06:34.097 MSK [37741] DEBUG:  updating PMState from PM_WAIT_DEAD_END to PM_NO_CHILDREN
2026-06-03 10:06:34.097 MSK [37741] LOG:  all server processes terminated; reinitializing
2026-06-03 10:06:34.099 MSK [37741] DEBUG:  mmap(180355072) with MAP_HUGETLB failed, huge pages disabled: Cannot allocate memory

*/

-- b pg_get_backend_memory_contexts


set bgfreezer_min_send_size=3453454;

do
$$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    -- разные подтранзакции с разными parentSubid
                    perform 1;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes)
        into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end
$$;

do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    begin
                        null;
                    exception
                        when others then null;
                    end;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;


do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    -- Каждая итерация создает разные данные
                    perform set_config('my.var', i::text, false);
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;

do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    begin
                        null;
                    exception
                        when others then null;
                    end;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;


do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    -- Каждый раз новая подтранзакция с новым ID
                    savepoint sp;
                    release savepoint sp;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;

do $$
    declare
        p_total_bytes bigint;
        arr int[];
    begin
        for i in 1 .. 2000000
            loop
                arr := array_append(arr, i);  -- растет массив
                begin
                    perform array_length(arr, 1);
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;


do $$
    declare
        p_total_bytes bigint;
        dummy text;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    -- Каждый раз новый "уникальный" контекст
                    perform pg_backend_pid();  -- просто запрос
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;


do $$
    declare
        p_total_bytes bigint;
    begin
        create temp table test_undo (id int primary key);
        for i in 1 .. 20000
            loop
                begin
                    insert into test_undo values (i);
                    update test_undo set id = id + 100000;
                    delete from test_undo;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;

drop  table test_undo;

-- Должен показать утечку (TopTransactionContext накапливает)
do $$
    declare
        p_total_bytes bigint;
        temp_tables text[];
    begin
        for i in 1 .. 2000000
            loop
                begin
                    temp_tables := array_append(temp_tables, 't_' || i);
                    perform 1;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;
-- TopTransactionContext: массив temp_tables живет весь цикл
-- CurTransactionContext: массив очищается после каждой итерации


do $$
    declare
        p_total_bytes bigint;
        arr bigint[];
    begin
        for i in 1 .. 20000000
            loop
                begin
                    arr := array_append(arr, i);
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;


do $$
    declare
        p_total_bytes bigint;
        arr bigint[];
    begin
        for i in 1 .. 2000000
            loop
                begin
                    -- Создаем массив внутри EXCEPTION

                exception

                    when others then arr := array_append(arr, i); null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;

/*
до лечения
[2026-06-04 17:04:37] postgres.public> do $$
                                           declare
                                               p_total_bytes bigint;
                                           begin
                                               for i in 1 .. 2000000
                                                   loop
                                       --                 if true then
                                       --                     begin  -- ← создает подтранзакцию (даже без exception?)
                                       --                         -- код
                                       --                     end;
                                       --                 end if;
                                                       begin
                                                           null;
                                                       exception
                                                         when others then null;
                                                       end;
                                                   end loop;
                                               select sum(total_bytes) into p_total_bytes
                                               from pg_backend_memory_contexts;
                                               raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
                                           end $$
total_bytes = 16 GB
[2026-06-04 17:04:43] completed in 6 s 217 ms
[2026-06-04 17:04:53] postgres.public> do $$
                                           declare
                                               p_total_bytes bigint;
                                           begin
                                               for i in 1 .. 2000000
                                                   loop
                                                       begin
                                                           -- разные подтранзакции с разными parentSubid
                                                           perform 1;
                                                       exception
                                                           when others then null;
                                                       end;
                                                   end loop;
                                               select sum(total_bytes) into p_total_bytes
                                               from pg_backend_memory_contexts;
                                               raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
                                           end $$
total_bytes = 16 GB

после лечения

[2026-06-04 17:06:26] postgres.public> do $$
                                           declare
                                               p_total_bytes bigint;
                                           begin
                                               for i in 1 .. 2000000
                                                   loop
                                       --                 if true then
                                       --                     begin  -- ← создает подтранзакцию (даже без exception?)
                                       --                         -- код
                                       --                     end;
                                       --                 end if;
                                                       begin
                                                           null;
                                                       exception
                                                         when others then null;
                                                       end;
                                                   end loop;
                                               select sum(total_bytes) into p_total_bytes
                                               from pg_backend_memory_contexts;
                                               raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
                                           end $$
total_bytes = 2280 kB
[2026-06-04 17:06:27] completed in 895 ms
[2026-06-04 17:06:40] postgres.public> do $$
                                           declare
                                               p_total_bytes bigint;
                                           begin
                                               for i in 1 .. 2000000
                                                   loop
                                                       begin
                                                           -- разные подтранзакции с разными parentSubid
                                                           perform 1;
                                                       exception
                                                           when others then null;
                                                       end;
                                                   end loop;
                                               select sum(total_bytes) into p_total_bytes
                                               from pg_backend_memory_contexts;
                                               raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
                                           end $$
total_bytes = 2284 kB


*/



do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 20000
            loop
                begin
                    -- Операции, создающие UNDO записи
                    create temp table if not exists test_undo (id int);
                    insert into test_undo values (i);
                    delete from test_undo;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;




/*
Пример, где CurTransactionContext чистит память, а TopTransactionContext нет:
Тест с накоплением UNDO:
sql
do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 200000
            loop
                begin
                    -- Операции, создающие UNDO записи
                    create temp table if not exists test_undo (id int);
                    insert into test_undo values (i);
                    delete from test_undo;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;
Ожидаемый результат:

CurTransactionContext: Память ~2-5 MB (очищается после каждой итерации)

TopTransactionContext: Память ~50-100 MB (накапливается)

Более чистый пример (без таблиц):
sql
do $$
    declare
        p_total_bytes bigint;
        arr int[];
    begin
        for i in 1 .. 200000
            loop
                begin
                    -- Создаем большой массив
                    arr := array_append(arr, i);
                    -- Используем, потом "забываем"
                    perform array_length(arr, 1);
                exception
                    when others then null;
                end;
                arr := NULL;  -- Попытка очистить
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;
Ключевое различие:
Аспект	CurTransactionContext	TopTransactionContext
Очистка	После каждой подтранзакции	Только в конце сессии
Накопление	Минимальное	Максимальное
UNDO данные	Удаляются	Накапливаются
Temp таблицы	Очищаются	Остаются
*/



помоему скрипты одинаковые и что то напутанно
-- Тест 1: TopTransactionContext (накопление)
do $$
    declare
        p_total_bytes bigint;
        arr bigint[];
    begin
        for i in 1 .. 2000000
            loop
                begin
                    arr := array_append(arr, i);
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'TopTransactionContext: %', pg_size_pretty(p_total_bytes);
    end $$;
-- Ожидаем: 160 MB

-- Тест 2: CurTransactionContext (очистка)
-- (нужно переключить контекст в коде C)
do $$
    declare
        p_total_bytes bigint;
        arr bigint[];
    begin
        for i in 1 .. 200000
            loop
                begin
                    arr := array_append(arr, i);
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'CurTransactionContext: %', pg_size_pretty(p_total_bytes);
    end $$;
-- Ожидаем: 2 MB


do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    -- create temp table t%d (id int);  -- ← остается в памяти
                    execute format('create temp table t%d (id int)', i);
                    execute format('insert into t%d select generate_series(1,10000)', i);
                exception when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'TopTransactionContext: %', pg_size_pretty(p_total_bytes);
    end $$;



do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    -- create temp table t%d (id int);  -- ← остается в памяти
                    execute format('create temp table t%d (id int)', i);
                    execute format('insert into t%d select generate_series(1,10000)', i);
                exception when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'CurTransactionContext: %', pg_size_pretty(p_total_bytes);
    end $$;



-- =====================================================================================================================
-- 19063
-- ---------------------------------------------------------------------------------------------------------------------

create extension if not exists postgres_fdw;

-- create server testserver1 foreign data wrapper postgres_fdw;

do $d$
    begin
        execute $$create server loopback foreign data wrapper postgres_fdw
                        options (dbname '$$||current_database()||$$', port '$$||current_setting('port')||$$'
            )$$;
    end;
$d$;

-- CREATE USER MAPPING FOR public SERVER testserver1
--     OPTIONS (user 'value', password 'value');
create user mapping for current_user server loopback;
-- create user mapping for current_user server loopback2;
-- create user mapping for public server loopback3;
drop table if exists acc_entry cascade ;

CREATE TABLE acc_entry
(
    id bigint,
    doc_date date,
    impact int,
    amount numeric
) PARTITION BY RANGE (doc_date);

CREATE TABLE acc_entry_p1
    PARTITION OF acc_entry
        FOR VALUES FROM ('2025-01-01') TO ('2025-07-01');

CREATE TABLE acc_entry_p2
    PARTITION OF acc_entry
        FOR VALUES FROM ('2025-07-01') TO ('2026-01-01');
drop FOREIGN TABLE if exists measurement_fdw;
CREATE FOREIGN TABLE measurement_fdw
    (
        id bigint,
        doc_date date,
        impact int,
        amount numeric
        )
    SERVER loopback
    OPTIONS (table_name 'acc_entry');

TRUNCATE acc_entry;

INSERT INTO acc_entry
SELECT
    CASE
        WHEN g IN (4,15,26,35,46,55,66,75,86,95)
            THEN 2501020100000124
        ELSE g
        END AS id,
    CASE WHEN g % 2 = 0 THEN timestamp '2025-02-02' ELSE timestamp '2025-08-08' END,
    1,
    g
FROM generate_series(1,100) g;

SELECT tableoid::regclass, count(*)
FROM acc_entry
WHERE id = 2501020100000124
GROUP BY 1;

DELETE FROM measurement_fdw
    USING (
        SELECT id
        FROM measurement_fdw
        WHERE id = 2501020100000124
        LIMIT 1
    ) s
WHERE measurement_fdw.id = s.id
RETURNING
    measurement_fdw.id,
    measurement_fdw.doc_date,
    measurement_fdw.impact,
    measurement_fdw.amount;

-- строка  16 | 2025-02-02 |      1 |     16 лишняя.

-- =====================================================================================================================

DROP TABLESPACE IF EXISTS regress_tblspace;
DROP TABLESPACE IF EXISTS regress_temp_tblspace;
SET allow_in_place_tablespaces = true;
CREATE TABLESPACE regress_tblspace LOCATION '';
CREATE TEMP TABLESPACE regress_temp_tblspace LOCATION '';



create unlogged table public.test_gist (p point, t text, i integer);
insert into test_gist select point(i,i), i::text, i from generate_series(1, 1000) as i;
create index test_gist_btree on public.test_gist using btree (t);




create unlogged table test_gist as select point(i,i) p, i::text t, i from generate_series(1,1000) i;
create index test_gist_btree on test_gist using gist (p);


-- Установите расширение если не установлено
CREATE EXTENSION IF NOT EXISTS pageinspect;

-- Посмотреть XID на уровне страницы
select
    lp as tuple_number,
    t_xmin as creating_xid,
    t_xmax as deleting_xid,
    t_ctid as current_ctid,
    -- Флаги
    t_infomask,
    (t_infomask & 256) != 0 as xmin_frozen,    -- HEAP_XMIN_FROZEN
    (t_infomask & 512) != 0 as xmin_committed, -- HEAP_XMIN_COMMITTED
    (t_infomask & 1024) != 0 as xmax_committed -- HEAP_XMAX_COMMITTED
from heap_page_items(get_raw_page('test', 0))  -- страница 0
;



SELECT
    'Таблицы' as object_type,
    COUNT(*) as count
FROM pg_tables
WHERE schemaname NOT IN ('pg_catalog', 'information_schema')

UNION ALL

SELECT
    'Представления',
    COUNT(*)
FROM pg_views
WHERE schemaname NOT IN ('pg_catalog', 'information_schema')

UNION ALL

SELECT
    'Материализованные представления',
    COUNT(*)
FROM pg_matviews
WHERE schemaname NOT IN ('pg_catalog', 'information_schema')

UNION ALL

SELECT
    'Индексы',
    COUNT(*)
FROM pg_indexes
WHERE schemaname NOT IN ('pg_catalog', 'information_schema')

UNION ALL

SELECT
    'Функции',
    COUNT(*)
FROM pg_proc p
         JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname NOT IN ('pg_catalog', 'information_schema', 'pg_toast')

UNION ALL

SELECT
    'Триггеры',
    COUNT(*)
FROM pg_trigger t
         JOIN pg_class c ON c.oid = t.tgrelid
         JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname NOT IN ('pg_catalog', 'information_schema')

UNION ALL

SELECT
    'Последовательности',
    COUNT(*)
FROM pg_sequences
WHERE schemaname NOT IN ('pg_catalog', 'information_schema')

UNION ALL

SELECT
    'Схемы',
    COUNT(*)
FROM pg_namespace
WHERE nspname NOT IN ('pg_catalog', 'information_schema', 'pg_toast')

UNION ALL

SELECT
    'Типы данных (пользовательские)',
    COUNT(*)
FROM pg_type t
         JOIN pg_namespace n ON n.oid = t.typnamespace
WHERE n.nspname NOT IN ('pg_catalog', 'information_schema')
  AND t.typtype IN ('c', 'd', 'e')  -- composite, domain, enum

UNION ALL

SELECT
    'Операторы',
    COUNT(*)
FROM pg_operator o
         JOIN pg_namespace n ON n.oid = o.oprnamespace
WHERE n.nspname NOT IN ('pg_catalog', 'information_schema')

UNION ALL

SELECT
    'Правила (rules)',
    COUNT(*)
FROM pg_rewrite r
         JOIN pg_class c ON c.oid = r.ev_class
         JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname NOT IN ('pg_catalog', 'information_schema')
  AND r.rulename != '_RETURN'

UNION ALL

SELECT
    'Ограничения (constraints)',
    COUNT(*)
FROM pg_constraint c
         JOIN pg_namespace n ON n.oid = c.connamespace
WHERE n.nspname NOT IN ('pg_catalog', 'information_schema')

UNION ALL

SELECT
    'Политики RLS',
    COUNT(*)
FROM pg_policy p
         JOIN pg_class c ON c.oid = p.polrelid
         JOIN pg_namespace n ON n.oid = c.relnamespace
WHERE n.nspname NOT IN ('pg_catalog', 'information_schema')

ORDER BY object_type;


-- PGPRO-19190
create table report (stmt text, is_valid bool);

create or replace function is_valid(create_sql text, insert_sql test)
    returns boolean as $$
begin
    -- пытаемся выполнить explain
    execute 'explain ' || create_sql;
    execute 'insert into report select ''' || create_sql || ' '', true';
    execute create_sql;
    execute insert_sql;
    return true;
exception
    when others then
        execute 'insert into report select ''' || create_sql || ' '', false';
        return false;
end;
$$ language plpgsql;

CREATE TEMP TABLE p_AA18 (     a float  CHECK (a > 0) ) ON COMMIT DROP ;

INSERT INTO p_18 (a) VALUES (999);



select is_valid('SELECT * FROM p_aa1;','');


select * from report where is_valid = false;


select is_valid, count(*) as n from report group by is_valid;



-- Если запрос валиден, можно выполнить
EXECUTE test_stmt(1);

-- Очистка
DEALLOCATE test_stmt;



SELECT
    proname,
    pg_get_functiondef(oid) AS definition
FROM pg_proc
WHERE proname = 'is_valid';  -- ваше имя функции



select 'current_setting' as method, '${guc}' as name, current_setting('${guc}') as value ;
select 'pg_file_settings' as method, name, setting as value, applied, error
from pg_file_settings where name = '${guc}';

select 'current_setting' as method,
       q as name,
      current_setting(q) as value
  from (values('enable_atx'), ('enable_append_optimized'), ('enable_part_by_ref')) q;

select 'pg_file_settings' as method, name, setting as value, applied, error
from pg_file_settings where name in (
    'enable_atx', 'enable_append_optimized', 'enable_part_by_ref');

select current_setting('enable_append_optimized');


select context, category, count(*) as count,
       (select string_agg(t.name,',')
          from pg_settings t
         where (t.context, t.category) = (tt.context, tt.category)
           and t.name in (
                          'bgfreezer_log',
                          'enable_atx',
                          'enable_fk_scalability',
                          'enable_append_optimized',
                          'enable_part_by_ref',
                          'enable_parallel_temptables'
                         )
       ) as settings
from pg_settings tt
where (select string_agg(t.name,',')
       from pg_settings t
       where (t.context, t.category) = (tt.context, tt.category)
         and t.name in (
                        'bgfreezer_log',
                        'enable_atx',
                        'enable_fk_scalability',
                        'enable_append_optimized',
                        'enable_part_by_ref',
                        'enable_parallel_temptables'
           )
      ) is not null
group by context, category
order by context, category;



select context, name, category, boot_val
  from pg_settings
 where context = 'superuser'
   and boot_val in ('on', 'off')
 order by boot_val, name;

select name, short_desc from pg_settings where name in ('bgfreezer_log','num_xloginsert_locks');


SELECT sf_initialize();

create extension pgpro_sfile;
drop extension pgpro_sfile;

SELECT
    proname AS function_name,
    pg_get_function_arguments(oid) AS arguments,
    pg_get_function_result(oid) AS return_type
FROM pg_proc
WHERE proname LIKE 'sf_%'
ORDER BY proname;

select proname, oid, pronargs from pg_catalog.pg_proc
where ((proname = 'sf_write' and pronargs = 2)
or (proname = 'sf_read' and pronargs = 3)
or proname = 'sf_delete'
or proname = 'sf_create')
and pronamespace = (select extnamespace from pg_catalog.pg_extension
where extname = 'pgpro_sfile');

SELECT sf_md5(23424);

SELECT extname, extversion FROM pg_extension WHERE extname = 'pgpro_sfile';


select sf_read('sdfsf');
SELECT sf_write(12345, 'содержимое');

SELECT bt_index_check('atx_reindex_probe_pkey'::regclass, true);


BEGIN;
SELECT public.atx_probe_insert();
SELECT pg_sleep(5/1000.0);
ROLLBACK;


create extension if not exists amcheck;

do $$
    begin
        begin autonomous
        perform 1;
        end;
    end;
$$ language plpgsql;

drop table if exists public.atx_reindex_probe cascade;

create table public.atx_reindex_probe (
                                          i serial primary key,
                                          k integer not null default 0
) with (fillfactor = 70);

insert into public.atx_reindex_probe(k)
select (gs % 1000)::int
from generate_series(1, 200000) as gs;

create index atx_reindex_probe_k_idx on public.atx_reindex_probe(k);

vacuum analyze public.atx_reindex_probe;

create or replace function public.atx_probe_insert()
    returns void
    language plpgsql
as $$
begin
    begin autonomous
      insert into public.atx_reindex_probe(k)
      values ((random() * 1000)::int);
    end;
end;
$$;


begin; select atx_probe_insert(); select pg_sleep(5/1000.0); rollback;

reindex index concurrently;


select count(*) from commits;

select * from commits;


select hash, count(*) from commits group by hash having count(*) > 1;


create index idx_commits_hash on commits (commit_hash);


select v.commit_branch, m.* from commits m left join commits v on m.patch = v.patch
where m.commit_branch = 'origin/ent-master'
and v.commit_branch = 'origin/master'
--and m.commit_date < v.commit_date
order by v.commit_date desc;


select * from commits m left join commits v on m.patch = v.patch
where m.commit_branch = 'origin/ent-master'
  and v.commit_branch = 'origin/master'
  and m.commit_author != v.commit_author
order by v.commit_date desc;


select * from commits v
 where v.commit_date > '2026-07-03 07:49:57.000000 +00:00'::timestamp
   and v.commit_branch = 'origin/master'


select m.commit_date, v.commit_branch, m.commit_branch, m.commit_hash, m.commit_author, m.commit_info
 from commits m left outer join  commits v on m.commit_hash = v.commit_hash
where m.commit_branch = 'origin/ent-master'
  and v.commit_branch = 'origin/master'
order by v.commit_date desc;



select count(*) from commits m left join commits v on m.commit_hash = v.commit_hash
where m.commit_branch = 'origin/ent-master'
  and v.commit_branch = 'origin/master';


SELECT
    m.commit_date,
    v.commit_branch,
    m.commit_branch,
    m.commit_hash,
    m.commit_author,
    m.commit_info
FROM
    commits m
        LEFT OUTER JOIN commits v
                        ON m.commit_hash = v.commit_hash
                            AND v.commit_branch = 'origin/master'
WHERE
    m.commit_branch = 'origin/ent-master'
order by m.commit_date desc;



select * from pg_config;


insert into atx_reindex_probe(k) OVERRIDING USER VALUE SELECT k from atx_reindex_probe;

INSERT INTO tbl2 OVERRIDING USER VALUE SELECT * FROM tbl1;



-- =====================================================================================================================
-- 20015
-- ---------------------------------------------------------------------------------------------------------------------

-- Var 1
drop table if exists output;
create temp table output(line text);
truncate output;
copy output from program 'pwd; ls -l';
select * from output;

-- Var 2
drop function if exists ls;
create or replace function ls(rel text) returns table(line text) as
$$
begin
    create temp table if not exists ls_output (line text);
    --truncate ls_output;

    execute format(
            'copy ls_output from program ''pwd; ls -l ''%L''* '' with (format text, delimiter E''\b'', encoding ''utf-8'')',
            (select current_setting('data_directory') || '/' || pg_relation_filepath(rel))
            );

    return query select ls_output.line from ls_output;
    drop table ls_output;
end
$$
language plpgsql;


-- Var 2
drop function if exists ls2;
create or replace function ls2(path text) returns table(line text) as
$$
begin
    create temp table if not exists ls_output (line text);
    --truncate ls_output;

    execute format(
            'copy ls_output from program ''pwd; ls -l ''%L''* '' with (format text, delimiter E''\b'', encoding ''utf-8'')',
            (select current_setting('data_directory') || '/' || path)
            );

    return query select ls_output.line from ls_output;
    drop table ls_output;
end
$$
language plpgsql;

-- Exampl 1
select * from ls('pg_class');
select ls('ls_output');
select ls('output');



-- Настройки для детерминированного выполнения
SET max_parallel_workers_per_gather = 0;  -- Полностью отключаем параллелизм
SET enable_seqscan = off;

drop table if exists test;

-- Временная таблица с отключенным autovacuum
create temp table test
    with (autovacuum_enabled = off, parallel_workers = 1)
as select generate_series(0, 440000000)::int as x;

-- Посмотрим на файлы всех сегментов таблицы.
select f.line from ls('test') as f;
create role replicator with login replication;
select pg_backend_pid(), version();

-- Посмотрим, какие дескрипторы открыты (можно и в процессе создания).
-- $ ls -l /proc/46828/fd | grep [b]ase_temp

vacuum;
select f.line from ls('test') as f;

-- $ ls -l /proc/22352/fd | grep [b]ase_temp
-- lr-x------ 1 jomikk jomikk 64 Aug 12 15:51 26 -> /home/jomikk/issue/20015/ent-master/build/install/data/base_temp/5
-- [17:15:53.321] jomikk@fedora:postgrespro.ru$

-- Находим pg_temp_N, где N - номер бэкенда
select schemaname, tablename, tableowner, tablespace from pg_tables where tablename = 'test';
select schemaname, tablename, tableowner, tablespace from pg_tables where tablespace = 'pg_temp_default';

truncate table test;
select f.line from ls2('base_temp/5/t1_16388') as f;


-- T 1
select pg_backend_pid(), version();
-- strace -f -e trace=write,open,openat,unlink,unlinkat,ftruncate,close -p 177551 2>&1 | tee ~/truncate.log


-- -----------------------------------------
-- contrib/fasttrun/README.fasttrun
-- Warning: function isn't transaction safe!
drop table if exists test;
create temp table if not exists test as select generate_series(1, 1000000) as id;
select pg_relation_filepath(t.tb), pg_relation_size(t.tb) from (values('test'::regclass)) as t(tb);

insert into test select generate_series(1, 5000000);
select pg_relation_filepath(t.tb), pg_relation_size(t.tb) from (values('test'::regclass)) as t(tb);

commit;

create extension if not exists fasttrun;
select fasttruncate('test');

rollback;
select pg_relation_filepath(t.tb), pg_relation_size(t.tb) from (values('test'::regclass)) as t(tb);

-- pg_relation_size is zero because `fasttruncate` function isn't transaction safe!

-- -----------------------------------------
drop table if exists test2;
create table if not exists test2 as select generate_series(1, 1000000) as id;
select pg_relation_filepath(t.tb), pg_relation_size(t.tb) from (values('test2'::regclass)) as t(tb);

insert into test2 select generate_series(1, 5000000);
select pg_relation_filepath(t.tb), pg_relation_size(t.tb) from (values('test2'::regclass)) as t(tb);

commit;

truncate test2;

rollback;

select pg_relation_filepath(t.tb), pg_relation_size(t.tb) from (values('test2'::regclass)) as t(tb);
-- -----------------------------------------



select f.line, pg_relation_size('test') as size from ls('test') as f;


select f.line from ls('test') as f;

insert into test select generate_series(1, 50000000);
select f.line from ls('test') as f;


insert into test select generate_series(1, 50000000);
select f.line from ls('test') as f;

truncate table test;

select f.line from ls('test') as f;
-- --------------------------------------------------------

select fasttruncate('test');
select f.line from ls('test') as f;

select f.line from ls2('base_temp/5/t1_16426') as f;



select pg_relation_filepath('test');

truncate table test;


create extension if not exists pageinspect;


select * from page_header(get_raw_page('test', 0));

-- Посмотреть XID на уровне страницы
select
    lp as tuple_number,
    t_xmin as creating_xid,
    t_xmax as deleting_xid,
    t_ctid as current_ctid,
    -- Флаги
    t_infomask, --t_infomask::bit(16), 256::bit(9),
    (t_infomask & 256) != 0 as xmin_frozen,    -- HEAP_XMIN_FROZEN
    (t_infomask & 512) != 0 as xmin_committed, -- HEAP_XMIN_COMMITTED
    (t_infomask & 1024) != 0 as xmax_committed, -- HEAP_XMAX_COMMITTED
    tuple_data_split('test'::regclass, t_data, t_infomask, t_infomask2, t_bits, true)
from heap_page_items(get_raw_page('test', 1));




-- =====================================================================================================================
-- Playback 3
-- =====================================================================================================================
select pg_backend_pid() as pid, version();


select p.pid || ' phase=' || p.phase
from pg_stat_progress_vacuum as p
         join pg_stat_activity as a using (pid)
where p.relid = 'test'::regclass
  and a.backend_type = 'autovacuum worker'
limit 1;

truncate
set test.rows = 6_000_000;

create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create temp table orders (
                             order_id int,
                             order_range int,
                             constraint order_range_pk primary key(order_range)
)partition by range(order_range);

create temp table p1 partition of orders for values from (1) to (1_000_000);
create temp table p2 partition of orders for values from (1_000_000) to (10_000_000);
create temp table p3 partition of orders for values from (10_000_000) to (100_000_000);
create temp table p4 partition of orders for values from (100_000_000) to (1_000_000_000);

insert into orders(order_id, order_range)
select g.item, g.item
from  generate_series(1, current_setting('test.rows', true)::int) g(item);

create unique index orders_gidx on orders using gbtree (order_id);

select schemaname, tablename, tableowner, tablespace from pg_tables where tablename like 'order%';

create temp table order_items (
                                  items_id int,
                                  order_id int,
                                  constraint order_items_fk foreign key(order_id) references orders(order_id)
) partition by reference(order_items_fk);
-- [0A000] ERROR: cannot specify default tablespace for partitioned relations

create UNLOGGED table order_items (
                                      items_id int,
                                      order_id int,
                                      constraint order_items_fk foreign key(order_id) references orders(order_id)
) partition by reference(order_items_fk);
-- [0A000] ERROR: cannot specify default tablespace for partitioned relations


insert into order_items(items_id, order_id)
select g.item, g.item
from  generate_series(1, current_setting('test.rows', true)::int) g(item);

-- ----------------------------------------------------------------------------

select * from pg_config where name in ('PGPRO_EDITION', 'PGPRO_VERSION');


select p.pid || ' phase=' || p.phase
from pg_stat_progress_vacuum as p
         join pg_stat_activity as a using (pid)
where p.relid = 'test'::regclass
  and a.backend_type = 'autovacuum worker'
limit 1;


-- This is a disposable test table. The script intentionally recreates it.

drop table if exists test cascade;
create table test (
  id         bigint generated by default as identity,
  uid_date   date not null,
  payload    text not null,
  updated_at timestamptz not null default clock_timestamp()
) partition by list (uid_date);
create table test_default
  partition of test default
  with (
    fillfactor = 70,
    autovacuum_enabled = true,
    autovacuum_vacuum_threshold = 0,
    autovacuum_vacuum_scale_factor = 0,
    autovacuum_vacuum_insert_threshold = 1000,
    autovacuum_vacuum_insert_scale_factor = 0,
    autovacuum_analyze_threshold = 0,
    autovacuum_analyze_scale_factor = 0,
    autovacuum_vacuum_cost_delay = 10,
    autovacuum_vacuum_cost_limit = 50,
    vacuum_truncate = true
);
create index test_default_id_idx on test_default (id);
create index test_default_payload_idx on test_default (payload);

insert into test (uid_date, payload)
select date '2099-01-01', repeat(md5(random()::text || g::text), 16)
from generate_series(1, 500) as g;



select count(*)
  from test tablesample system (10)
 where uid_date = date '2099-01-01'
   and payload <> '';

with victim as materialized (
    select id
    from test tablesample system (10)
    where uid_date = date '2099-01-01'
    limit 500
        for update skip locked
)
update test as t
set payload = repeat(md5(clock_timestamp()::text || t.id::text), 16),
    updated_at = clock_timestamp()
from victim
where t.uid_date = date '2099-01-01'
  and t.id = victim.id;


with victim as materialized (
    select id
    from test tablesample system (10)
    where uid_date = date '2099-01-01'
    limit 250
        for update skip locked
)
delete from test as t
    using victim
where t.uid_date = date '2099-01-01'
  and t.id = victim.id;


SHOW log_statement;


copy (select pg_backend_pid()) to program 'cat > /tmp/trunc_pid' with (format text);


-- =====================================================================================================================
-- 20270
-- ---------------------------------------------------------------------------------------------------------------------
--1
begin;

create extension if not exists injection_points;

drop table if exists test cascade;
create table test (id serial, value int not null)
  with (fillfactor = 70, autovacuum_enabled = false, vacuum_index_cleanup = off);
create index test_val on test(value);

select pg_relation_filepath('test'::regclass);

--select injection_points_set_local();

--select injection_points_attach('wait-truncate-test-2', 'wait');


insert into test (value) select 1 from generate_series(1, 500000) as g;
update test set value = 2 where id < 500000;

-- 2
commit;
-- После этого коммита остановка на поинте

--select injection_points_run('wait-truncate-test-2');


begin;

truncate test;

select pg_relation_filepath('test'::regclass);

commit;







-- пробуждаем ожидание
select injection_points_wakeup('wait-truncate-test-2');







select regexp_replace(pg_relation_filepath('test'::regclass), '^.*/([0-9]+)$', '\1')::int as relfilenode;

select injection_points_set_local();

select injection_points_attach('wait-truncate-test-2', 'wait');



-- запускаем инжекшен - c-код остановится, команда не завершится, пока не будет вызван wakeup
select injection_points_run('wait-truncate-test-2');

-- выполнится только после пробуждения
select 'продолжаем после пробуждения!' as status;




commit;

-- В другой сессии выполняем TRUNCATE


-- После этого разбудить wait-truncate-test





select regexp_replace(pg_relation_filepath('test'::regclass), '^.*/([0-9]+)$', '\1')::int as num;

-- тут поднять injection_points и переслать в точку где должно ждать значение:
-- select regexp_replace(pg_relation_filepath('test'::regclass), '^.*/([0-9]+)$', '\1')::int as num;

commit;

-- когда в коде си будет выполнено условие и код си должен остановиться после этого как то получить ответ и запустить следующий sql

begin;
truncate test;
commit;

-- после отпустить код си


-- truncate test;

-- select pg_class.oid, pg_class.relname, pg_class.relfilenode, current_setting('data_directory'), pg_relation_filepath(pg_class.relname::text) as path from pg_class where pg_class.relname = 'test';

-- В рамках транзакции, пока она длится, даже при транкейте холодильник не будет для нее вызван т.е.
-- в логе не появится запись _bf_processCollectionsOfRelations need lock для relation pg_relation_filepath('test')
-- Можем заполнить таблицу даже немного и обновить породив мертвые туплы



-- в логе все еще не появится запись _bf_processCollectionsOfRelations need lock для relation pg_relation_filepath('test')
-- так как длится наша транзакция и не вызван интерфейс холодильника, который будет позван в конце транзакции

-- далее делаем коммит, после этого через udp отправляется сообщение холодильнику, как только
-- в ходолильник пришло сообщение об очистки блоков на существующем файле таблице делаем паузу (инжекшен поинт)
-- после получения лока и делаем транкейт таблицы и снимаем паузу.


commit;

begin;
truncate test;

select pg_class.oid, pg_class.relname, pg_class.relfilenode, current_setting('data_directory'), pg_relation_filepath(pg_class.relname::text) as path from pg_class where pg_class.relname = 'test';

commit;

--     # make -sj$(nproc) -C src/test/modules/injection_points install
--


select pg_class.oid, pg_class.relname, pg_class.relfilenode, current_setting('data_directory'),
       pg_relation_filepath(pg_class.relname::text) as path,
       regexp_replace(pg_relation_filepath('test'::regclass), '^.*/([0-9]+)$', '\1')::int as relfile
from pg_class where pg_class.relname = 'test';

select oid, relfilenode from pg_class where relname = 'test';

после
	rel = _bf_readHeapPageChanged(hpc);

vistest = GlobalVisTestFor(NULL);

#ifdef TRACE_BGFREEZER
	ereport(LOG,
			errmsg("_bf_cleanupPage reloid=%d, block=%u, xid=%llu",
				   (int) hpc->rd_id, (uint32) hpc->blockNum, (unsigned long long) hpc->xid));
#endif


вставить инджекшен чтобы
if (rel->rd_locator.relNumber == тому что пришло из sql сессии по инджекшену)
 тут код начинает ждать



-- =====================================================================================================================
-- 20627
-- ---------------------------------------------------------------------------------------------------------------------

-- Подготовка:  mkdir -p /var/tmp/mre_tmp && chmod 700 /var/tmp/mre_tmp
--              /opt/pgpro/ent-16/bin/createdb mre
-- Запуск:      /opt/pgpro/ent-16/bin/psql -d mre -f min_repro.sql

\set ON_ERROR_STOP on

DROP TABLE IF EXISTS mre_t;
DROP PROCEDURE IF EXISTS mre_auto(varchar, int);
DROP TABLESPACE IF EXISTS mre_tmp;

CREATE TABLESPACE mre_tmp LOCATION '/var/tmp/mre_tmp';
SELECT oid AS real_oid FROM pg_tablespace WHERE spcname = 'mre_tmp';

ALTER DATABASE mre SET temp_tablespaces = 'mre_tmp';
\connect -
SHOW temp_tablespaces;

SET maintenance_work_mem = '1242MB';
SET max_parallel_maintenance_workers = 4;
SET min_parallel_table_scan_size = 0;
SET log_temp_files = 0;

CREATE TABLE mre_t (id bigint, grp int, pad text);
INSERT INTO mre_t SELECT g, g % 1000, repeat('x', 50)
FROM generate_series(1, 300000) g;
ALTER TABLE mre_t SET (parallel_workers = 4);
ANALYZE mre_t;

CREATE PROCEDURE mre_auto(IN v_sql varchar, IN p_iter int)
    LANGUAGE plpgsql AS $$
DECLARE err_code text; msg_text text;
BEGIN autonomous
EXECUTE v_sql;
RAISE NOTICE 'iter=% OK', p_iter;
EXCEPTION WHEN others THEN
    GET STACKED DIAGNOSTICS err_code = RETURNED_SQLSTATE, msg_text = MESSAGE_TEXT;
    RAISE NOTICE 'iter=% % : %', p_iter, err_code, msg_text;
END $$;

\set ON_ERROR_STOP off
DO $$
    DECLARE v_sql varchar(1000);
    BEGIN
        FOR i IN 1..15 LOOP
                v_sql := format('create index if not exists mre_t_%s_idx on mre_t(pad, id, grp)', i);
                CALL mre_auto(v_sql, i);
                v_sql := format('drop index if exists mre_t_%s_idx', i);
                CALL mre_auto(v_sql, -i);
            END LOOP;
    END $$;



select * from biha.status_v;


CREATE TABLE t(id int);
select * from pg_backend_pid();

kill -9 69464


DROP TABLE t;
select * from pg_backend_pid();


select * from commits;



-- =====================================================================================================================
-- 20933
-- ---------------------------------------------------------------------------------------------------------------------

select * from version();

CREATE EXTENSION pgpro_autopart;

select current_setting('search_path');

select 'ap_enable_automatic_partition_creation(text, text, text)'::regprocedure::oid;

select * from pg_proc where oid = 16428;

DO $$
BEGIN
IF a_relname IS NULL THEN
    RAISE EXCEPTION 'null table name';
END IF;

IF a_relschema IS NULL THEN
    RAISE EXCEPTION 'null table schema';
END IF;

IF a_interval IS NULL THEN
    RAISE EXCEPTION 'null interval';
END IF;

PERFORM public._ap_enable_automatic_partition_creation(a_relname, a_relschema, a_interval, '', true);
END
$$;


select '_ap_enable_automatic_partition_creation(text, text, text,text,boolean)'::regprocedure::oid;

select * from pg_proc where oid = 16425;


DO $$
DECLARE
    v_funcname text;
v_q text;
v_vname text = a_relname;
v_tname text = 'real_' || v_vname;
v_interval text;
BEGIN

PERFORM public._ap_register_automatic_partition_table(a_relname, a_relschema, 1);

-- Make interval case insensitive.
v_interval = lower(a_interval);

  -- Check parameters of a new partition
PERFORM public._ap_check_new_partition_parameters(a_relname, a_relschema, v_interval, a_firstval, a_isdate);

-- Rename partitioned table.
v_q = 'ALTER TABLE ' || quote_ident(a_relschema) || '.' || quote_ident(a_relname) || ' RENAME TO ' || quote_ident(v_tname) || ';';
RAISE DEBUG 'ALTER TABLE query: "%"', v_q;
EXECUTE v_q;

-- Create view with the same name.
v_q = 'CREATE VIEW ' || quote_ident(a_relschema) || '.' || quote_ident(v_vname) || ' AS SELECT * FROM ' || quote_ident(a_relschema) || '.' || quote_ident(v_tname) || ';';
RAISE DEBUG 'CREATE VIEW query: "%"', v_q;
EXECUTE v_q;

-- Create INSTEAD OF INSERT trigger function.
v_funcname = v_vname || '_insert_autopart_func';
RAISE DEBUG 'function name "%"', v_funcname;

  -- Create INSTREAD OF INSERT trigger for VIEW (using of internal C function).
v_q = 'CREATE TRIGGER ' || quote_ident(v_funcname || '_trigger') || chr(10) ||
        '  INSTEAD OF INSERT ON ' || quote_ident(a_relschema) || '.' || quote_ident(v_vname) || chr(10) ||
        '  FOR EACH ROW EXECUTE PROCEDURE ' || chr(10) ||
        '    public.ap_instead_of_insert_trigger_func(' || quote_literal(v_tname) || ', ' || quote_literal(a_relschema) || ', ' || quote_literal(v_interval) || ', ' || chr(10) ||
        '      ' || quote_literal(a_firstval) || ', ''' || CASE WHEN a_isdate THEN '1' ELSE '0' END || ''');';

RAISE DEBUG 'CREATE TRIGGER query: %', chr(10) || v_q;
EXECUTE v_q;

-- Create INSTEAD OF UPDATE trigger function.
v_funcname = v_vname || '_update_autopart_func';
RAISE DEBUG 'function name "%"', v_funcname;

  -- Create INSTREAD OF UPDATE trigger for VIEW (using of internal C function).
v_q = 'CREATE TRIGGER ' || quote_ident(v_funcname || '_trigger') || chr(10) ||
        '  INSTEAD OF UPDATE ON ' || quote_ident(a_relschema) || '.' || quote_ident(v_vname) || chr(10) ||
        '  FOR EACH ROW EXECUTE PROCEDURE ' || chr(10) ||
        '    public.ap_instead_of_update_trigger_func(' || quote_literal(v_tname) || ', ' || quote_literal(a_relschema) || ', ' || quote_literal(v_interval) || ', ' || chr(10) ||
        '      ' || quote_literal(a_firstval) || ', ''' || CASE WHEN a_isdate THEN '1' ELSE '0' END || ''');';

RAISE DEBUG 'CREATE TRIGGER query: %', chr(10) || v_q;
EXECUTE v_q;
END
$$;



select '_ap_register_automatic_partition_table(text, text, int)'::regprocedure::oid;

select * from pg_proc where oid = 16421;

do $$
    DECLARE
        v_count int;
    BEGIN
        SELECT count(*) INTO v_count FROM public.ap_tables WHERE a_relname IN (apt_relname, 'real_' || apt_relname) AND apt_relschema = a_relschema;
        IF v_count > 0 THEN
            RAISE EXCEPTION 'automatic partition creation for table %.% already enabled', quote_ident(a_relschema), quote_ident(a_relname);
        END IF;

        INSERT INTO public.ap_tables(apt_relname, apt_relschema, apt_mode) VALUES (a_relname, a_relschema, a_mode);
    END
$$;


select * from pg_proc where proname = '_ap_check_new_partition_parameters';


select '_ap_check_new_partition_parameters(text, text, text,text,date)'::regprocedure::oid;

select * from pg_proc where oid = 16425;


do $$

    DECLARE
        v_partattr int;
        v_partkeytype text;
        v_partstrat text;
        v_partnatts int;
        v_reloid  oid := (quote_ident(a_relschema) || '.' ||
                          quote_ident(a_relname))::regclass;
    BEGIN
        -- Get number of attributes in partition key, number of partition attribute,
        -- type of partitioning, type of partition key attribute
        BEGIN
            SELECT
                p.partnatts,
                p.partattrs[0],
                p.partstrat,
                UPPER(format_type(a.atttypid, a.atttypmod))
            INTO STRICT
                v_partnatts, v_partattr, v_partstrat, v_partkeytype
            FROM
                pg_catalog.pg_partitioned_table p,
                pg_attribute a
            WHERE
                a.attrelid = p.partrelid AND
                a.attnum = p.partattrs[0] AND
                p.partrelid = v_reloid;

            -- Perform validations
            IF v_partnatts > 1 THEN
                RAISE EXCEPTION 'composite partition keys are not supported';
            END IF;

            IF v_partstrat != 'r' THEN
                RAISE EXCEPTION 'only RANGE partitioning is supported';
            END IF;

            RAISE DEBUG 'partition attribute "%"', v_partattr;
            RAISE DEBUG 'partitioning strategy "%"', v_partstrat;
            RAISE DEBUG 'partition key type "%"', v_partkeytype;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE EXCEPTION 'table %.% is not partitioned or attribute not found',
                    quote_ident(a_relschema), quote_ident(a_relname);
        END;

        IF a_isdate THEN
            -- Partition key is date/timestamp column
            IF v_partkeytype != 'DATE' AND substring(v_partkeytype FOR 9) != 'TIMESTAMP' THEN
                RAISE EXCEPTION 'only partition key of types DATE, TIMESTAMP, TIMESTAMPTZ is supported';
            END IF;

            IF (a_interval != 'month' AND a_interval != 'year' AND a_interval != 'day' AND a_interval != 'quarter') THEN
                RAISE EXCEPTION 'invalid interval %', quote_literal(a_interval);
            END IF;
        ELSE
            -- Partition key is bigint/integer column
            IF v_partkeytype != 'SMALLINT' AND v_partkeytype != 'INTEGER' AND v_partkeytype != 'BIGINT' THEN
                RAISE EXCEPTION 'only partition key of types SMALLINT, INT, BIGINT is supported';
            END IF;
        END IF;
    END
$$;




CREATE SCHEMA IF NOT EXISTS autopart_schema;
CREATE EXTENSION pgpro_autopart SCHEMA autopart_schema;

CREATE SCHEMA IF NOT EXISTS user_schema;
CREATE TABLE user_schema.t_month (dt date PRIMARY KEY, t text) PARTITION BY RANGE (dt);
SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');

CREATE SCHEMA IF NOT EXISTS jomikk;
SELECT set_config('search_path', current_setting('search_path') || ', jomikk', false);
DROP SCHEMA IF EXISTS jomikk CASCADE;



/*

2026-09-28 11:28:11.423 MSK [126331] XID:[(0)] VTXID:14/7 LOG:  SPI_plan_get_cached_plan : 1 : 1
2026-09-28 11:28:11.423 MSK [126331] XID:[(0)] VTXID:14/7 CONTEXT:  PL/pgSQL expression "v_count > 0"
	PL/pgSQL function autopart_schema._ap_register_automatic_partition_table(text,text,integer) line 6 at IF
	SQL statement "SELECT autopart_schema._ap_register_automatic_partition_table(a_relname, a_relschema, 1)"
	PL/pgSQL function autopart_schema._ap_enable_automatic_partition_creation(text,text,text,text,boolean) line 10 at PERFORM
	SQL statement "SELECT autopart_schema._ap_enable_automatic_partition_creation(a_relname, a_relschema, a_interval, '', true)"
	PL/pgSQL function autopart_schema.ap_enable_automatic_partition_creation(text,text,text) line 15 at PERFORM
2026-09-28 11:28:11.423 MSK [126331] XID:[(0)] VTXID:14/7 STATEMENT:  /*+ Set(generic_plan_fuzz_factor 0.569) Set(write_page_cost 8.458) Set(cpu_tuple_cost 0.085) */
	SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');
2026-09-28 11:28:11.423 MSK [126331] XID:[(0)] VTXID:14/7 LOG:  SPI_plan_get_cached_plan : 2 : 1
2026-09-28 11:28:11.423 MSK [126331] XID:[(0)] VTXID:14/7 CONTEXT:  PL/pgSQL expression "v_count > 0"
	PL/pgSQL function autopart_schema._ap_register_automatic_partition_table(text,text,integer) line 6 at IF
	SQL statement "SELECT autopart_schema._ap_register_automatic_partition_table(a_relname, a_relschema, 1)"
	PL/pgSQL function autopart_schema._ap_enable_automatic_partition_creation(text,text,text,text,boolean) line 10 at PERFORM
	SQL statement "SELECT autopart_schema._ap_enable_automatic_partition_creation(a_relname, a_relschema, a_interval, '', true)"
	PL/pgSQL function autopart_schema.ap_enable_automatic_partition_creation(text,text,text) line 15 at PERFORM
2026-09-28 11:28:11.423 MSK [126331] XID:[(0)] VTXID:14/7 STATEMENT:  /*+ Set(generic_plan_fuzz_factor 0.569) Set(write_page_cost 8.458) Set(cpu_tuple_cost 0.085) */
	SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');
2026-09-28 11:28:11.424 MSK [126333] XID:[(0)] VTXID:16/7 LOG:  SPI_plan_get_cached_plan : 1 : 1
2026-09-28 11:28:11.424 MSK [126333] XID:[(0)] VTXID:16/7 CONTEXT:  PL/pgSQL expression "v_count > 0"
	PL/pgSQL function autopart_schema._ap_register_automatic_partition_table(text,text,integer) line 6 at IF
	SQL statement "SELECT autopart_schema._ap_register_automatic_partition_table(a_relname, a_relschema, 1)"
	PL/pgSQL function autopart_schema._ap_enable_automatic_partition_creation(text,text,text,text,boolean) line 10 at PERFORM
	SQL statement "SELECT autopart_schema._ap_enable_automatic_partition_creation(a_relname, a_relschema, a_interval, '', true)"
	PL/pgSQL function autopart_schema.ap_enable_automatic_partition_creation(text,text,text) line 15 at PERFORM
2026-09-28 11:28:11.424 MSK [126333] XID:[(0)] VTXID:16/7 STATEMENT:  /*+ Set(generic_plan_fuzz_factor 0.569) Set(write_page_cost 8.458) Set(cpu_tuple_cost 0.085) */
	SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 DEBUG:  io 896       |op invalid|target invalid|state IDLE            : updating state to HANDED_OUT at character 14
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 QUERY:  v_interval = lower(a_interval)
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 DEBUG:  io 896       |op invalid|target invalid|state HANDED_OUT      : adding cb #1, id 2/aio_shared_buffer_readv_cb at character 14
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 QUERY:  v_interval = lower(a_interval)
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 DEBUG:  io 896       |op invalid|target smgr|state HANDED_OUT      : adding cb #2, id 1/aio_md_readv_cb at character 14
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 QUERY:  v_interval = lower(a_interval)
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 DEBUG:  io 896       |op readv|target smgr|state HANDED_OUT      : updating state to DEFINED at character 14
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 QUERY:  v_interval = lower(a_interval)
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 DEBUG:  io 896       |op readv|target smgr|state DEFINED         : calling cb #1 2/aio_shared_buffer_readv_cb->stage(8) at character 14
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 QUERY:  v_interval = lower(a_interval)
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 DEBUG:  io 896       |op readv|target smgr|state DEFINED         : updating state to STAGED at character 14
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 QUERY:  v_interval = lower(a_interval)
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 DEBUG:  io 896       |op readv|target smgr|state STAGED          : staged (synchronous: 1, in_batch: 0) at character 14
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 QUERY:  v_interval = lower(a_interval)
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 DEBUG:  io 896       |op readv|target smgr|state STAGED          : updating state to SUBMITTED at character 14
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 QUERY:  v_interval = lower(a_interval)
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 DEBUG:  io 896       |op readv|target smgr|state SUBMITTED       : updating state to COMPLETED_IO at character 14
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 QUERY:  v_interval = lower(a_interval)
2026-09-28 11:28:11.424 MSK [126333] XID:[(0)] VTXID:16/7 LOG:  SPI_plan_get_cached_plan : 2 : 0
2026-09-28 11:28:11.424 MSK [126333] XID:[(0)] VTXID:16/7 CONTEXT:  PL/pgSQL expression "v_count > 0"
	PL/pgSQL function autopart_schema._ap_register_automatic_partition_table(text,text,integer) line 6 at IF
	SQL statement "SELECT autopart_schema._ap_register_automatic_partition_table(a_relname, a_relschema, 1)"
	PL/pgSQL function autopart_schema._ap_enable_automatic_partition_creation(text,text,text,text,boolean) line 10 at PERFORM
	SQL statement "SELECT autopart_schema._ap_enable_automatic_partition_creation(a_relname, a_relschema, a_interval, '', true)"
	PL/pgSQL function autopart_schema.ap_enable_automatic_partition_creation(text,text,text) line 15 at PERFORM
2026-09-28 11:28:11.424 MSK [126333] XID:[(0)] VTXID:16/7 STATEMENT:  /*+ Set(generic_plan_fuzz_factor 0.569) Set(write_page_cost 8.458) Set(cpu_tuple_cost 0.085) */
	SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 DEBUG:  io 896       |op readv|target smgr|state COMPLETED_IO    : calling cb #2, id 1/aio_md_readv_cb->complete_shared(0) with distilled result: (status OK, id 0, error_data 0, result 8192) at character 14
2026-09-28 11:28:11.424 MSK [126331] XID:[(741)] VTXID:14/7 QUERY:  v_interval = lower(a_interval)
TRAP: failed Assert("SearchPathMatchesCurrentEnvironment(plansource->search_path)"), File: "/home/jomikk/issues/20933/ent/build/../src/backend/executor/spi.c", Line: 2109, PID: 126333


*/

drop view user_schema.t_month;

/*+ Set(parallel_tuple_cost 0.523) NoIndexScan(user_schema.t_month) Rows(user_schema.t_month *653) */
CREATE TABLE user_schema.t_month (dt date PRIMARY KEY, t text) PARTITION BY RANGE (dt);

SELECT autopart_schema.ap_disable_automatic_partition_creation('t_month', 'user_schema');
DO $$
BEGIN
  FOR i IN 1..15 LOOP
    SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');
  END LOOP;
END $$;


SELECT count(*)  FROM autopart_schema.ap_tables;
SELECT *  FROM autopart_schema.ap_tables;

SELECT * FROM autopart_schema.ap_tables WHERE 't_month' IN (apt_relname, 'real_' || apt_relname) AND apt_relschema = 'user_schema';

SELECT count(*) INTO v_count FROM autopart_schema.ap_tables WHERE a_relname IN (apt_relname, 'real_' || apt_relname) AND apt_relschema = a_relschema;
IF v_count > 0 THEN




CREATE SCHEMA test_schema;
CREATE TABLE test_schema.test_table (id int);

insert into test_schema.test_table select g FROM generate_series(1, 300000) g;;

-- 2. Создаём функцию, которая меняет search_path и выполняет запрос
CREATE OR REPLACE FUNCTION test_schema.change_search_path_and_query()
    RETURNS void AS $$
BEGIN


    -- Меняем search_path внутри функции
    PERFORM set_config('search_path', 'test_schema', false);



    -- Выполняем запрос, который будет кэширован
    PERFORM * FROM test_table;
END;
$$ LANGUAGE plpgsql;


-- 2. Создаём функцию, которая меняет search_path и выполняет запрос
CREATE OR REPLACE FUNCTION test_schema.change_search_path_and_query2()
    RETURNS void AS $$
BEGIN
    PERFORM set_config('search_path', 'public', false);



    -- Выполняем запрос, который будет кэширован
    PERFORM * FROM test_schema.test_table;
END;
$$ LANGUAGE plpgsql;

begin;
-- 3. Вызываем функцию первый раз, чтобы план закэшировался
-- В этот момент search_path будет 'test_schema', и план сохранится с этим путём.
SELECT test_schema.change_search_path_and_query();

-- 4. Теперь меняем search_path в самой сессии
SET search_path TO public;
commit;
-- 5. Снова вызываем функцию.
-- PL/pgSQL попытается использовать кэшированный план из шага 3,
-- но обнаружит, что текущий search_path ('public') не совпадает с сохранённым ('test_schema').
-- Это должно вызвать Assert-падение.
SELECT test_schema.change_search_path_and_query2();


commit;

select set_config('search_path', 'test_schema', false);
do $$
    begin
        for i in 1..1 loop
                perform * from generate_series(1, 1);
            end loop;
    end $$;
select count(*) from test_table;


SET search_path TO public;

DO $$
    BEGIN
        FOR i IN 1..15 LOOP
                PERFORM * FROM test_schema.test_table;
            END LOOP;
        FOR i IN 1..15 LOOP
                PERFORM * FROM test_schema.test_table;
            END LOOP;
    END $$;



create table test_replica_identity6 (id int identyty );

create schema if not exists user_schema;
-- create table user_schema.t_month (dt date primary key, t text) partition by range (dt);
select public.func2();

create schema if not exists jomikk;
select set_config('search_path', current_setting('search_path') || ', jomikk', false);
drop schema if exists jomikk cascade;



select version();

select * from pg_config;



select * from airplanes;






select * from pg_available_extensions;





select g.id, pg_backend_pid(), md5(random()::text) from generate_series(1, 20000) as g(id);



-- Тест для проверки видимости строки, вставленной AFTER-триггером,
-- в проверке внешнего ключа через Fast Path.
CREATE TABLE parent_fk_test (id int PRIMARY KEY);
CREATE TABLE child_fk_test (id int REFERENCES parent_fk_test);

-- Создаём STABLE функцию, которая вставляет строку в родительскую таблицу.
-- (В реальном сценарии это может быть каст или функция сравнения).
CREATE OR REPLACE FUNCTION insert_parent_stable(p_id int) RETURNS int
    LANGUAGE plpgsql STABLE AS $$
BEGIN
    INSERT INTO parent_fk_test VALUES (p_id) ON CONFLICT DO NOTHING;
    RETURN p_id;
END;
$$;

-- Вставляем через триггер, чтобы спровоцировать вызов функции в контексте,
-- где Fast Path может использовать не тот снимок.
CREATE OR REPLACE FUNCTION child_after_trigger() RETURNS trigger
    LANGUAGE plpgsql AS $$
BEGIN
    PERFORM insert_parent_stable(NEW.id);
    RETURN NEW;
END;
$$;

CREATE TRIGGER child_after_trig
    AFTER INSERT ON child_fk_test
    FOR EACH ROW EXECUTE FUNCTION child_after_trigger();

-- Этот INSERT должен УСПЕШНО пройти, если Fast Path использует правильный снимок.
-- Если Fast Path берёт снимок слишком рано (до триггера), он может не увидеть
-- строку, вставленную AFTER-триггером, и ошибочно выдать foreign_key_violation.
INSERT INTO child_fk_test VALUES (1);

-- Проверяем, что строка действительно есть.
SELECT * FROM parent_fk_test WHERE id = 1;



-- 1. Таблицы для проверки
CREATE TABLE lookup_rows (v int);
CREATE TABLE pk_fast (v int PRIMARY KEY);
CREATE TABLE fk_fast (k int REFERENCES pk_fast(v));

-- 2. STABLE-функция, которая ЧИТАЕТ строку (без INSERT)
CREATE FUNCTION lookup_key_to_int(k int) RETURNS int
    LANGUAGE plpgsql STABLE AS $$
DECLARE
    result int;
BEGIN
    SELECT r.v INTO result FROM lookup_rows AS r WHERE r.v = k;
    RETURN coalesce(result, -1);
END;
$$;

-- 3. Триггер, который ВСТАВЛЯЕТ нужную строку в lookup_rows
CREATE FUNCTION add_lookup_row() RETURNS trigger
    LANGUAGE plpgsql VOLATILE AS $$
BEGIN
    INSERT INTO lookup_rows VALUES (NEW.k);
    RETURN NEW;
END;
$$;

CREATE TRIGGER "AAA_lookup" AFTER INSERT ON fk_fast
    FOR EACH ROW EXECUTE FUNCTION add_lookup_row();

-- 4. Подготовка данных
INSERT INTO pk_fast VALUES (1);

-- 5. Ключевой тест:
-- Если fast-path использует неправильный снимок, STABLE-функция не увидит
-- строку, вставленную AFTER-триггером, и проверка FK ошибочно упадёт.
INSERT INTO fk_fast VALUES (2);






-- Тест на инвалидацию метаданных Fast Path при изменении pg_amop.
-- Требует прав суперпользователя для манипуляций с системными каталогами.
BEGIN;

-- Создаём свои типы и оператор, чтобы не ломать системные.
CREATE TYPE myint4;
CREATE FUNCTION myint4_in(cstring) RETURNS myint4 LANGUAGE internal IMMUTABLE STRICT AS 'int4in';
CREATE FUNCTION myint4_out(myint4) RETURNS cstring LANGUAGE internal IMMUTABLE STRICT AS 'int4out';
CREATE TYPE myint4 (INPUT = myint4_in, OUTPUT = myint4_out, LIKE = int4);

-- Создаём таблицы с внешним ключом cross-type (int4 -> myint4).
CREATE TABLE pk_amop (a myint4 PRIMARY KEY);
CREATE TABLE fk_amop (a int4 REFERENCES pk_amop);

-- Заполняем.
INSERT INTO pk_amop VALUES (1), (2);

-- Первый INSERT прогревает кэш Fast Path.
INSERT INTO fk_amop VALUES (1);

-- Теперь «ломаем» оператор равенства в семействе операторов.
-- (В реальном тесте это делается через UPDATE pg_amop, но здесь
--  мы просто проверяем, что последующий INSERT не упадёт с XX000).
-- Восстанавливаем оператор.
-- ...

-- После исправления (если оно есть) этот INSERT должен работать.
INSERT INTO fk_amop VALUES (2);

ROLLBACK;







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



-- --------------------------------------------------------------------------------------------------------------------
-- --------------------------------------------------------------------------------------------------------------------
-- --------------------------------------------------------------------------------------------------------------------
select pg_backend_pid() as pid, version() as ver;

drop table if exists grid2 cascade;

create table grid2(x bigint, y bigint) partition by range (x,y);

-- two dim range, ok
create table g2_part1 partition of grid2 for values from (1,3) to (7,11);
create table g2_part2 partition of grid2 for values from (7,11) to (13,15);
create table g2_part3 partition of grid2 for values from (13,15) to (15,17);
create table g2_part4 partition of grid2 for values from (15,17) to (19,21);


-- two dim range, err
create table g2_part5 partition of grid2 for values from (5,15) to (13,17); -- ошибка на старом алгоритме, но диапазон подходящий
create table g2_part8 partition of grid2 for values from (9, 2) to (19, 7); -- ошибка на старом алгоритме, но диапазон подходящий
create table g2_part9 partition of grid2 for values from (8, 7) to (12, 10); -- ошибка на старом алгоритме, но диапазон подходящий

create table g2_part6 partition of grid2 for values from (6,10) to (13,17); -- ошибка должна быть на g2_part1
create table g2_part7 partition of grid2 for values from (8,12) to (13,17); -- ошибка должна быть на g2_part2


insert into grid2(x, y) select 3,6;
select * from g2_part1;

insert into grid2(x, y) select 15,5;
select * from g2_part8;




select * from g2_part5;

update grid2
--    set (x,y) = (10,16)
set (x,y) = (16,5)
where (x,y) = (15,5);
-- An I/O error occurred while sending to the backend.

select * from g2_part8;

select * from g2_part5;

delete from grid2
where (x,y) = (15,5);

select * from g2_part8;







create table g2_part8 partition of grid2 for values from (100,500) to (200,700);


select * from g2_part5;

drop table if exists grid1 cascade;
drop table if exists grid2 cascade;
drop table if exists grid3 cascade;

create table grid1(x bigint, y bigint) partition by range (x);
create table grid2(x bigint, y bigint) partition by range (x,y);
create table grid3(x bigint, y bigint, z bigint) partition by range (x,y,z);

-- one dim range, ok
create table g1_part1 partition of grid1 for values from (1) to (7);
create table g1_part2 partition of grid1 for values from (7) to (11);
-- one dim range, err
create table g1_part2 partition of grid1 for values from (2) to (4);
create table g1_part2 partition of grid1 for values from (4) to (8);
create table g1_part2 partition of grid1 for values from (4) to (12);
create table g1_part2 partition of grid1 for values from (8) to (10);
create table g1_part2 partition of grid1 for values from (8) to (12);

-- two dim range, ok
create table g2_part1 partition of grid2 for values from (1,3) to (7,11);
create table g2_part2 partition of grid2 for values from (7,11) to (13,15);
create table g2_part3 partition of grid2 for values from (13,15) to (15,17);
create table g2_part4 partition of grid2 for values from (15,17) to (19,21);
-- two dim range, ok
create table g2_part1 partition of grid2 for values from (1,3) to (7,11);
create table g2_part2 partition of grid2 for values from (9,13) to (15,17);
create table g2_part3 partition of grid2 for values from (15,17) to (19,21);
create table g2_part4 partition of grid2 for values from (23,21) to (29,27);
-- two dim range, ok
create table g2_part1 partition of grid2 for values from (1,3) to (7,11);
create table g2_part2 partition of grid2 for values from (9,13) to (15,17);
create table g2_part3 partition of grid2 for values from (17,19) to (21,23);
create table g2_part4 partition of grid2 for values from (23,25) to (29,27);
-- two dim range, err
create table g2_part5 partition of grid2 for values from (5,15) to (13,17); -- на нашем теперь тру
create table g2_part5 partition of grid2 for values from (5,10) to (13,17); -- на нашем теперь сбой на 1 и это верно
create table g2_part5 partition of grid2 for values from (5,12) to (13,17); -- на нашем теперь сбой на 2 и это верно

create table g2_part3 partition of grid2 for values from (2, 6) to (4, 10);

/*
Сейчас алгоритм проверяет каждую новую пару аттрибутов ключа секционирования с логическим И
т.е. каждая пара должна пройти проверку, на каждой партиции
это позволяет существовать только диагональным n мерным ключам секционирования
это видится неверным так как проверка прекращается если найдена партиция, где такая проверка не проходит
в коде есть индексес который определяет где есть разрыв между интервалами ключа секционирования.
*/




create table g3_part1 partition of grid3 for values from (1,3,5) to (7,11,13);



/*
{PARTITIONBOUNDSPEC :strategy r :is_default false :modulus 0 :remainder 0 :listdatums <> :lowerdatums
(
  {PARTITIONRANGEDATUM :kind 0 :value
    {CONST :consttype 20 :consttypmod -1 :constcollid 0 :constlen 8 :constbyval true :constisnull false :location -1 :constvalue 8 [ 1 0 0 0 0 0 0 0 ]}
  :location -1}
  {PARTITIONRANGEDATUM :kind 0 :value
    {CONST :consttype 20 :consttypmod -1 :constcollid 0 :constlen 8 :constbyval true :constisnull false :location -1 :constvalue 8 [ 3 0 0 0 0 0 0 0 ]}
  :location -1}
) :upperdatums
(
  {PARTITIONRANGEDATUM :kind 0 :value
    {CONST :consttype 20 :consttypmod -1 :constcollid 0 :constlen 8 :constbyval true :constisnull false :location -1 :constvalue 8 [ 5 0 0 0 0 0 0 0 ]}
  :location -1}
  {PARTITIONRANGEDATUM :kind 0 :value
    {CONST :consttype 20 :consttypmod -1 :constcollid 0 :constlen 8 :constbyval true :constisnull false :location -1 :constvalue 8 [ 11 0 0 0 0 0 0 0 ]}
  :location -1}
) :location -1}
*/

select pt.oid , -- oid секционированной таблицы
       pt.relname,  -- имя секционированной таблицы
       p.partnatts, -- количество полей в ключе секционирования.
       pb.oid,      -- oid секции секционированной таблицы
       pb.relname,  -- имя секции
       pg_get_expr(pb.relpartbound, pb.oid) as partition_bound,
       pb.relpartbound,
       pg_get_partkeydef(pb.oid) as partition_key
from pg_partitioned_table p
         join pg_inherits i on i.inhparent = p.partrelid
         join pg_class pt on pt.oid = i.inhparent
         join pg_class pb on pb.oid = i.inhrelid
where pt.relname in ('grid1', 'grid2', 'grid3')
order by pt.oid;


select
    p.relname as partition_name,
    pp.relname as parent_table,
    pg_get_expr(c.relpartbound, c.oid) as partition_bound,
    pg_get_partkeydef(p.oid) as partition_key,
    *
from pg_inherits i
         join pg_class p on i.inhrelid = p.oid
         join pg_class pp on i.inhparent = pp.oid
         join pg_partitioned_table pt on pp.oid = pt.partrelid
         join pg_class c on p.oid = c.oid
where pp.relname in ('grid1', 'grid2', 'g2_part1');


select * from pg_inherits order by inhparent;
select * from pg_partitioned_table;
select * from pg_class where oid = 3124;

-- 1) Посмотреть когда успешно создается вторая партиция.  [1,5]x[3,11] vs [6,8]x[4,10]
-- Проверяет 6 < 8 -> 1 < 6 -> 5 < 6 и создает партицию ... что-то неправильное.
create table rectangle2 partition of grid (check (x between 6 and 8 and y between 4 and 10)) for values from (6, 4) to (8, 10);


-- 2) Когда ошибка в создании второй партиции из-за диапазона.
create table rectangle3 partition of grid (check (x between 6 and 8 and y between 4 and 10)) for values from (2, 6) to (4, 10);




-- check 46442 oid for rectangle1
create table rectangle1 partition of grid (check (x between 1 and 5 and y between 1 and 5)) for values from (1, 1) to (6, 2);

insert into rectangle1(x, y) select 5,5;
-- ok
insert into rectangle1(x, y) select 5,6;
-- [23514] ERROR: new row for relation "rectangle1" violates check constraint "rectangle1_check"
--   Detail: Failing row contains (5, 6).

create table rectangle3 partition of grid (check (x between 1 and 5 and y between 6 and 10)) for values from (2, 5) to (7, 13);
-- [42P17] ERROR: partition "rectangle3" would overlap partition "rectangle1"






select version();


select context, category, count(*),
       (select string_agg(t.name,',')
        from pg_settings t
        where (t.context, t.category) = (tt.context, tt.category)
          and t.name in ('huge_page_size', 'autovacuum_vacuum_threshold', 'work_mem', 'enable_part_by_ref'))
from pg_settings tt
group by context, category
order by category, context ;


select * from pg_file_settings;


select 'pg_file_settings' as method, name, setting as value, applied, error
from pg_file_settings where name in ('work_mem','shared_buffers');

select * from pg_settings where category = 'Preset Options';


REINDEX INDEX "public"."idx_readings_2025_11_brin";

-- проверяем, установлено ли расширение в системе
select * from pg_available_extensions
where name in ('pg_stat_kcache', 'pg_stat_statements', 'pgpro_stats');


create extension  pgpro_stats;

select * from pgpro_stats_inval_status;


select queryid, planid, query, plan, calls
from public.pgpro_stats_statements
where query like '%pgbench_accounts SET%';

select count(*) from public.pgpro_stats_statements;

create extension pg_stat_statements;
create extension   pg_stat_kcache;




create table acc (id text, balance numeric not null) partition by hash(id);
create table acc_1 partition of acc for values with ( modulus 2, remainder 0);
create table acc_2 partition of acc for values with ( modulus 2, remainder 1);
-- create table acc_2_base (id text, balance numeric not null);

create extension if not exists postgres_fdw;

-- Создаётся сервер, указывающий на свою же БД
drop server if exists loopback cascade ;
create server loopback
    foreign data wrapper postgres_fdw
    options (dbname 'postgres', host 'localhost');

-- Или без подключения (внутри той же БД)
-- create server loopback
--     foreign data wrapper postgres_fdw
--     options (dbname 'postgres');

create user mapping for current_user server loopback;

-- create foreign table acc_2 partition of acc
--     for values with (modulus 2, remainder 1)
--     server loopback options (table_name 'acc_2_base');

insert into acc_1 values ('aaaa', 651), ('cccc', 701);

insert into acc values ('aaa', 650), ('ccc', 700);


create foreign table acc_2 partition of acc
    for values with (modulus 2, remainder 1)
    server loopback options (table_name 'acc_2');


insert into acc_1 values ('aaaa', 1651), ('cccc', 1701);

insert into acc values ('aaa', 1650), ('ccc', 1700);

create table acc_2 partition of acc for values with ( modulus 2, remainder 1);

drop foreign table acc_2;

create table acc_2 partition of acc for values with ( modulus 2, remainder 1);

insert into acc values ('aaa', 1650), ('ccc', 1700);

create foreign table acc_2 partition of acc
    for values with (modulus 2, remainder 1)
    server loopback options (table_name 'acc_2');


explain(verbose, costs off)
update acc a
set balance = b.balance + 100
from (select balance from acc where id='ccc') as b
where id='aaa';

with doup as (update acc set balance = balance + 100 where id='ccc' returning *)
update acc a
set balance = doup.balance + 100
from doup
where a.id='aaa';

select * from acc;

select * from acc_1;
select * from acc_2;

select * from acc_2_base;




create table test(id int);

create foreign table test_self (id int)
    server loopback options (table_name 'test_self');

insert into test_self select 1;


-- \c postgres

create database remote;
create database test;

-- \c remote

create table measurement (
                             city_id         int not null,
                             logdate         date not null,
                             peaktemp        int,
                             unitsales       int
) partition by range (logdate);

create table measurement_y2006m02 partition of measurement
    for values from ('2006-02-01') to ('2006-03-01');

create table measurement_y2006m03 partition of measurement
    for values from ('2006-03-01') to ('2006-04-01');

create table measurement_y2006m04 partition of measurement
    for values from ('2006-04-01') to ('2006-05-01');

insert into measurement values (1,'2006-02-01',1,1);
insert into measurement values (2,'2006-03-01',1,1);
insert into measurement values (3,'2006-04-01',1,1);

select ctid, * from measurement;
/*
remote=# select ctid, * from measurement;
ctid  | city_id |  logdate   | peaktemp | unitsales
-------+---------+------------+----------+-----------
 (0,1) |       1 | 2006-02-01 |        1 |         1
 (0,1) |       2 | 2006-03-01 |        1 |         1
 (0,1) |       3 | 2006-04-01 |        1 |         1
(3 rows)
*/


-- \c test

create extension if not exists postgres_fdw;

drop server if exists fdw_oltp_n1 cascade ;
create server fdw_oltp_n1 foreign data wrapper postgres_fdw options (host 'localhost', port '5432', dbname 'remote');

create user mapping for public server fdw_oltp_n1 options (password 'postgres');


create foreign table measurement_fdw
    (
        city_id1 int options (column_name 'city_id') not null,
        logdate1 date options (column_name 'logdate') not null,
        peaktemp1 text options (column_name 'peaktemp'),
        unitsales1 integer options (column_name 'unitsales')
        )
    server fdw_oltp_n1
    options (schema_name 'public', table_name 'measurement');



delete from measurement_fdw
    using (
        select t1.city_id1 sub_city_id
        from measurement_fdw t1
        where t1.city_id1=1
        limit 10000
    ) sub
where measurement_fdw.city_id1 = sub.sub_city_id
returning city_id1, logdate1, peaktemp1, unitsales1;

/*
Проверим записи в таблице measurement - их нету, он все удалились

remote=# \c test;
You are now connected to database "test" as user "postgres".
test=#         delete from measurement_fdw
                               test-#         using (
test(#            select t1.city_id sub_city_id
test(#            from measurement_fdw t1
test(#            where t1.city_id=1
test(#            limit 10000
test(#         ) sub
test-#         where measurement_fdw.city_id = sub.sub_city_id
test-#         returning city_id, logdate, peaktemp, unitsales
test-# ;
 city_id |  logdate   | peaktemp | unitsales
---------+------------+----------+-----------
       1 | 2006-02-01 | 1        |         1
(1 row)

DELETE 1
test=# select * from measurement_fdw;
 city_id | logdate | peaktemp | unitsales
---------+---------+----------+-----------
(0 rows)

Хотя должно была удалиться одна запись с условием city_id=1.
*/


select * from measurement_fdw;


create extension if not exists injection_points;

select version();
--
truncate test;
-- commit;
SELECT injection_points_wakeup('wait-truncate-test-2');


set search_path to public;
do $$
    begin
        for i in 1..1 loop
                perform * from generate_series(1, 1);
            end loop;
    end $$;
select count(*) from test_schema.test_table;








SELECT pg_relation_filepath('test');

SELECT
    pg_relation_filepath('test') AS relative_path,
    current_setting('data_directory') || '/' ||
    pg_relation_filepath('test') AS absolute_path;



select schemaname, tablename, tableowner, tablespace from pg_tables where tablename = 'test';

select * from pg_temp_1.test;


-- This is a disposable test table. The script intentionally recreates it.
CREATE SCHEMA IF NOT EXISTS xpress;
DROP TABLE IF EXISTS xpress.msgarchivestore CASCADE;

CREATE TABLE xpress.msgarchivestore (
                                        id         bigint GENERATED BY DEFAULT AS IDENTITY,
                                        uid_date   date        NOT NULL,
                                        payload    text        NOT NULL,
                                        updated_at timestamptz NOT NULL DEFAULT clock_timestamp()
) PARTITION BY LIST (uid_date);

CREATE TABLE xpress.msgarchivestore_default
    PARTITION OF xpress.msgarchivestore DEFAULT
    WITH (
             fillfactor = 70,
             autovacuum_enabled = true,
             autovacuum_vacuum_threshold = 0,
             autovacuum_vacuum_scale_factor = 0,
             autovacuum_vacuum_insert_threshold = 1000,
             autovacuum_vacuum_insert_scale_factor = 0,
             autovacuum_analyze_threshold = 0,
             autovacuum_analyze_scale_factor = 0,
             autovacuum_vacuum_cost_delay = 10,
             autovacuum_vacuum_cost_limit = 50,
             vacuum_truncate = true
);

-- Updating payload is deliberately non-HOT and gives autovacuum index work.
CREATE INDEX msgarchivestore_default_id_idx
    ON xpress.msgarchivestore_default (id);

CREATE INDEX msgarchivestore_default_payload_idx
    ON xpress.msgarchivestore_default (payload);

select version();


select pg_numa_available();



select pg_numa_query_pages();


select count(*) from xpress.msgarchivestore;








-- Перед запуском тестов!!!

create extension if not exists injection_points;

select injection_points_set_local();

select injection_points_attach('wait-truncate-test-2', 'wait');


-- запускаем инжекшен - c-код остановится, команда не завершится, пока не будет вызван wakeup
select injection_points_run('wait-truncate-test-2');

-- выполнится только после пробуждения
select 'продолжаем после пробуждения!' as status;


update test set value = 2 where id < 500000;



truncate test;


select version();


select status, count(*) as count from gitlab_pipelines group by status;

select min(id), max(id) from gitlab_pipelines;

select * from gitlab_pipelines where id = 1509658;


-- jobs ...

select min(started_at),  max(started_at) as count from gitlab_jobs;
-- > 2026-08-05 07:46:30.798000 +00:00, 2026-11-14 16:09:24.371000 +00:00


select runner_id, count(*) as count from gitlab_jobs group by runner_id order by count desc;

select runner_id, stage, status,  count(*) as count
  from gitlab_jobs
 where runner_id = 471
 group by runner_id, stage, status order by runner_id,stage, status;


-- Проведено исследование на pipeline_id = 1509658 в project_id = 2,
-- производился перезапуск одной и той же джобы независимо от финального статуса,
-- что соответствовало - повторению на одном коммите, джоба под name = 'AMD64 Debian 13 (extra flags)' и для stage = 'Check-world'
-- основной признак каждое падение теста не повторялось после повторного выполнения джобы

select  min(started_at) as begin,  max(started_at) as end
from gitlab_jobs
where pipeline_id = 1509658
  and name = 'AMD64 Debian 13 (extra flags)'
  and stage = 'Check-world';

select name, stage, status,  count(*) as count
from gitlab_jobs
where pipeline_id = 1509658
  and name = 'AMD64 Debian 13 (extra flags)'
  and stage = 'Check-world'
group by name, stage, status order by name, stage, status;

-- AMD64 Debian 13 (extra flags),Check-world,failed,4
-- AMD64 Debian 13 (extra flags),Check-world,success,377

-- | name | stage | status | count |
-- | :--- | :--- | :--- | :--- |
-- | AMD64 Debian 13 \(extra flags\) | Check-world | failed | 4 |
-- | AMD64 Debian 13 \(extra flags\) | Check-world | success | 377 |

-- Список джоб, работа которых закончилась с ошибкой на падении теста (по идентификатору джобы через апи доступен трейс)

select pipeline_id, runner_id, id as job_id
from gitlab_jobs
where pipeline_id = 1509658
  and name = 'AMD64 Debian 13 (extra flags)'
  and stage = 'Check-world'
  and status = 'failed'
order by pipeline_id, runner_id;

-- | pipeline\_id | runner\_id | job\_id |
-- | :--- | :--- | :--- |
-- | 1509658 | 471 | 13681378 |
-- | 1509658 | 471 | 13415490 |
-- | 1509658 | 1546 | 13609861 |
-- | 1509658 | 1549 | 13611116 |


select * from gitlab_failed_collaborating_jobs where failed_job_id in (13681378,13415490,13609861,13611116);

select * from gitlab_jobs where id = 13681378; --2026-11-13 19:49:47.307000 +00:00

select * from gitlab_jobs where runner_id = 471 and  item between 80000 and 80500; --2026-11-13 19:49:47.307000 +00:00


select * from gitlab_jobs where pipeline_id = 1509658 and  item between 80000 and 80500; --2026-11-13 19:49:47.307000 +00:00




select runner_id, name, stage, status,  count(*) as count
from gitlab_jobs
where pipeline_id = 1509658
  and name = 'AMD64 Debian 13 (extra flags)'
group by runner_id, name, stage, status order by runner_id, name, stage, status;




select runner_id, name, stage, status,  count(*) as count
from gitlab_jobs
where pipeline_id = 1509658
group by runner_id, name, stage, status order by runner_id, name, stage, status;



select * from gitlab_jobs where runner_id = 471 order by started_at desc;




select * from gitlab_failed_collaborating_jobs order by started_at desc;

-- failed_other = failed_this когда в данном стайдже это одна ошибка
with job_analiz as (select (select count(*)
                            from gitlab_jobs
                            where pipeline_id = failed_pipeline_id
                              and stage = (select stage
                                           from gitlab_jobs
                                           where pipeline_id = failed_pipeline_id
                                             and id = failed_job_id)) as      all_jobs_on_pipeline,
                           (select count(*)
                            from gitlab_jobs
                            where pipeline_id = failed_pipeline_id
                              and status = 'success'
                              and stage = (select stage
                                           from gitlab_jobs
                                           where pipeline_id = failed_pipeline_id
                                             and id = failed_job_id)) as      success_jobs_on_pipeline,
                           (select count(*)
                            from gitlab_jobs
                            where pipeline_id = failed_pipeline_id
                              and status = 'failed'
                              and stage = (select stage
                                           from gitlab_jobs
                                           where pipeline_id = failed_pipeline_id
                                             and id = failed_job_id)) as      failed_jobs_on_pipeline,
                           (select count(*)
                            from gitlab_jobs
                            where pipeline_id = failed_pipeline_id
                              and (stage, name) = (select stage, name
                                                   from gitlab_jobs
                                                   where pipeline_id = failed_pipeline_id
                                                     and id = failed_job_id)) count_job_on_pipeline,
                           (select count(*)
                            from gitlab_jobs
                            where pipeline_id = failed_pipeline_id
                              and status = 'failed'
                              and (stage, name) = (select stage, name
                                                   from gitlab_jobs
                                                   where pipeline_id = failed_pipeline_id
                                                     and id = failed_job_id)) count_failed_job_on_pipeline,
                           *
                    from gitlab_failed_collaborating_jobs)
select * from job_analiz
 where failed_jobs_on_pipeline = 1 -- runner_id = 471
   and count_job_on_pipeline = 1
  and count_failed_job_on_pipeline = 1;

--where failed_pipeline_id = 1482027;
--   and ( failed_pipeline_id = 1509658 or 1509658 = ANY(neighbor_pipeline_ids) )
-- order by started_at desc;


select stage, name from gitlab_jobs
where pipeline_id = 1509658 and id = 13611116;


select count(*) from gitlab_jobs
where pipeline_id = 1509658
  --and status = 'failed'
  and (stage, name) = ('Check-world', 'AMD64 Debian 13 (extra flags)');



select stage, status, count(*) as count from gitlab_jobs where pipeline_id = 1526169 group by stage, status;

select  * from gitlab_jobs where pipeline_id = 1526169;

select count(*) from gitlab_jobs
 where pipeline_id = failed_pipeline_id
   and (select stage from gitlab_jobs
        where pipeline_id = failed_pipeline_id and id = failed_job_id)

select stage from gitlab_jobs
 where pipeline_id = failed_pipeline_id and id = failed_job_id;

select  from 1536788

/*
PGPRO-16485, Нерегулярные ошибки регрессионных тестов в CI (например prepared_xacts)

1. Детальный поиск упавших джоб с информацией о «соседях»

Находим каждую упавшую задачу (status = 'failed'), вычисляем,
сколько других задач работало на том же runner_id в этот же отрезок времени,
и возвращает их ID, имена и длительность пересечения в секундах.

-- За три месяца эта сумма составляет: sum(duration_sec) = 24397327.0 === 282 машино дней.


Ваш тест отработал **полностью успешно** на исправлении и упал на коммитах до исправления на первой же итерации
проверил корректность фикса «Avoid torn copy of the control file in base backups».

*/
with job_intervals as (
  select
      id,
      pipeline_id,
      status,
      name,
      stage,
      runner_id,
      duration,
      started_at,
      started_at + (coalesce(duration, 0) * interval '1 second') as finished_at
  from gitlab_jobs
  where started_at is not null
    and runner_id is not null
    and duration > 0
)
select
  f.id as failed_job_id,
  f.pipeline_id as failed_pipeline_id,
  f.name as failed_job_name,
  f.runner_id,
  f.started_at,
  round(f.duration, 1) as duration_sec,
  count(n.id) as concurrent_neighbors_count,
  array_agg(n.id order by n.started_at) as neighbor_job_ids,
  array_agg(n.pipeline_id order by n.started_at) as neighbor_pipeline_ids,
  --array_agg(n.name order by n.started_at) as neighbor_job_names,
  round(
    sum(
      extract(epoch from (
        least(f.finished_at, n.finished_at) - greatest(f.started_at, n.started_at)
      ))
    )::numeric,
    1
  ) as total_overlap_sec
  from job_intervals f
  join job_intervals n
    on f.runner_id = n.runner_id
   and f.id <> n.id
       -- условие пересечения двух временных интервалов:
   and f.started_at < n.finished_at
   and f.finished_at > n.started_at
 where f.status = 'failed'
 group by f.id, f.pipeline_id, f.name, f.runner_id, f.started_at, f.duration
order by f.runner_id, f.started_at desc;

-- sum(duration_sec) = 24397327.0 === 282 машино дней.


-- 13415490,1509658,
-- AMD64 Debian 13 (extra flags), 471,
-- 2026-11-02 08:03:15.695000 +00:00, 2362.9, 8,
-- "{13415037,13415148,13415150,13415429,13415465,13415824,13415849,13416831}"
-- https://git.postgrespro.ru/pgpro-dev/postgrespro/-/jobs/13415490/viewer
-- как раз падение на prepared_xacts в regress, одновременно 9 потоков.
select
  pipeline_id as pipeline,
  id as job,
  status
  name,
  stage,
  duration,
  runner_id as runner,
  started_at
  from gitlab_jobs
 where id in (13415490,13415037,13415148,13415150,13415429,13415465,13415824,13415849,13416831)
 order by started_at desc;


/*

2. Сводная аналитика по раннерам (рейтинг проблемных машин)

Для инфраструктурной команды, соберем статистику,
на каких именно runner_id параллельный запуск чаще всего приводит к падениям.
Сравнивается доля сбоев при одиночном запуске с долей сбоев при параллельной работе.
*/
with job_intervals as (
    select
        id,
        status,
        runner_id,
        started_at,
        started_at + (coalesce(duration, 0) * interval '1 second') as finished_at
    from gitlab_jobs
    where started_at is not null
      and runner_id is not null
      and duration > 0
      and stage = 'Check-world' -- можно убрать или изменить фильтр по стейджу
),
     concurrency_flags as (
         select
             j.id,
             j.runner_id,
             j.status,
             exists (
                 select 1
                 from job_intervals other
                 where other.runner_id = j.runner_id
                   and other.id <> j.id
                   and j.started_at < other.finished_at
                   and j.finished_at > other.started_at
             ) as had_concurrent_job
         from job_intervals j
     )
select
    runner_id,
    count(*) filter (where not had_concurrent_job) as solo_runs,
    round(
            100.0 * count(*) filter (where not had_concurrent_job and status = 'failed')
                / nullif(count(*) filter (where not had_concurrent_job), 0),
            1
    ) as solo_fail_rate_pct,
    count(*) filter (where had_concurrent_job) as concurrent_runs,
    round(
            100.0 * count(*) filter (where had_concurrent_job and status = 'failed')
                / nullif(count(*) filter (where had_concurrent_job), 0),
            1
    ) as concurrent_fail_rate_pct
from concurrency_flags
group by runner_id
having count(*) filter (where had_concurrent_job) > 0
order by concurrent_fail_rate_pct desc nulls last;





Ниже приведена доработанная версия запроса. В ней устранены оба искажения: теперь целевые джобы Check-world проверяются на пересечение с любыми задачами на том же runner_id (независимо от их стейджа), а задачи с длительностью менее 120 секунд исключены, чтобы отсечь мгновенные падения из-за ошибок компиляции в ветках.
sql
WITH all_jobs AS (
    SELECT
        id,
        status,
        stage,
        runner_id,
        duration,
        started_at,
        started_at + (COALESCE(duration, 0) * interval '1 second') AS finished_at
    FROM gitlab_jobs
    WHERE started_at IS NOT NULL
      AND runner_id IS NOT NULL
      AND duration > 0
),
     target_jobs AS (
         -- Берем только интересующий стейдж и отсекаем быстрые падения (< 2 мин)
         SELECT *
         FROM all_jobs
         WHERE stage = 'Check-world'
           AND duration > 120
     ),
     concurrency_flags AS (
         SELECT
             t.id,
             t.runner_id,
             t.status,
             t.duration,
             EXISTS (
                 -- Ищем пересечения со ВСЕМИ джобами на этом раннере (любой стейдж)
                 SELECT 1
                 FROM all_jobs other
                 WHERE other.runner_id = t.runner_id
                   AND other.id <> t.id
                   AND t.started_at < other.finished_at
                   AND t.finished_at > other.started_at
             ) AS had_concurrent_job
         FROM target_jobs t
     )
SELECT
    runner_id,
    -- Одиночные запуски (когда на ВМ больше ничего не крутилось)
    count(*) FILTER (WHERE NOT had_concurrent_job) AS solo_runs,
    round(
            100.0 * count(*) FILTER (WHERE NOT had_concurrent_job AND status = 'failed')
                / NULLIF(count(*) FILTER (WHERE NOT had_concurrent_job), 0),
            1
    ) AS solo_fail_pct,
    round(avg(duration) FILTER (WHERE NOT had_concurrent_job AND status = 'success'), 0) AS solo_avg_sec,

    -- Параллельные запуски (когда на ВМ был хотя бы один сосед)
    count(*) FILTER (WHERE had_concurrent_job) AS concurrent_runs,
    round(
            100.0 * count(*) FILTER (WHERE had_concurrent_job AND status = 'failed')
                / NULLIF(count(*) FILTER (WHERE had_concurrent_job), 0),
            1
    ) AS concurrent_fail_pct,
    round(avg(duration) FILTER (WHERE had_concurrent_job AND status = 'success'), 0) AS concurrent_avg_sec
FROM concurrency_flags
GROUP BY runner_id
HAVING count(*) FILTER (WHERE had_concurrent_job) > 0
ORDER BY concurrent_fail_pct DESC NULLS LAST;





select version();
  CREATE TABLE test_tab (id int);

  -- Участник 1: доводим до PREPARED
  BEGIN TRANSACTION IN GROUP 'g_mixed';
  INSERT INTO test_tab VALUES (1);
  PREPARE TRANSACTION IN GROUP;

  -- Участник 2: оставляем открытым (not_prepared)
  BEGIN TRANSACTION IN GROUP 'g_mixed';
  INSERT INTO test_tab VALUES (2);


-- ================================================================================================

create or replace function test_func_1() returns void as
$$
begin
    perform 1;
end
$$ language plpgsql;

create or replace function test_func_2() returns void as
$$
begin
    perform test_func_1();
end
$$ language plpgsql;

select test_func_2();


-- create extension pgpro_stats_2;
create extension pg_stat_statements;

set pg_stat_statements.track = 'all';
select pg_stat_statements_reset(0, 0, 0) is not null as t;

select test_func_2();

select query, calls from pg_stat_statements order by 1;

SELECT * FROM pg_stat_statements

SELECT count(*) FROM pg_stat_statements WHERE query is null;

