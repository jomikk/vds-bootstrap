-- ============================================================================

begin;

  drop table if exists stat;
create table stat(id serial, pid bigint, tp timestamp, label text);

  drop table if exists configure;
create table configure
(
    id int primary key default 1,
    cnt int default 0
    constraint configure_check check ( id = 1 )
    );

insert into configure(cnt) values (200);

update configure
   set cnt = 100000000
 where id = 1;

  drop table if exists dat;
create table dat(pid bigint, n int);


  drop table if exists dat2;
create table dat2(pid bigint, n int);

  drop table if exists dat3;
create table dat3(pid bigint, n int);

commit;
-- ============================================================================
