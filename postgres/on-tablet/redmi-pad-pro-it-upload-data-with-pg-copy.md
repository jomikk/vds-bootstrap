```sql

/* -- bash --
$
$
$ ls -l PereschPI3.rti
-rw-rw-r--    1 mikiv    mikiv    1519804242 Mar 22  2023 PereschPI3.rti
$
$
$ date && wc -l PereschPI3.rti && date
Mon Feb  3 12:51:51 RTZ 2 (зима) 2025
900436 PereschPI3.rti
Mon Feb  3 12:52:00 RTZ 2 (зима) 2025
$
$
$ date && sed -n '899987,900006p' PereschPI3.rti && date
Mon Feb  3 14:00:10 RTZ 2 (зима) 2025

22.03.2023 13:55:41.335 INFO    SQL     Green_guy       Administrator.  22884   22158           56      4336
SPID = 122
SERVER = '10.7.56.5'
DATABASE = 'DevDB01'
PREPARED


declare @UserID              DSIDENTIFIER,
        @HostName            DSCOMMENT   ,
        @DsSysModuleID       DSIDENTIFIER,
        @ActivateClientFlag  DSINT_KEY   ,
        @AClientSQLBatch     DSINT_KEY   ,
        @AClientSQLStat      DSINT_KEY   ,
        @AClientSQLTrancount DSINT_KEY   ,
        @AClientProc         DSINT_KEY   ,
        @AClientProcParam    DSINT_KEY   ,
        @AClientTrace        DSINT_KEY   ,
        @AClientDebug        DSINT_KEY   ,
        @AClientInfo         DSINT_KEY   ,
Mon Feb  3 14:00:13 RTZ 2 (зима) 2025
$
$ ln -s ~/storage/downloads/test1.rti rti
$
$ sed -n -e '100,120{/NestLevel/p;/NestLevel/=}' rti

$ sed -n '100,120{/NestLevel/=;s/\r/!!!/;/NestLevel/p}' rti | sed  'N;s/\n/_f_/;'
$
$ sed -n '100,120{/NestLevel/=;s/\r/!!!/;/NestLevel/p}' rti



*/

select pg_backend_pid(), version();

-- =====================================================================================================================
   -- Table of files is table upload files
-- =====================================================================================================================
  drop table if exists files;
create table files(id serial, path text unique, lines bigint);

insert into files (path) values
('/data/data/com.termux/files/home/rti')
;
-- =====================================================================================================================

  drop table if exists copying;
create table copying 
(
 brief    varchar(64) unique, 
 copy_    varchar(64), 
 program_ varchar(256), 
 with_    varchar(64), 
 command  text GENERATED ALWAYS AS ('copy ' || copy_ || ' from program' || program_ || ' with (' || with_ || ')') STORED
);

insert into copying (brief, copy_, program_, with_) values
(
'lines',
'lines(value, path)',
' ''wc -l ''%L'' '' ',
'format text, delimiter '' '''
);

insert into copying (brief, copy_, program_, with_) values
(
 'upload',
 'upload(line)',
 ' ''sed -n -e ''''%s,%s{s/\r//;/NestLevel/=;/NestLevel/p}'''' ''%L'' '' ',
 'format text'
);

select * from copying;

-- =====================================================================================================================
-- Must be executed if the function signature has changed
  drop table if exists lines;
create table lines (value bigint, path text unique);

  drop function if exists get_lines;
create or replace function get_lines (file text) returns bigint as
$$
begin
  delete from lines where path = file;
  
  execute format((select command from copying where brief='lines'), file);

  update files
     set lines = (select value from lines where path = file)
   where path = file;

  return (select value from lines where path = file);
end
$$
language plpgsql;


select * from files;

select *, get_lines(path) from files;

-- =====================================================================================================================
   -- 1. Creation of the database objects for processing logger's.
-- =====================================================================================================================
--drop table if exists log_temp;
--create temporary table if not exists log_temp(item serial, line text);

drop table if exists upload;
create unlogged table if not exists upload (item serial, fileid int default null, line text);
-- =====================================================================================================================
-- Must be executed if the function signature has changed
drop function if exists get_upload;

create or replace function get_upload (file text, line int default 1, cnt int default 0) returns int as
$$
begin

  select case when cnt = 0 
              then f.lines
              else line + cnt 
          end into cnt
    from files f
   where ​f.path = file;
     
  execute format((select command from copying where brief='upload'), line, cnt, file);

  select count(1) into cnt
    from upload where fileid is null;
    
  update upload
     set fileid = (select id from files where path = file)
   where fileid is null;

  return (select cnt);
end
$$
language plpgsql;

select *, get_upload(path,100,20) from files;

select * from upload;

```
