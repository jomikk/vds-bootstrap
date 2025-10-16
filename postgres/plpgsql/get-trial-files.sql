select version();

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

-- =====================================================================================================================
   -- 3. Let's indicate the list of files to analyze.
-- =====================================================================================================================
drop table if exists filedb;

create table filedb(id serial, path text unique);

insert into filedb(path) values('/home/jomikk/Development/pg/upload/locatedb-tar-zxf-dg-20250125-210511.txt');
insert into filedb(path) values('/home/jomikk/Development/pg/upload/locatedb-get-trial-dg-20250125-211206.txt');


-- =====================================================================================================================
   -- 4. Upload files of logger into database.
-- =====================================================================================================================
-- Count rows by log_temp and log_raw
select 'locatedb' as tb, count(1) as rows from locatedb;

select *
from filedb;


-- upload to log_raw
select uploader(id, path) as count_line
  from filedb
 where id between 1 and 2;

select  format('copy locatedb(%L, line) from %L with (format text, delimiter E''\b'', encoding ''utf-8'')', 11, 'qweqwe');

select *
  from locatedb trial
  left join locatedb tar
         on tar.filedb = 1
        and tar.line = trial.line
where trial.filedb = 2
  and tar.line is null
;




