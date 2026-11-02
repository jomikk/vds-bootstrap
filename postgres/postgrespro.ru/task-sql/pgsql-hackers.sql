

-- hackers 0001


-- ---------------------------------------------------------------------------------------------------------------------
-- set search_path = public;

drop
    type if exists grid cascade;
create
    type grid as (x int, y int);

drop
    function if exists grid_lt cascade;
create or replace
    function grid_lt(g1 grid, g2 grid)
    returns boolean
    language plpgsql
    immutable
as $$
begin
    raise notice 'INFO : Apply cast function grid_lt(g1 grid, g2 grid) for operator <';
    return g1.x < g2.x and g1.y < g2.y;
end;
$$;

drop operator if exists < (grid, grid);
create
    operator < (leftarg = grid, rightarg = grid, procedure = grid_lt);

select row(2, 3)::grid < row(4, 5)::grid;  -- true
select row(13, 3)::grid < row(4, 5)::grid;  -- false

-- ---------------------------------------------------------------------------------------------------------------------

create or replace
    function row_lt(r1 anyelement, r2 anyelement)
    returns boolean
    language plpgsql
    immutable
as $$
declare
    comp boolean;
    result boolean;
    attname text;
begin
    raise info 'INFO : Apply cast function row_lt(r1 anyelement, r2 anyelement) for operator <' ;

    -- Check if the rows have the same type
    if pg_typeof(r1) != pg_typeof(r2) then
        raise exception 'ERROR : Cannot compare rows of different types';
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
$$;

drop operator < (anyelement, anyelement) cascade;

create operator < (leftarg = anyelement, rightarg = anyelement, procedure = row_lt);

select row_lt(row(2, 3)::grid, row(4, 5)::grid);

select row(2, 3)::grid < row(4, 5)::grid;

drop
    type if exists p cascade;
create
    type p as (x int, y int);


select row(2, 3)::p < row(4, 5)::p;
-- [42725] ERROR: operator is not unique: p < p
--   Detail: Could not choose a best candidate operator.
--   Hint: You might need to add explicit type casts.
-- PostgreSQL имеет встроенный оператор < для любых составных типов (record, row types),
-- который сравнивает их лексикографически. Когда вы создаёте полиморфный оператор с anyelement,
-- возникает неоднозначность: система не знает,
-- какой из двух операторов выбрать — встроенный для record или ваш для anyelement.
-- Если определить оператор <<< а не < все работает.

-- ? select row(2, 3)::grid < row(4, 5)::grid;

-- ---------------------------------------------------------------------------------------------------------------------
-- ---------------------------------------------------------------------------------------------------------------------

-- По замечанию Девида, да подход работает в случае применения кастомизированного B-tree

select * from pg_available_extension_versions where name like 'partition%';

select * from pg_extension where extname like 'partition%';

drop
    extension if exists partition_custom_compare cascade;

drop
    extension if exists partition_key_as_fraction cascade;
create
    extension if not exists partition_key_as_fraction;


select fraction_eq((1,3)::fraction,(2,6)::fraction);

select (1,3)::fraction = (2,6)::fraction;

select 'True'
 where (1,3)::fraction = (2,6)::fraction;


select (1,3)::fraction < (3,6)::fraction;


drop
    table if exists axis cascade;

create
    table axis (
        id serial,
        key fraction,
        label text
    ) partition by range (key fraction_ops);


-- Создаем несколько секций
create table segment_1 partition of axis for values from ((0,1)::fraction) to ((1,3)::fraction);
create table segment_2 partition of axis for values from ((2,5)::fraction) to ((4,5)::fraction);
create table segment_3 partition of axis for values from ((15,45)::fraction) to ((2,5)::fraction);

insert into axis(key,label) select (1,5)::fraction, '1/5';
insert into axis(key,label) select (1,2)::fraction, '1/2';
insert into axis(key,label) select (1,3)::fraction, '1/3';

insert into axis(key,label) select (7,5)::fraction, '1/5';

select * from segment_1;

select * from segment_2;

select * from segment_3;




-- ---------------------------------------------------------------------------------------------------------------------

drop
    type if exists partkey cascade;
create
    type partkey as (x bigint, y bigint);


drop table if exists g2D cascade;

create table g2D(a partkey) partition by range (a);

drop
    function if exists g2D_lt cascade;
create or replace
    function g2D_lt(g1 grid, g2 grid)
    returns boolean
    language plpgsql
    immutable
as $$
begin
    raise notice 'INFO : Apply cast function g2D_lt(g1 grid, g2 grid) for operator <';
    return g1.x < g2.x and g1.y < g2.y;
end;
$$;

drop operator if exists < (partkey, partkey);
create
    operator < (leftarg = grid, rightarg = grid, procedure = g2D_lt);

-- Ok
create table g2D_part1 partition of g2D for values from ((1,3)::partkey) to ((7,11)::partkey);
create table g2D_part2 partition of g2D for values from ((7,11)::partkey) to ((13,15)::partkey);
create table g2D_part3 partition of g2D for values from ((13,15)::partkey) to ((15,17)::partkey);
create table g2D_part4 partition of g2D for values from ((15,17)::partkey) to ((19,21)::partkey);


