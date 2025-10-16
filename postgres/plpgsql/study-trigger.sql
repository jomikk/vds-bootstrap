select * from pg_class where relname = 'pg_proc';

select *
  from pg_attribute
 where attrelid = 1255   -- pg_class.oid
 order by attnum;

select *
  from pg_type
 where oid = 26  -- pg_attribute.attrelid
;


select proname, oid, proargnames,proargtypes, prosrc, pg_catalog.pg_get_functiondef(oid)
--select pg_catalog.pg_get_functiondef(oid)
  from pg_proc
 where proname = lower('getid');

create table if not exists log_pg_proc(id serial, date timestamp(3) not null default current_timestamp, oid oid, proname name, action text);

create or replace
         function check_changes_pg_proc()
          returns trigger
as $$
begin
  if TG_OP = 'DELETE'
  then
    insert into log_pg_proc
                (oid,     proname,     action)
         values (old.oid, old.proname, TG_OP);
  else
    insert into log_pg_proc
                (oid,     proname,     action)
         values (new.oid, new.proname, TG_OP);
  end if;

  return new;
end
$$ language 'plpgsql';

drop trigger if exists tr_pg_proc on pg_proc;

-- Nope, sorry. You can't add triggers on system catalogs.
-- [42501] ERROR: permission denied: "pg_proc" is a system catalog
create or replace
          trigger tr_pg_proc
            after insert or update or delete
               on pg_proc
              for each row
          execute function check_changes_pg_proc();

select * from log_pg_proc;
-- For now you've got
-- log_statement='ddl';
-- which can be set by user, db, or for the whole cluster in postgresql.conf.

select setting, current_setting(setting) value
  from (
         values
           ('log_destination'),
           ('logging_collector'),
           ('log_directory'),
           ('log_filename'),
           ('log_min_messages'),
           ('log_min_duration_statement'),
           ('log_line_prefix'),
           ('log_statement')
       ) as t(setting)
;

select set_config('log_statement', 'ddl', false);

select pg_backend_pid(), pg_current_logfile();

drop table if exists upload;
create unlogged table if not exists upload (item serial, line text);

delete from upload;

-- number is /pg_backend_pid()/p
copy upload(line) from program 'sed -n ''/4190305/p'' /var/qdb/logs/postgresql-24.log' with (format text, delimiter E'\07'); -- ok: \10

--copy upload(line) from program 'cat /proc/meminfo' with (format text, delimiter E'\07');

select * from upload;
-- 2025-06-24 14:05:53.224 MSK 4190305 dca@ftestdbiz01 from 10.7.200.22 [vxid:137/79887 txid:0] [Honest beaver by name - C:UsersSmirnov-VyaRo]
-- [CREATE FUNCTION] LOG:  execute <unnamed>: create or replace














