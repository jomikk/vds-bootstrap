-- =====================================================================================================================
   -- 1. Settings and load module for processing logger's.
-- =====================================================================================================================
select version();

-- 19.8. Error Reporting and Logging
-- https://www.postgresql.org/docs/17/runtime-config-logging.html

-- 9.28.1. Configuration Settings Functions
-- https://www.postgresql.org/docs/17/functions-admin.html

-- Показать абсолютный путь к текущему файлу журнала ПГ.
select pg_current_logfile();


-- Returns the current value of the setting.
-- REPORTING AND LOGGING
select setting, current_setting(setting) value
  from (
         values
           ('log_destination'),
           ('logging_collector'),
           ('log_directory'),
           ('log_filename'),
           ('log_min_messages'),
           ('log_min_duration_statement'),
           ('log_line_prefix')
       ) as t(setting)
;

-- CLIENT CONNECTION DEFAULTS
select setting, current_setting(setting) value
  from (
         values
           ('shared_preload_libraries'),
           ('session_preload_libraries')
       ) as t(setting)
  where current_setting(setting) like '%auto_explain%'
;

-- auto_explain
select setting, current_setting(setting) value
  from (
         values
           ('auto_explain.log_min_duration'),
           ('auto_explain.log_analyze'),
           ('auto_explain.log_buffers'),
           ('auto_explain.log_wal'),
           ('auto_explain.log_timing'),
           ('auto_explain.log_verbose'),
           ('auto_explain.log_nested_statements')
       ) as t(setting)
where exists (select 1
               from (
                     values
                       ('shared_preload_libraries'),
                       ('session_preload_libraries')
                    ) as tt(setting)
              where current_setting(tt.setting) like '%auto_explain%')
;


select  current_setting('reserved_connections');

select set_config('work_mem', '64', false);

select set_config('log_rotation_age', '2d', false);
-- [55P02] ERROR: parameter "log_rotation_age" cannot be changed now

select set_config('max_connections', '102', false);
-- [55P02] ERROR: parameter "max_connections" cannot be changed without restarting the server

select set_config('enable_hashjoin', 'on', false);


select set_config('auto_explain.log_min_duration', '5000', false);

-- Прокручивает журнал сообщений сервера т.е. Указывает менеджеру журнала немедленно переключится на новый файл.
select pg_rotate_logfile();

Load 'auto_explain';

select current_setting('auto_explain.log_min_duration');


-- =====================================================================================================================
   -- 1. Creation of the database objects for processing logger's.
-- =====================================================================================================================
drop table if exists log_temp;
create temporary table if not exists log_temp(item serial, line text);

drop table if exists log_raw;
create unlogged table if not exists log_raw(item serial, line text);
-- =====================================================================================================================
-- Must be executed if the function signature has changed
drop function if exists uploader;

create or replace function uploader(file text) returns int as
$$
begin
  execute format('copy log_raw(line) from %L with (format text, delimiter E''\b'', encoding ''utf-8'')', file);

  return (select count(1) from log_raw);
end
$$
language plpgsql;
-- =====================================================================================================================
drop function if exists uploader2;

create or replace function uploader2(file text) returns int as
$$
begin
  execute format('copy log_temp(line) from %L with (format text, delimiter E''\b'', encoding ''utf-8'')', file);

  return (select count(1) from log_temp);
end
$$
language plpgsql;
-- =====================================================================================================================
drop table if exists log_regex;
create table log_regex(brief varchar(16) primary key, pattern varchar(255));

insert into log_regex
  (brief, pattern)
values
  ('tp', '(\d{4}-\d{2}-\d{2}\s\d{2}:\d{2}:\d{2})\s+'),
  ('tz', '(...)\s+'),
  ('pid', '\[(\d+)\]:\s+'),
  ('user', 'user=(\[?\w*\]?),'),
  ('db', 'db=(\[?\w*\]?),'),
  ('app', 'app=(\[?\w*\]?),'),
  ('client', 'client=(\[?[0-9.]*\]?)\s+'),
  ('label', '([A-Z]+):\s+'),

  ('duration',  '\s*duration:\s*([0-9]+[.]?[0-9]*)\s*ms'),
  ('statement',  '\s*SQL statement\s*"(\w+\s\w*)')
