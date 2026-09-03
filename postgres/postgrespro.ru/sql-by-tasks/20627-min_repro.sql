-- Подготовка:  mkdir -p /tmp/postgres/test_tmp && chmod 700 /tmp/postgres/test_tmp
--              /opt/pgpro/ent-16/bin/createdb mre
-- Запуск:      /opt/pgpro/ent-16/bin/psql -d mre -f min_repro.sql

\set on_error_stop on

drop table if exists test;
drop procedure if exists test_auto(varchar, int);
drop tablespace if exists test_tmp;

create tablespace test_tmp location '/tmp/postgres/test_tmp';
select oid as real_oid from pg_tablespace where spcname = 'test_tmp';

alter database postgres set temp_tablespaces = 'test_tmp';
\connect -
show temp_tablespaces;

set maintenance_work_mem = '1242mb';
set max_parallel_maintenance_workers = 4;
set min_parallel_table_scan_size = 0;
set log_temp_files = 0;

create table test (id bigint, grp int, pad text);
insert into test select g, g % 1000, repeat('x', 50)
from generate_series(1, 300000) g;
alter table test set (parallel_workers = 4);
analyze test;

create procedure test_auto(in v_sql varchar, in p_iter int)
language plpgsql as $$
declare err_code text; msg_text text;
begin autonomous
    execute v_sql;
    raise notice 'iter=% ok', p_iter;
exception when others then
    get stacked diagnostics err_code = returned_sqlstate, msg_text = message_text;
    raise notice 'iter=% % : %', p_iter, err_code, msg_text;
end $$;

\set on_error_stop off
do $$
declare v_sql varchar(1000);
begin
    for i in 1..1500 loop
        v_sql := format('create index if not exists test_%s_idx on test(pad, id, grp)', i);
        call test_auto(v_sql, i);
        v_sql := format('drop index if exists test_%s_idx', i);
        call test_auto(v_sql, -i);
    end loop;
end $$;