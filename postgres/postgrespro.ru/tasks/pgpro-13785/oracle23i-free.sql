
select 2 from dual;

/*
Oracle8i Database - 8.1.5.0, 1998, появляется секционирование
Oracle Database 11g Release 1- 11.1.0.6, September 2007, появляется секционирование по ссылке.
*/

select -- случайное число, больше или равно 0 и меньше чем 1
       dbms_random.value(),
       -- случайное число, в заданой границе
       dbms_random.value(1,5),
       -- случайное число, как пололожительное так и отрицательное
       dbms_random.normal(),
       -- устаревшая функция, не рекомендуется использовать
       dbms_random.random(),
       -- случайная строка, как с буквами так и с цифрами
       dbms_random.string('x',10),
       -- пример для генерации случайных даты и времени
       trunc(SYSDATE,'yyyy') + dbms_random.value(1,360),
      -- пример для генерации случайных дат
       trunc(SYSDATE,'yyyy') +  cast(dbms_random.value(1,360) as int)
from dual;


select LEVEL AS ID,
       dbms_random.String('X', 20) AS NAME
FROM dual connect by LEVEL < 5;


-- =====================================================================================================================
-- case by two-dimension the PARTITION BY RANGE

drop table orders2;

-- Different order of columns in table/partition key for orders table and orders_3 partition.
CREATE TABLE orders2 (
                         extra        int,
                         customer_id  number,
                         order_date   date--,
                         CONSTRAINT orders2_pk PRIMARY KEY(order_date, extra)
) PARTITION BY RANGE(order_date, extra)
(
    PARTITION part_11_orders2 VALUES LESS THAN (TO_DATE('2026-02-01', 'YYYY-MM-DD'),100),
    PARTITION part_12_orders2 VALUES LESS THAN (TO_DATE('2026-02-01', 'YYYY-MM-DD'),200),
    PARTITION part_21_orders2 VALUES LESS THAN (TO_DATE('2026-04-01', 'YYYY-MM-DD'),100),
    PARTITION part_22_orders2 VALUES LESS THAN (TO_DATE('2026-04-01', 'YYYY-MM-DD'),200)
);
--> completed in 15 ms


insert into orders2 values (35,11,TO_DATE('2026-01-25', 'YYYY-MM-DD'));
-- > 1 row affected in 14 ms


insert into orders2 values (150,11,TO_DATE('2026-01-25', 'YYYY-MM-DD'));
-- > 1 row affected in 14 ms

insert into orders2 values (25,11,TO_DATE('2026-03-25', 'YYYY-MM-DD'));
--> 1 row affected in 13 ms

insert into orders2 values (150,11,TO_DATE('2026-03-25', 'YYYY-MM-DD'));
--> 1 row affected in 13 ms

insert into orders2 values (150,11,TO_DATE('2026-06-25', 'YYYY-MM-DD'));
--> ORA-14400: no partition found in table SYS.ORDERS2 for inserted partition key ["2026-06-25T00:00:00",150]

insert into orders2 values (1050,11,TO_DATE('2026-03-25', 'YYYY-MM-DD'));
--> 1 row affected in 13 ms

insert into orders2 values (-1050,11,TO_DATE('2026-03-25', 'YYYY-MM-DD'));
--> 1 row affected in 13 ms


select * from orders2 partition (part_11_orders2);
--> INSERT INTO SYS.ORDERS2 (EXTRA, CUSTOMER_ID, ORDER_DATE) VALUES (35, 11, DATE '2026-01-25');
--> INSERT INTO SYS.ORDERS2 (EXTRA, CUSTOMER_ID, ORDER_DATE) VALUES (150, 11, DATE '2026-01-25');


select * from orders2 partition (part_12_orders2);
--> null

select * from orders2 partition (part_21_orders2);
--> INSERT INTO SYS.ORDERS2 (EXTRA, CUSTOMER_ID, ORDER_DATE) VALUES (25, 11, DATE '2026-03-25');
--> INSERT INTO SYS.ORDERS2 (EXTRA, CUSTOMER_ID, ORDER_DATE) VALUES (150, 11, DATE '2026-03-25');


select * from orders2 partition (part_22_orders2);
--> null

-- Получается создаем партицию по первому ключу?!
--  Объяснение в документации по слову list_values_clause, page 15-108, Oracle Database SQL Language Reference, 21c
-- F31301-19 Copyright © 1996, 2025, Oracle and/or its affiliates.
-- Link: https://docs.oracle.com/en/database/oracle/oracle-database/21/sqlrf/

-- =====================================================================================================================

drop table if exists parents;