;
-- =====================================================================================================================
drop table if exists log_data;

create table log_data
(
  item int4 primary key,
  next int4 references log_data(item),
  head int,   -- head over line or position over line as start next find pattern
  tp timestamp,   -- time point
  tz varchar(3),  -- timezone
  pid bigint,
  usr text,
  db text,
  app text,
  client text,
  label text,
  duration numeric,
  stack text,
  message text
);
-- =====================================================================================================================
vacuum;
-- =====================================================================================================================




-- =====================================================================================================================
   -- 2. Processing files of logger for upload to analyze.
-- =====================================================================================================================
/*
Go to folder consist files logger.

View your list of files for processing by:

$ ls -l | awk '$9 ~ /^post\w+/ {print $9}'

Next step is created list command for replace \r  from newline windows

echo '#!/bin/sh' > norm.sh | ls -l | awk -v q="'" '$9 ~ /^post\w+/ {print "gawk "q"{gsub(\"\\r\",\"\")}1"q" "$9" > norm-"$9}' >> norm.sh | chmod u+rwx norm.sh

View list command:

$ cat norm.sh

And execute them:

$ ./norm.h

And created list for values:

d() { pwd;} |  echo "$(d)" | ls -l | awk -v q="'" -v dir="$(d)" '$9 ~ /^\w+/ {print "("q""dir"/"$9""q")"}'

ls -l | awk -v q="'" '$9 ~ /^norm-post\w+/ {print ",("q$9q")"}'

deleting windows character \r - carriage return (CR)
gawk '{gsub("\r","")}1'  postgresql-2024-10-08_165017.log > log165017.txt
*/

-- =====================================================================================================================
   -- 3. Let's indicate the list of files to analyze.
-- =====================================================================================================================
drop table if exists log_file;

create table log_file(id serial, path text unique);

insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-08_000000.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-08_165017.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_000000.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_061404.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_061610.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_061816.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_062023.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_062228.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_062435.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_062642.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_062849.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_063056.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_063303.log');
insert into log_file(path) values('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/norm-postgresql-2024-10-09_063514.log');

-- Range of possible identifiers.
select coalesce(min(id),0) as min,
       coalesce(max(id),0) as max
  from log_file;

-- =====================================================================================================================
   -- 4. Upload files of logger into database.
-- =====================================================================================================================
-- Count rows by log_temp and log_raw
select 'log_temp' as tb, count(1) as rows from log_temp
 union
select 'log_raw' as tb, count(1) as rows from log_raw;


-- upload to log_raw
select uploader(path) as count_line
  from log_file
 where id between 1 and 14;

-- upload to log_temp
select uploader2(path) as count_line
  from log_file
 where id between 1 and 14;

/*
postgres.public> select uploader(path) as count_line
                   from log_file
                  where id between 1 and 14
[2024-11-14 12:14:48] 14 rows retrieved starting from 1 in 1 s 721 ms (execution: 1 s 699 ms, fetching: 22 ms)
postgres.public> select uploader2(path) as count_line
                   from log_file
                  where id between 1 and 14
[2024-11-14 12:14:54] 14 rows retrieved starting from 1 in 1 s 697 ms (execution: 1 s 672 ms, fetching: 25 ms)
*/
-- =====================================================================================================================
vacuum;
-- =====================================================================================================================
drop table if exists log_prefix;
create table log_prefix(brief varchar(16) primary key, pattern varchar(255));

insert
  into log_prefix(brief, pattern)
select 'log_line_prefix',
       tp.pattern || tz.pattern || p.pattern || u.pattern || b.pattern || a.pattern || c.pattern || lb.pattern
  from (values (1)) as t
 inner join log_regex tp
         on tp.brief in ('tp')
 inner join log_regex tz
         on tz.brief in ('tz')
 inner join log_regex p
         on p.brief in ('pid')
 inner join log_regex u
         on u.brief in ('user')
 inner join log_regex b
         on b.brief in ('db')
 inner join log_regex a
         on a.brief in ('app')
 inner join log_regex c
         on c.brief in ('client')
 inner join log_regex lb
         on lb.brief in ('label')
