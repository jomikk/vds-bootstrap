
-- 14980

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
-- Create parent partitioned table.
CREATE TABLE orders (
                        order_id bigint,
                        order_date date,
                        customer_id int,
                        order_status int,
                        order_total numeric,
                        CONSTRAINT orders_pk PRIMARY KEY(order_date)
) PARTITION BY RANGE(order_date);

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

-- Create global unique index.
CREATE UNIQUE INDEX orders_gidx ON orders USING gbtree (order_id);

-- Create a child table partitioned by a reference to the global unique index
-- of the parent table
CREATE TABLE order_items (
                             order_id bigint,
                             product_id int,
                             unit_price numeric,
                             quantity int,
                             CONSTRAINT order_items_fk FOREIGN KEY(order_id) REFERENCES orders(order_id)
) PARTITION BY REFERENCE(order_items_fk);

INSERT INTO orders (order_id, customer_id, order_date, order_status, order_total) VALUES
                                                                                      (101, 501, '2026-01-01', 3, 110),
                                                                                      (102, 502, '2026-02-01', 1, 75),
                                                                                      (103, 501, '2026-04-15', 2, 45),
                                                                                      (104, 503, '2026-08-08', 1, 70),
                                                                                      (105, 502, '2026-12-01', 1, 20);

INSERT INTO order_items (order_id, product_id, unit_price, quantity) VALUES
                                                                         (101, 10001, 100, 10),
                                                                         (103, 10001, 110, 3),
                                                                         (102, 10005, 90, 20),
                                                                         (104, 10002, 140, 5),
                                                                         (103, 10002, 1000, 1);

\d+ order_items

-- Suffixes of partition names of table order_items should be the same as
-- partition names of table orders for each order_id.
SELECT tableoid::regclass, * FROM orders ORDER BY order_id;
SELECT tableoid::regclass, * FROM order_items ORDER BY order_id;

-- ERROR: cannot route tuple because exists partition reference to global index
-- from table "order_items"
UPDATE orders SET order_date = '2026-07-15' WHERE order_date = '2026-04-15';
-- No error
UPDATE orders SET order_date = '2026-04-16' WHERE order_date = '2026-04-15';
--
-- Pruning partitions in SELECT-queries.
--
-- Should be no partitions
EXPLAIN (COSTS OFF) SELECT * FROM order_items WHERE order_id = 100 ORDER BY order_id, product_id;
-- Should be no rows
SELECT * FROM order_items WHERE order_id = 100 ORDER BY order_id, product_id;

-- Should be 1 partition "order_items_q2_2026"
EXPLAIN (COSTS OFF) SELECT * FROM order_items WHERE order_id = 103 ORDER BY order_id, product_id;
-- Should be 2 rows
SELECT * FROM order_items WHERE order_id = 103 ORDER BY order_id, product_id;

-- Should be 1 partition "order_items_q3_2026_2"
EXPLAIN (COSTS OFF) SELECT * FROM order_items WHERE order_id = 104 ORDER BY order_id, product_id;
-- Should be 1 row
SELECT * FROM order_items WHERE order_id = 104 ORDER BY order_id, product_id;

-- Should be 2 partitions: "order_items_q1_2026" and "order_items_q3_2026_2"
EXPLAIN (COSTS OFF) SELECT * FROM order_items WHERE order_id = 102 OR order_id = 104 ORDER BY order_id, product_id;
-- Should be 2 rows
SELECT * FROM order_items WHERE order_id = 102 OR order_id = 104 ORDER BY order_id, product_id;

DROP TABLE order_items;
DROP TABLE orders;

-------------------------------------------------
-- Test for composite global index and cascade operations.
--
CREATE TABLE orders (
                        order_id bigint,
                        order_date date,
                        customer_id int,
                        order_status int,
                        order_total numeric,
                        order_ident numeric,
                        CONSTRAINT orders_pk PRIMARY KEY(order_date)
) PARTITION BY RANGE(order_date);

CREATE TABLE q1_2026 PARTITION OF orders FOR VALUES FROM ('2026-01-01') TO ('2026-04-01');
CREATE TABLE q2_2026 PARTITION OF orders FOR VALUES FROM ('2026-04-01') TO ('2026-07-01');
CREATE TABLE q3_2026 (
                         customer_id int,
                         order_id bigint,
                         order_status int,
                         order_ident numeric,
                         order_total numeric,
                         order_date date NOT NULL
) PARTITION BY RANGE(order_date);
CREATE TABLE q3_2026_1 PARTITION OF q3_2026 FOR VALUES FROM ('2026-07-01') TO ('2026-08-01');
CREATE TABLE q3_2026_2 PARTITION OF q3_2026 FOR VALUES FROM ('2026-08-01') TO ('2026-09-01');
CREATE TABLE q3_2026_3 PARTITION OF q3_2026 FOR VALUES FROM ('2026-09-01') TO ('2026-10-01');
ALTER TABLE orders ATTACH PARTITION q3_2026 FOR VALUES FROM ('2026-07-01') TO ('2026-10-01');

CREATE UNIQUE INDEX orders_gidx ON orders USING gbtree (order_id, order_ident);

CREATE TABLE order_items (
                             order_id bigint,
                             product_id int,
                             unit_price numeric,
                             quantity int,
                             order_ident numeric,
                             CONSTRAINT order_items_fk FOREIGN KEY(order_ident, order_id) REFERENCES orders(order_ident, order_id)
                                 ON UPDATE CASCADE ON DELETE CASCADE
) PARTITION BY REFERENCE(order_items_fk);

\d+ order_items

INSERT INTO orders (order_id, customer_id, order_date, order_status, order_total, order_ident) VALUES
                                                                                                   (102, 502, '2026-02-01', 1, 75, 102.102),
                                                                                                   (104, 503, '2026-08-08', 1, 70, 104.104);

INSERT INTO order_items (order_id, product_id, unit_price, quantity, order_ident) VALUES
                                                                                      (102, 10005, 90, 20, 102.102),
                                                                                      (104, 10002, 140, 5, 104.104);

SELECT tableoid::regclass, * FROM orders ORDER BY order_date;
SELECT tableoid::regclass, * FROM order_items ORDER BY order_id, order_ident, product_id;

-- Delete cascade
DELETE FROM orders WHERE order_date = '2026-02-01';

-- Should be 1 tuple
SELECT tableoid::regclass, * FROM orders ORDER BY order_date;
-- Should be 1 tuple
SELECT tableoid::regclass, * FROM order_items ORDER BY order_id, order_ident, product_id;

-- Update cascade
UPDATE orders SET order_ident = order_ident * 10 WHERE order_id = 104 AND order_ident = 104.104;

-- Should be order_ident = 1041.04
SELECT tableoid::regclass, * FROM orders ORDER BY order_date;
-- Should be order_ident = 1041.04
SELECT tableoid::regclass, * FROM order_items ORDER BY order_id, order_ident, product_id;

DROP TABLE order_items;
DROP TABLE orders;



CREATE TABLE p (a int, b int) PARTITION BY RANGE (a);
CREATE TEMP TABLE p1 PARTITION OF p FOR VALUES FROM (0) TO (10);



then without closing that one, in another session repeat the second
command:



alvherre=# CREATE TEMP TABLE p1 PARTITION OF p FOR VALUES FROM (0) TO (10);