-- Err
create table g2D_part5 partition of grid2 for values from ((5,15)::partkey) to ((13,17)::partkey);
-- [42P16] ERROR: FROM must specify exactly one value per partitioning column

-- ---------------------------------------------------------------------------------------------------------------------
-- ---------------------------------------------------------------------------------------------------------------------

drop
    extension if exists partition_custom_compare cascade ;
create
    extension if not exists partition_custom_compare;

-- проверяем работу функции сравнения напрямую

select (1,3,4,6)::mdpkey <= (1,3,4,6)::mdpkey;


select 'sdf' where (1,3,4,6)::mdpkey <= (1,3,4,6)::mdpkey;


select mdpkey_eq((1,3,4,6)::mdpkey,(1,3,4,6)::mdpkey);

-- Ожидается < 0 (1 < 3 и 4 < 6)
select part_key_2_cmp(row(1, 4)::part_key_2, row(3, 6)::part_key_2) as cmp_1;
-- Ожидается = 0
select part_key_2_cmp(row(1, 3)::part_key_2, row(1, 3)::part_key_2) as cmp_2;
-- Ожидается > 0
select part_key_2_cmp(row(13, 6)::part_key_2, row(1, 10)::part_key_2) as cmp_3;

-- Проверяем операторы
select row(1, 4)::part_key_2 < row(3, 6)::part_key_2 as lt;
select row(13, 6)::part_key_2 > row(1, 10)::part_key_2 as gt;

drop table if exists test_part cascade;

-- Пробуем создать секционированную таблицу
create table test_part (
                           id serial,
                           key mdpkey,
                           data text
) partition by range (key mdpkey_ops);

-- Создаем несколько секций
create table test_part_p1 partition of test_part for values from ((10,3,7,11)::mdpkey) to ((1,3,7,11)::mdpkey);


create table test_part_p1 partition of test_part for values from ((1,3,7,11)::mdpkey) to ((1,3,7,11)::mdpkey);
create table test_part_p2 partition of test_part for values from ((7,11,13,15)::mdpkey) to (row(8,11,13,15)::mdpkey);
create table test_part_p3 partition of test_part for values from ((13,15,15,17)::mdpkey) to ((14,15,15,17)::mdpkey);
create table test_part_p4 partition of test_part for values from ((15,17,19,21)::mdpkey) to ((16,17,19,21)::mdpkey);

create table test_part_p5 partition of test_part for values from ((5,15,13,17)::mdpkey) to ((6,15,13,17)::mdpkey); -- ошибка на старом алгоритме, но диапазон подходящий
create table test_part_p8 partition of test_part for values from ((9,2,19,7)::mdpkey) to ((10,2,19,7)::mdpkey); -- ошибка на старом алгоритме, но диапазон подходящий
create table test_part_p9 partition of test_part for values from (row(8, 7)::mdpkey) to (row(12, 10)::mdpkey); -- ошибка на старом алгоритме, но диапазон подходящий

create table test_part_p6 partition of test_part for values from ((6,10,13,17)::mdpkey) to ((7,10,13,17)::mdpkey); -- ошибка должна быть на g2_part1
create table test_part_p7 partition of test_part for values from (row(8,12)::mdpkey) to (row(13,17)::mdpkey); -- ошибка должна быть на g2_part2


insert into test_part(key, data) values (row(3, 6)::part_key_2, 'middle');
select * from test_part_p1;

insert into test_part(key, data) values (row(15, 5)::part_key_2, 'boundary');
select * from test_part_p8;
select * from test_part_p4;


select * from test_part order by key;

-- Очистка
drop table test_part cascade;
drop extension partition_custom_compare;

select row(1,4)::part_key_2;
select (1,4)::part_key_2;

select * from pg_proc where pg_proc.proname = 'mdpkey_eq';
-- ---------------------------------------------------------------------------------------------------------------------
-- ---------------------------------------------------------------------------------------------------------------------




-- partsupfunc — это функции сравнения типов данных (например, btint4cmp для int4), а не пользовательские операторы.
-- ~/Documents/PostgreSQL partition comparison logic is fixed - DeepSeek.pdf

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




select * from pg_amproc;







create table g2_part8 partition of grid2 for values from (9, 2) to (19, 7); -- ошибка на старом алгоритме, но диапазон подходящий
create table g2_part9 partition of grid2 for values from (8, 7) to (12, 10); -- ошибка на старом алгоритме, но диапазон подходящий


select row(2, 3)::partkey < row(4, 5)::partkey;  -- true
select row(13, 3)::partkey < row(4, 5)::partkey;  -- false


-- create table grid_template of grid;
--
-- insert into grid_template select 1,1;
--
-- select * from grid_template;
--
-- create table grid_inherits () inherits (grid_template);
--
-- insert into grid_inherits select 2,1;
--
-- select * from grid_inherits;