;

select * from log_prefix;
-- =====================================================================================================================
delete from log_data;

insert
  into log_data
       (
           item,
           next,
           head,
           tp,
           tz,
           pid,
           usr,
           db,
           app,
           client,
           label
       )
select t.item,
       t.item,
       length(regexp_substr(t.line, p.pattern)),
       cast(regexp_substr(t.line,  p.pattern, 1, 1, 'i', 1) as timestamp),
       cast(regexp_substr(t.line,  p.pattern, 1, 1, 'i', 2) as varchar(3)),
       cast(regexp_substr(t.line,  p.pattern, 1, 1, 'i', 3) as bigint),
       regexp_substr(t.line,  p.pattern, 1, 1, 'i', 4),
       regexp_substr(t.line,  p.pattern, 1, 1, 'i', 5),
       regexp_substr(t.line,  p.pattern, 1, 1, 'i', 6),
       regexp_substr(t.line,  p.pattern, 1, 1, 'i', 7),
       regexp_substr(t.line,  p.pattern, 1, 1, 'i', 8)
       --,t.line
  from      log_raw    t
--  from      log_temp   t
 inner join log_prefix p
         on p.brief in ('log_line_prefix')
 where regexp_count(t.line, p.pattern, 1) = 1
--   and t.item < 300
 order by t.item;
/*
[2024-11-14 12:17:30] 65,837 rows affected in 1 m 13 s 888 ms
*/
-- =====================================================================================================================

update log_data
   set next = (select min(p.item) from log_data p where p.item > log_data.item);

-- =====================================================================================================================

select * from log_data order by item;

-- =====================================================================================================================



-- duration sec.
-- EXPLAIN(analyze true, verbose true, buffers true, timing true, costs true)
select l.item,
       l.tp,
       l.pid,
       round(cast(regexp_substr(r.line, dr.pattern, (case when r.item = l.item then l.head else 1 end), 1, 'i', 1) as numeric)/1000.0, 2) as duration_sec  -- (case when r.item = l.item then l.head else 1 end) -- замедляет!!!! надо понять почему!!!!
  from      log_data l
 inner join log_data c
         on c.item = l.next
        and c.label = 'CONTEXT'
 inner join log_raw r
         on r.item between l.item and l.next
  inner join log_regex dr
         on dr.brief in ('duration')
  inner join log_regex st
         on st.brief in ('statement')
 where l.label = 'LOG'
   and regexp_count(r.line,dr.pattern, (case when r.item = l.item then l.head else 1 end)) = 1
 order by l.item;



update log_data l
   set duration = (select round(cast(regexp_substr(r.line, dr.pattern, 1, 1, 'i', 1) as numeric)/1000.0, 3)
                     from log_data c
                    inner join log_raw r
                            on r.item between l.item and l.next
                    inner join log_regex dr
                            on dr.brief in ('duration')
                    where l.label = 'LOG'
                      and c.label = 'CONTEXT'
                      and c.item  = l.next
                      and regexp_count(r.line,dr.pattern, 1) = 1)
;
/*
[2024-11-14 12:42:10] 65,837 rows affected in 55 s 974 ms
*/

select * from log_data where duration is not null order by item;

-- statement
select l.item,
      -- r.item,
      -- l.tp,
      -- l.pid,
      -- l.duration,
       count(1),
       string_agg(regexp_substr(r.line, st.pattern, 1, 1, 'i', 1), ' [=> ') as statement  -- (case when r.item = l.item then l.head else 1 end)
  from      log_data l
 inner join log_data c
         on c.item = l.next
        and c.label = 'CONTEXT'
 inner join log_raw r
         on r.item between c.item and c.next
  inner join log_regex st
         on st.brief in ('statement')
 where l.label = 'LOG'
   and regexp_count(r.line,st.pattern, 1) = 1
   --and l.item in (218560, 221205, 231448)
 group by l.item --, r.item
 order by l.item; --, r.item;


