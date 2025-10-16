
-- ====================================================================================================================
-- Особенность p-таблиц в Q.Database


-- ====================================================================================================================
drop view  if exists test_v_class;
drop view  if exists test_v_stat;
-- ====================================================================================================================
drop table if exists  p_test_0123456789;
drop table if exists ap_test_0123456789;
-- ====================================================================================================================
--create unlogged table  p_test_0123456789 (spid dsspid, linkid dsidentifier) with (autovacuum_vacuum_scale_factor = 0, autovacuum_vacuum_threshold = 200);
--create unlogged table ap_test_0123456789 (spid dsspid, linkid dsidentifier) with (autovacuum_vacuum_scale_factor = 0, autovacuum_vacuum_threshold = 200);

create table  p_test_0123456789 (spid dsspid, linkid dsidentifier) with (autovacuum_vacuum_scale_factor = 0, autovacuum_vacuum_threshold = 200);
create table ap_test_0123456789 (spid dsspid, linkid dsidentifier) with (autovacuum_vacuum_scale_factor = 0, autovacuum_vacuum_threshold = 200);

-- ====================================================================================================================
create or replace 
  view test_v_class as
select  ' p_test_0123456789' as table,
        (select count(1) from p_test_0123456789),
        reltuples, relpages, relallvisible from pg_class where relname = 'p_test_0123456789'        
union
select  'ap_test_0123456789' as table,
        (select count(1) from ap_test_0123456789),
        reltuples, relpages, relallvisible from pg_class where relname = 'ap_test_0123456789'
;
-- ====================================================================================================================
create or replace
  view test_v_stat as
select relname,
       last_analyze,
       last_vacuum,
       last_autovacuum,
       last_autoanalyze
  from pg_stat_user_tables 
 where relname in ('p_test_0123456789','ap_test_0123456789')
;
-- ====================================================================================================================


select * from test_v_class;
select * from test_v_stat;
-- --------------------------------------------------------------------------------------------------------------------

insert into  p_test_0123456789 (spid,linkid) select pg_backend_pid(), value from generate_series(1,2000) as t(value);
insert into ap_test_0123456789 (spid,linkid) select pg_backend_pid(), value from generate_series(1,2000) as t(value);

select * from test_v_class;
select * from test_v_stat;
-- --------------------------------------------------------------------------------------------------------------------

analyse  p_test_0123456789;
analyse ap_test_0123456789;

analyse verbose  p_test_0123456789;
analyse verbose ap_test_0123456789;

select * from test_v_class;
select * from test_v_stat;
-- --------------------------------------------------------------------------------------------------------------------

vacuum  p_test_0123456789;
vacuum ap_test_0123456789;

vacuum verbose  p_test_0123456789;
vacuum verbose ap_test_0123456789;


select * from test_v_class;
select * from test_v_stat;
-- --------------------------------------------------------------------------------------------------------------------

/*
В postgres от Q.Database на уровне исходного кода изменено поведение журналируемых и нежурналируемых таблиц с именами начинающихся на p (пэ латинское)
т.е. так называемых п-таблиц. Для таких таблиц не определяется статистика после insrt/update/delete ни в автоматическом, ни в ручном режиме т.е. команда:

=> analyse  p<ОстальнаяЧастьИмени>;

не приведет к изменению значений полей reltuples, relpages, relallvisible в таблице pg_class на которые опирается оптимизатор планировщика
при поиске оптимального плана выполнения запроса.

Эти значения задаются вручную и для таблиц, и для индексов через процедуру:

CREATE OR REPLACE PROCEDURE public.ptable_setrows_coef(table_name TEXT, rows_coef int)
LANGUAGE plpgsql
AS $$
DECLARE
  var_qtext TEXT;
  var_cursor_objlist refcursor := 'var_cursor_objlist';
BEGIN
       OPEN var_cursor_objlist FOR
       SELECT 'UPDATE pg_catalog.pg_class SET relpages = 1, reltuples = ' || power(rows_coef, ix.indnkeyatts - 1) || ' WHERE oid = ' || i.oid || ';'
         FROM pg_catalog.pg_class t
              INNER JOIN pg_namespace ns on ns.oid = t.relnamespace
              INNER JOIN pg_index ix ON ix.indrelid = t.oid
              INNER JOIN pg_class i ON i.oid = ix.indexrelid
       WHERE 1=1
          AND ( ns.nspname = 'public' OR ns.nspname LIKE 'pg\_temp%' ESCAPE '\' )
          AND t.relkind = 'r'
          AND i.relkind = 'i'
          AND t.relname LIKE lower(table_name)
          AND pg_table_is_visible(t.oid)
       UNION
       SELECT 'UPDATE pg_catalog.pg_class SET relpages = 1, reltuples = ' || COALESCE(power(rows_coef, (SELECT max(ix.indnkeyatts) FROM pg_index ix WHERE ix.indrelid = t.oid )), 1) || ' WHERE oid = ' || t.oid || ';'
        FROM pg_catalog.pg_class t
              INNER JOIN pg_namespace ns on ns.oid = t.relnamespace
       WHERE 1=1
          AND ( ns.nspname = 'public' OR ns.nspname LIKE 'pg\_temp%' ESCAPE '\' )
          AND t.relkind = 'r'
          AND t.relname LIKE lower(table_name)
          AND pg_table_is_visible(t.oid);
       WHILE (1 = 1) LOOP
             FETCH var_cursor_objlist INTO var_qtext;
             IF NOT FOUND THEN
                    EXIT;
             END IF;
             --RAISE NOTICE '%', var_qtext;
             EXECUTE var_qtext;
       END LOOP;
       CLOSE var_cursor_objlist;
END $$;

и например значение статистики по индексам (количество условных записей индекса) зависит от количества полей в индексе.

В случае, если хинт не указан или библиотека отвечающая за обработку хинтов не загружена,
оптимизатор, выбирает подходящий индекс в плане по значениям полей reltuples, relpages, relallvisible таблицы pg_class
взятых с некоторым коэффициентом, выбирая тот индекс, где непрерывное количество полей больше (чем больше полей, тем меньше строк на выборку).

Соответственно при тестировании запросов на производительность в песочницах этот факт нужно учитывать.

https://conf.diasoft.ru/pages/viewpage.action?pageId=366748754

 
*/
call ptable_setrows_coef('p_test_0123456789', 2);

-- ====================================================================================================================
-- ====================================================================================================================







































