
select version();

/*
log_min_messages (enum) #
Управляет минимальным уровнем сообщений, записываемых в журнал сервера.
Допустимые значения DEBUG5, DEBUG4, DEBUG3, DEBUG2, DEBUG1, INFO, NOTICE, WARNING, ERROR, LOG, FATAL и PANIC.
Каждый из перечисленных уровней включает все идущие после него. Чем дальше в этом списке уровень сообщения,
тем меньше сообщений будет записано в журнал сервера. По умолчанию используется WARNING.
Обратите внимание, позиция LOG здесь отличается от принятой в client_min_messages.
Только суперпользователи и пользователи с соответствующим правом SET могут изменить этот параметр.
*/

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
             ('shared_buffers'),
             ('max_wal_segments_prealloc')

     ) as t(setting);

select pg_current_logfile();



select setting, current_setting(setting) value
from (values
('log_min_messages'),
('shared_buffers'),
('wal_segment_size'),
('wal_buffers'),
('max_wal_size'),
('max_wal_segments_prealloc')
) as t(setting);

select pg_current_logfile();


set max_wal_segments_prealloc = 64;

-- ============================================================================

drop table if exists configure;

create table configure
(
    id int primary key default 1,
    cnt int default 0
    constraint configure_check check ( id = 1 )

);

insert into configure(cnt) values (200);

update configure set cnt = 50000000 where id = 1;

select * from configure;

-- ============================================================================
drop table if exists dat;

create table dat(pid bigint, n int);

drop table if exists stat;

create table stat(id serial, pid bigint, tp timestamp, label text);

select * from stat;

-- ++++++++++++++++++++++++++++
-- touch task-13400.sql && vi task-13400.sql

set search_path = postgres,public;

begin; insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'Enter'); commit;

begin transaction isolation level read uncommitted;

insert into dat(pid, n)
     select pid, n
       from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[1]]'); commit;

begin transaction isolation level read committed;

insert into dat(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[2]]'); commit;

begin transaction isolation level repeatable read ;

insert into dat(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'Exit'); commit;


-- ++++++++++++++++++++++++++++
-- touch j-test && chmod +x j-test && vi j-test

/*
echo '' > pg.log

for i in {1..10}; do
    ./psql -U test -d postgres -p 51175 -f $1 -q -o /dev/null &
done
wait

*/

-- $ ./j-test task-13400.sql || echo $?

-- $ echo '' > pg.log && xargs -P 10 -I {} psql -U test -d postgres -p 51180 -f task13400v1.sql
-- echo '' > pg.log && xargs -P 10 -I {} bash -c "psql -U test -d postgres -p 51180 -f task13400v1.sql"
-- $ '' > pg.log && for ((i=1; i<=10; i++)); do ./psql -U test -d postgres -p 51180 -f task13400v1.sql -q -o /dev/null &  done;

-- build with set max_wal_segments_prealloc = 0 and run script

select count(1) from dat;

-- ++++++++++++++++++++++++++++





SELECT * FROM pg_stat_bgwriter;





CREATE UNIQUE INDEX ui_pkgnp$ccode ON pkgnp (ccode, month_value);