update log_data c
   set stack = (select string_agg(regexp_substr(r.line, st.pattern, 1, 1, 'i', 1), ' [=> ')
                     from      log_data l
                    inner join log_raw r
                            on r.item between c.item and c.next
                     inner join log_regex st
                            on st.brief in ('statement')
                    where l.label = 'LOG'
                      and c.label = 'CONTEXT'
                      and c.item  = l.next
                      and regexp_count(r.line,st.pattern, 1) = 1
                      --and l.item in (218560, 221205, 231448)
                    group by l.item --, r.item
                    );
/*
[2024-11-14 13:23:35] 65,837 rows affected in 2 m 16 s 910 ms
*/
-- =====================================================================================================================



update log_data d
   set message = (select string_agg(cast(case when tt.item = d.item then substr(tt.line, d.head) else tt.line end as text), chr(10))
                    from (select * from log_raw t
                   where t.item between d.item and (d.next - 1)
                   order by t.item) tt
                 )
 where d.item in
 (
select l.item
  from      log_data l
 inner join log_data c
         on c.item = l.next
        and c.label = 'CONTEXT'
  where l.label = 'LOG'
    and l.duration is not null
  union
 select c.item
  from      log_data l
 inner join log_data c
         on c.item = l.next
        and c.label = 'CONTEXT'
  where l.label = 'LOG'
    and l.duration is not null);
/*
[2024-11-14 13:47:42] 1,512 rows affected in 2 m 21 s 504 ms
*/
-- =====================================================================================================================

-- Logger
select  l.item,
        l.tp,
        l.pid,
        l.duration,
        l.label,
        c.label,
        c.stack,
        l.message,
        c.message
  from      log_data l
 left join log_data c
         on c.item = l.next
       -- and c.label = 'CONTEXT'
  where l.label = 'LOG'
    and l.duration is not null
 order by l.item;


-- =====================================================================================================================




select pid, label, count(1) as count
  from log_data
 group by pid, label
 order by pid, label;


-- label statistic
select label, count(1) as count
  from log_data
 group by label
 order by count;






/* -- second version update
with
nxt(num_line, num_line_next)
as
(
  select d.num_line,
         (select min(p.num_line) from log_data p where p.num_line > d.num_line )
    from log_data d
)
update log_data
   set num_line_next = nxt.num_line_next
  from nxt
 where nxt.num_line = log_data.num_line;
*/

/*
-- this version find everyone pattern separately
update log_data d
   set timezone = regexp_substr(t.line, r.pattern, d.pos_line,1,'i',1),
       pos_line = pos_line + length(regexp_substr(t.line, r.pattern, d.pos_line))
  from      log_temp  t
  left join log_regex r
         on r.brief in ('tz')
 where d.num_line = t.num_line;
*/

select * from log_data order by item;




update log_data d
   set message = (select string_agg(cast(case when tt.item = d.item then substr(tt.line, d.head) else tt.line end as text), chr(10))
                    from (select * from log_temp t
                   where t.item between d.item and (d.next - 1)
                   order by t.item) tt
                 )
 --where d.num_line < 100
;

-- logger is read done!
select * from log_data order by item;






select * from log_data order by item;





select now();

-- =====================================================================================================================
create table postgres_log
(
  log_time timestamp(3) with time zone,
  user_name text,
  database_name text,
  process_id integer,
  connection_from text,
  session_id text,
  session_line_num bigint,
  command_tag text,
  session_start_time timestamp with time zone,
  virtual_transaction_id text,
  transaction_id bigint,
  error_severity text,
  sql_state_code text,
  message text,
  detail text,
  hint text,
  internal_query text,
  internal_query_pos integer,
  context text,
  query text,
  query_pos integer,
  location text,
  application_name text,
  backend_type text,
  leader_pid integer,
  query_id bigint,
  PRIMARY KEY (session_id, session_line_num)
);


-- =====================================================================================================================
drop table if exists log_temp;

create temporary table if not exists log_temp(num_line serial, line varchar(4000));

-- Replace into C:/pg.develop/Task_share_new-TP2024-10-16-13h44m14s038.rti newline on unix style E'\b'
copy log_temp(line)
from E'/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/log165017.txt' --Task_share_new-TP2024-10-16-13h44m14s038.rti'
with (format text, delimiter E'\b', encoding 'utf-8');

