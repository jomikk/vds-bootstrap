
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
    order_gid     bigint,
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
create unique index orders_gidx on orders using gbtree (order_gid);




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




