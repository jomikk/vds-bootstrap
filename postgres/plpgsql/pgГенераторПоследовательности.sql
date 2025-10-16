
select pg_backend_pid(); -- returns integer

select session_user;

select * from pg_tables  ;

do language plpgsql
$$
begin
  if exists(select * from pg_tables where tablename = 'pIncrement')
  then
    drop table "pIncrement";
  end if;

  if exists(select * from pg_tables where tablename = 'pNum')
  then
    drop table "pNum";
  end if;

  if exists(select * from pg_tables where tablename = 'pListNum')
  then
    drop table "pListNum";
  end if;


  create table "pIncrement"
                (
                  "SPID" int not null,
                  "X"      varchar(1),
                  "NextX"  varchar(1),
                  "Memory" Int
                );

    create table "pNum"
                 (
                   "SPID" int not null,
                   "X1"   varchar(1),
                   "X2"   varchar(1),
                   "X3"   varchar(1),
                   "X4"   varchar(1),
                   "X5"   varchar(1),
                   "X6"   varchar(1)
                 );

    create table "pListNum"
                 (
                   "SPID" int not null,
                   "Num"  varchar(32)
                 );

end
$$;


do language plpgsql
$$
begin
  if exists(select * from pg_tables where tablename = 'pIncrement')
  then
    drop table pIncrement;
  end if;

  create table pIncrement
                (
                  SPID int not null,
                  X      varchar(1),
                  NextX  varchar(1),
                  Memory Int
                );
end
$$;


select * from pg_tables where tablename like '%ncrement';

select '1' as i, count(*) as n from "pIncrement"
union all
select '2' as i, count(*) as n from pIncrement;



create or replace function "NextNum"() returns varchar(25) as $$
begin

    update "pNum"
       set "X1" = i1."NextX",
           "X2" = case when i1."Memory" = 1
                  then i2."NextX"
                  else i2."X"
                 end,
           "X3" = case when (i2."Memory" = 1 and i1."Memory" = 1)
                 then i3."NextX"
                 else i3."X"
                end,
           "X4" = case when (i3."Memory" = 1 and i2."Memory" = 1 and i1."Memory" = 1)
                 then i4."NextX"
                 else i4."X"
                end,
           "X5" = case when (i4."Memory" = 1 and i3."Memory" = 1 and i2."Memory" = 1 and i1."Memory" = 1)
                 then i5."NextX"
                 else i5."X"
                end,
           "X6" = case when (i5."Memory" = 1 and i4."Memory" = 1 and i3."Memory" = 1 and i2."Memory" = 1 and i1."Memory" = 1)
                 then i6."NextX"
                 else i6."X"
                end
     from "pNum" n
    inner join "pIncrement" i1
            on i1."X"    = n."X1"
           and i1."SPID" = n."SPID"
    inner join "pIncrement" i2
            on i2."X"    = n."X2"
           and i2."SPID" = n."SPID"
    inner join "pIncrement" i3
            on i3."X"    = n."X3"
           and i3."SPID" = n."SPID"
    inner join "pIncrement" i4
            on i4."X"    = n."X4"
           and i4."SPID" = n."SPID"
    inner join "pIncrement" i5
            on i5."X"    = n."X5"
           and i5."SPID" = n."SPID"
    inner join "pIncrement" i6
            on i6."X"    = n."X6"
           and i6."SPID" = n."SPID"
    where n."SPID" = pg_backend_pid();

    return (select "X6" || "X5" || "X4" || "X3" || "X2" || "X1" from "pNum" where "SPID" = pg_backend_pid());


end;
$$
language plpgsql;


create or replace procedure "ToListNum"(count Int)
language plpgsql
as $$
begin

  for i in 1..count loop

    insert into "pListNum"
    values
    (pg_backend_pid(), "NextNum"());

  end loop;

end;
$$;


-- =====================================================================================================================

insert into "pIncrement" ("SPID", "X", "NextX", "Memory")
values
(pg_backend_pid(), '0','1',0),
(pg_backend_pid(), '1','2',0),
(pg_backend_pid(), '2','A',0),
(pg_backend_pid(), 'A','0',1)
;

insert into "pNum"
values
(pg_backend_pid(), '0','0','0','0','0','0')
;


insert into "pListNum"
values
(pg_backend_pid(), "NextNum"());



call "ToListNum"(25);


select "Num" from "pListNum" where "SPID" = pg_backend_pid();



select NULLIF(1000, 10)



