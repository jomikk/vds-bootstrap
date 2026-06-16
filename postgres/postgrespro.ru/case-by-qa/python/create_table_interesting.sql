-- ============================================================
-- DDL GENERATOR: CREATE TABLE с атрибутом a int
-- ============================================================
-- Описание: все варианты CREATE TABLE с одним атрибутом
-- Схема: CREATE [ [ GLOBAL | LOCAL ] { TEMPORARY | TEMP } | UNLOGGED | CONSTANT ]
--        TABLE [ IF NOT EXISTS ] table_name (
--            a int [ STORAGE { PLAIN | EXTERNAL | EXTENDED | MAIN | DEFAULT } ]
--            [ DEFAULT default_expr ]
--            [ { NOT NULL | NULL | UNIQUE | PRIMARY KEY | CHECK } ]
--        )
--        [ WITH ( storage_parameter = value [, ... ] ) | WITH OIDS | WITHOUT OIDS ]
--        [ ON COMMIT { PRESERVE ROWS | DELETE ROWS | DROP } ]
--        [ TABLESPACE tablespace_name ];
-- ============================================================

-- Интересные варианты CREATE TABLE
-- Таблица отчет: 24
-- ============================================================

create table report (stmt text, is_valid bool);

create or replace function is_valid(create_sql text, insert_sql text)
                       returns boolean as $$
                   begin
                       -- пытаемся выполнить explain
                       execute create_sql;
                       execute insert_sql;
                       execute 'insert into report select ''' || create_sql || ' '', true';                      
                       return true;
                   exception
                       when others then
                           execute 'insert into report select ''' || create_sql || ' ' || insert_sql || ' '', false';
                           return false;
                   end;
                   $$ language plpgsql;-- Всего вариантов: 24
-- ============================================================

select is_valid('CREATE TABLE p_1 (a int);', 'INSERT INTO p_1 (a) VALUES (0);');

select is_valid('CREATE TABLE p_2 (a int NOT NULL);', 'INSERT INTO p_2 (a) VALUES (42);');

select is_valid('CREATE TABLE p_3 (a int UNIQUE);', 'INSERT INTO p_3 (a) VALUES (1);');

select is_valid('CREATE TABLE p_4 (a int PRIMARY KEY);', 'INSERT INTO p_4 (a) VALUES (10);');

select is_valid('CREATE TABLE p_5 (a int DEFAULT 0);', 'INSERT INTO p_5 (a) VALUES (5);');

select is_valid('CREATE TABLE p_6 (a int STORAGE PLAIN);', 'INSERT INTO p_6 (a) VALUES (100);');

select is_valid('CREATE TABLE p_7 (a int STORAGE EXTERNAL);', 'INSERT INTO p_7 (a) VALUES (7);');

select is_valid('CREATE TABLE p_8 (a int NOT NULL UNIQUE);', 'INSERT INTO p_8 (a) VALUES (42);');

select is_valid('CREATE TABLE p_9 (a int CHECK (a > 0));', 'INSERT INTO p_9 (a) VALUES (50);');

select is_valid('CREATE TEMP TABLE p_10 (a int);', 'INSERT INTO p_10 (a) VALUES (42);');

select is_valid('CREATE TEMPORARY TABLE p_11 (a int);', 'INSERT INTO p_11 (a) VALUES (1);');

select is_valid('CREATE UNLOGGED TABLE p_12 (a int);', 'INSERT INTO p_12 (a) VALUES (99);');

select is_valid('CREATE UNLOGGED TEMP TABLE p_13 (a int);', 'INSERT INTO p_13 (a) VALUES (77);');

select is_valid('CREATE TABLE IF NOT EXISTS p_14 (a int);', 'INSERT INTO p_14 (a) VALUES (0);');

select is_valid('CREATE TABLE p_15 (a int) WITH (fillfactor=70);', 'INSERT INTO p_15 (a) VALUES (15);');

select is_valid('CREATE TABLE p_16 (a int) TABLESPACE pg_default;', 'INSERT INTO p_16 (a) VALUES (8);');

select is_valid('CREATE TEMP TABLE p_17 (a int) ON COMMIT PRESERVE ROWS;', 'INSERT INTO p_17 (a) VALUES (77);');

select is_valid('CREATE TEMP TABLE p_18 (a int) ON COMMIT DELETE ROWS;', 'INSERT INTO p_18 (a) VALUES (88);');

select is_valid('CREATE TEMP TABLE p_19 (a int) ON COMMIT DROP;', 'INSERT INTO p_19 (a) VALUES (55);');

select is_valid('CREATE UNLOGGED TABLE p_20 (a int NOT NULL) WITH (fillfactor=80);', 'INSERT INTO p_20 (a) VALUES (3);');

select is_valid('CREATE TEMP TABLE IF NOT EXISTS p_21 (a int UNIQUE);', 'INSERT INTO p_21 (a) VALUES (13);');

select is_valid('CREATE TABLE p_22 (a int DEFAULT 1 NOT NULL) TABLESPACE pg_default;', 'INSERT INTO p_22 (a) VALUES (6);');

select is_valid('CREATE TABLE p_23 (a int STORAGE EXTENDED DEFAULT 0);', 'INSERT INTO p_23 (a) VALUES (22);');

select is_valid('CREATE TABLE p_24 (a int UNIQUE NOT NULL) WITH (autovacuum_enabled=false);', 'INSERT INTO p_24 (a) VALUES (33);');