create table parents
(
    parent number,
    parent_date date,
    parent_info varchar(64),
    constraint parents_pk primary key (parent)
) partition by range(parent_date)
(
    partition parents_part_1 values less than (to_date('2026-01-01', 'YYYY-MM-DD')),
    partition parents_part_2 values less than (to_date('2026-04-01', 'YYYY-MM-DD')),
    partition parents_part_3 values less than (to_date('2026-07-01', 'YYYY-MM-DD')),
    partition parents_part_4 values less than (to_date('2026-10-01', 'YYYY-MM-DD')),
    partition parents_part_5 values less than (maxvalue)
);

insert into parents(parent, parent_date, parent_info)
     select level, trunc(SYSDATE,'yyyy') +  cast(dbms_random.value(1,360) as int), dbms_random.string('X', 64)
       from dual connect by level < 500;

select * from parents where parent = 27;
/*
-----------------------------------------------------------------------------------------------------------------
| Id  | Operation                          | Name       | Rows  | Bytes | Cost (%CPU)| Time     | Pstart| Pstop |
-----------------------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT                   |            |     1 |    56 |     2   (0)| 00:00:01 |       |       |
|   1 |  TABLE ACCESS BY GLOBAL INDEX ROWID| PARENTS    |     1 |    56 |     2   (0)| 00:00:01 | ROWID | ROWID |
|*  2 |   INDEX UNIQUE SCAN                | PARENTS_PK |     1 |       |     1   (0)| 00:00:01 |       |       |
-----------------------------------------------------------------------------------------------------------------
*/

select * from parents where parent_date = to_date('2025-08-29', 'YYYY-MM-DD');
/*
--------------------------------------------------------------------------------------------------
| Id  | Operation              | Name    | Rows  | Bytes | Cost (%CPU)| Time     | Pstart| Pstop |
--------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT       |         |     3 |   168 |     4   (0)| 00:00:01 |       |       |
|   1 |  PARTITION RANGE SINGLE|         |     3 |   168 |     4   (0)| 00:00:01 |     1 |     1 |
|*  2 |   TABLE ACCESS FULL    | PARENTS |     3 |   168 |     4   (0)| 00:00:01 |     1 |     1 |
--------------------------------------------------------------------------------------------------
*/

drop table if exists children;

create table children
(
    child number generated always as identity,
    parent number not null,
    child_info varchar(64),
    constraint children_pk primary key (child),
    constraint children_fk foreign key (parent) references parents(parent)
) partition by reference(children_fk);

insert into children(parent, child_info)
     select parent, dbms_random.string('X', 64)
       from parents connect by level < 3;


select * from parents p inner join children c on p.parent = c.parent where p.parent = 27;
/*
------------------------------------------------------------------------------------------------------------------
| Id  | Operation                           | Name       | Rows  | Bytes | Cost (%CPU)| Time     | Pstart| Pstop |
------------------------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT                    |            |   368 | 42688 |   740   (1)| 00:00:01 |       |       |
|   1 |  NESTED LOOPS                       |            |   368 | 42688 |   740   (1)| 00:00:01 |       |       |
|   2 |   TABLE ACCESS BY GLOBAL INDEX ROWID| PARENTS    |     1 |    56 |     2   (0)| 00:00:01 | ROWID | ROWID |
|*  3 |    INDEX UNIQUE SCAN                | PARENTS_PK |     1 |       |     1   (0)| 00:00:01 |       |       |
|   4 |   PARTITION REFERENCE SINGLE        |            |   368 | 22080 |   738   (1)| 00:00:01 |   KEY |   KEY |
|*  5 |    TABLE ACCESS FULL                | CHILDREN   |   368 | 22080 |   738   (1)| 00:00:01 |   KEY |   KEY |
------------------------------------------------------------------------------------------------------------------
*/





select * from parents partition (parents_part_3);

/*
TABLE ACCESS BY GLOBAL INDEX ROWID — это операция в планах выполнения базы данных Oracle,
при которой строки извлекаются из таблицы с использованием идентификаторов ROWID, полученных из нелокально секционированного индекса.

Пояснение:ROWID:
ROWID — это псевдостолбец в Oracle, который уникально идентифицирует строку в таблице,
указывая её физическое расположение. Он обеспечивает самый быстрый способ доступа к определённой строке.

GLOBAL INDEX:
В секционированной таблице глобальный индекс — это индекс, секционированный не по той же схеме, что и таблица. Он может охватывать несколько секций базовой таблицы.

TABLE ACCESS BY GLOBAL INDEX ROWID:
Когда запрос использует глобальный индекс для поиска данных в секционированной таблице,
база данных сначала обращается к глобальному индексу, чтобы найти соответствующие идентификаторы ROWID.
Затем она использует эти идентификаторы ROWID для прямого доступа к соответствующим строкам таблицы, возможно, в разных секциях.

Значимость:
Этот путь доступа обычно используется, когда запрос выигрывает от использования индекса,
который не секционирован локально вместе с таблицей,
что позволяет эффективно извлекать данные на основе значений индекса,
даже если данные находятся в разных физических секциях.
*/