create or replace function uploader(file text) returns void as
$$
begin
  execute format('copy log_temp(line) from %L with (format text, delimiter E''\b'', encoding ''utf-8'')',file);
end
$$
language plpgsql;


select uploader(path)
  from (values
             ('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/log165017.txt')
            ,('/home/john-mik/pg.develop/pgnote/plpgsql/qtskt-234957/logs/log165017.txt')
       ) as files(path);

select count(1) from log_temp;

-- =====================================================================================================================
create domain dsspid       as numeric(15, 0) default 0;
create domain dsidentifier as numeric(15, 0) default 0;
create domain dsint_key    as integer        default 0;
create domain dscomment    as varchar(255)   default '';
create domain dsdatetime   as timestamp(3)   default '1900-01-01 00:00:00'::timestamp without time zone;
create domain dsfieldname  as char(30)       default '';
create domain dstinyint    as smallint       default 0;
create domain dsbigmoney   as numeric(28, 10) default 0;
create domain dsaccnumvar  as varchar(25)     default '';

alter domain dsaccnumvar owner to postgres;
alter domain dsbigmoney owner to postgres;
alter domain dstinyint owner to postgres;
alter domain dsfieldname owner to postgres;
alter domain dsdatetime   owner to postgres;
alter domain dscomment    owner to postgres;
alter domain dsint_key    owner to postgres;
alter domain dsspid       owner to postgres;
alter domain dsidentifier owner to postgres;


create unlogged table pcst_depoinstraccrual_info
(
    spid           dsspid,
    finoperid      dsidentifier,
    currentstateid dsidentifier,
    objectid       dsidentifier,
    targetstateid  dsidentifier,
    linktype       dsint_key,
    ntfid          dsidentifier,
    ntfmessage     dscomment,
    date           dsdatetime,
    templateid     dsidentifier
)
    with (autovacuum_vacuum_scale_factor = 0, autovacuum_vacuum_threshold = 200);

-- alter table pcst_depoinstraccrual_info
--     owner to dca;

create index pcst_depoinstraccrual_info_xpkpcst_depoinstraccrual_info
    on pcst_depoinstraccrual_info (spid);

create
 index test_info_xie1pcst_depoinstraccrual_info
    on pcst_depoinstraccrual_info (spid,ObjectID);

grant delete, insert, references, select, update on pcst_depoinstraccrual_info to public;



create unlogged table pcst_depooperbyinstr_template
(
    spid             dsspid,
    linkid           dsidentifier, -- default nextval('pcst_depooperbyinstr_template_linkid_seq'::regclass),
    branchid         dsidentifier,
    securityid       dsidentifier,
    objectid         dsidentifier,
    finoperid        dsidentifier,
    depooperid       dsidentifier,
    templateid       dsidentifier,
    tnumber          dsfieldname,
    tconditions      dscomment,
    tconditionsvalue dsbigmoney,
    tinitiator       dsidentifier,
    tcomment         dscomment,
    tfinoperid       dsidentifier,
    ntfid            dsidentifier,
    ntfmessage       dscomment,
    formmethod       dstinyint,
    number           dsaccnumvar,
    date             dsdatetime,
    typeid           dsidentifier,
    tstatus          dstinyint,
    ownerid          dsidentifier,
    accountid        dsidentifier,
    subaccountid     dsidentifier,
    linktype         dsint_key,
    entrydate        dsdatetime
)
    with (autovacuum_vacuum_scale_factor = 0, autovacuum_vacuum_threshold = 200);

-- alter table pcst_depooperbyinstr_template
--     owner to dca;

create index pcst_depooperbyinstr_template_xpkpcst_depooperbyinstr_template
    on pcst_depooperbyinstr_template (spid);

create
 index text_xie1pcst_depooperbyinstr_template
    on pCST_DepoOperByInstr_Template (spid,ObjectID, DepoOperID);

grant delete, insert, references, select, update on pcst_depooperbyinstr_template to public;

select  reltuples, relpages, relallvisible from pg_class where relname = 'pcst_depooperbyinstr_template';


