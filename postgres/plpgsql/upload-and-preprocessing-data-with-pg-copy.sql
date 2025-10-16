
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
$
*/

select pg_backend_pid(), version();

-- =====================================================================================================================
   --
-- =====================================================================================================================
drop table if exists files;

create table files(id serial, path text unique, lines bigint);

insert into files(path) values('/home/jomikk/Development/pg/upload/test1.rti');

select * from files;

-- =====================================================================================================================
-- Must be executed if the function signature has changed
drop function if exists uploader;

create or replace function get_file(file text) returns int as
$$
begin
  execute format('copy files(lines, path) from program ''wc -l ''%L'' '' with (format text, delimiter '' '' )', file);

  return (select count(1) from files where path = file);
end
$$
language plpgsql;

-- select format('copy files(lines, path) from program ''wc -l ''%L'' '' with (format text, delimiter '' '' )', '/home/jomikk/Development/pg/upload/test1.rti');

-- copy files(lines, path) from program 'wc -l ''/home/jomikk/Development/pg/upload/test1.rti'' ' with (format text);

select get_file('/home/jomikk/Development/pg/upload/test1.rti');


select * from files;

-- =====================================================================================================================
   -- 1. Creation of the database objects for processing logger's.
-- =====================================================================================================================
--drop table if exists log_temp;
--create temporary table if not exists log_temp(item serial, line text);

drop table if exists locatedb;
create unlogged table if not exists locatedb(item serial, filedb int default null, line text);
-- =====================================================================================================================
-- Must be executed if the function signature has changed
drop function if exists uploader;

create or replace function uploader(id int, file text) returns int as
$$
begin
  execute format('copy locatedb(line) from %L with (format text, delimiter E''\b'', encoding ''utf-8'')', file);

  update locatedb
     set filedb = id --(select format('%L', id))
   where filedb is null;

  return (select count(1) from locatedb);
end
$$
language plpgsql;