analyse tcstrelation ;-- pcst_depooperbyinstr_template;

vacuum pcst_depooperbyinstr_template;

create unlogged table papi_acm_objectntf
(
    spid           dsspid,
    objectid       dsidentifier,
    protocolid     dsidentifier,
    notificationid dsidentifier,
    ntfmessage     dscomment,
    constraint papi_acm_objectntf_xpkpapi_acm_objectntf
        unique (spid, objectid, protocolid)
            deferrable
)
    with (autovacuum_vacuum_scale_factor = 0, autovacuum_vacuum_threshold = 200);

-- alter table papi_acm_objectntf
--     owner to dca;

grant delete, insert, references, select, update on papi_acm_objectntf to public;


create table tcstrelation
(
    object1id  dsidentifier not null,
    object2id  dsidentifier not null,
    reltype    dsint_key    not null,
    protocolid dsidentifier not null,
    qty        dsbigmoney   not null,
    date       dsdatetime   not null,
    comment    dscomment    not null,
    constraint tcstrelation_xpktcstrelation
        unique (reltype, object1id, object2id, protocolid)
            deferrable
);

-- alter table tcstrelation
--     owner to postgres;

create index tcstrelation_xie1tcstrelation
    on tcstrelation (reltype, object2id);

create index tcstrelation_xie2tcstrelation
    on tcstrelation (protocolid, reltype);


delete from pCST_DepoInstrAccrual_Info where SPID = pg_backend_pid() ;
delete from pCST_DepoOperByInstr_Template where SPID = pg_backend_pid() ;
delete from pAPI_ACM_ObjectNTF where SPID = pg_backend_pid() ;


insert into pCST_DepoInstrAccrual_Info
       (spid,objectid)
select pg_backend_pid()+2, value
  from generate_series(1,2000) as t(value)
;

insert into pCST_DepoOperByInstr_Template
       (spid,objectid,DepoOperID)
select pg_backend_pid()+5, value, rank() over ()
  from generate_series(1,401) as t(value)
;

-- insert into pCST_DepoOperByInstr_Template
--        (spid,objectid,DepoOperID)
-- select spid, value, rank() over ()
--   from generate_series(1,2000) as t(value), generate_series(1,200) as s(spid)
-- ;

insert into pAPI_ACM_ObjectNTF
       (spid,objectid, protocolid)
select pg_backend_pid()+1, value, rank() over ()
  from generate_series(1,2000) as t(value)
;

select count(1) from tCSTRelation where RelType = 195 and protocolid < 2001;--195195;

  with X
    as (   delete
             from tCSTRelation
            where RelType = 195195195
        returning * )
select count(1) from X;

    EXPLAIN(analyze true, verbose true, buffers true, timing true)
	INSERT INTO tCSTRelation
	    (
	        Object1ID,
	        Object2ID,
	        RelType,
	        ProtocolID
	    )
	    SELECT

	           DISTINCT t.ObjectID,
	           t.DepoOperID,
	           195195195,
	           o.ProtocolID
	      FROM pCST_DepoInstrAccrual_Info p
		    INNER JOIN pCST_DepoOperByInstr_Template t
	             ON t.SPID = p.SPID
	            AND t.ObjectID = p.ObjectID
               AND t.DepoOperID > 0
	    INNER JOIN pAPI_ACM_ObjectNTF o
	             ON o.SPID = p.SPID
	            AND o.ObjectID = p.ObjectID

	     WHERE p.SPID = pg_backend_pid() --var__SPID_CONSTANT
         AND p.NTFID = 0
;





select setting, current_setting(setting) value
  from (
         values
           ('seq_page_cost'),
           ('random_page_cost'),
           ('cpu_tuple_cost'),
           ('cpu_index_tuple_cost'),
           ('cpu_operator_cost'),
           ('parallel_setup_cost'),
           ('parallel_tuple_cost')
       ) as t(setting)
;

select setting, current_setting(setting) value
  from (
         values
           ('track_activities'),
           ('track_counts'),
           ('track_functions'),
           ('track_io_timing')
       ) as t(setting)
;




select name, setting
  from pg_settings

