

use [master]
go

--set statistics time on;
go

create or alter 
  function Cantor(@p bigint, @q bigint)
returns bigint
begin
  return (select ((@p + @q)*(@p + @q) - (3 * @p + @q) + 2) / 2)
end

go
/*
  Look at definition of object_id by name
*/
select OBJECT_DEFINITION(object_id('dbo.Cantor'))
go

select @@spid, dbo.Cantor(2, 3)

go

if isnull(object_id('Numbs'),0) > 0 drop table Numbs
if isnull(object_id('P'),    0) > 0 drop table P
if isnull(object_id('Q'),    0) > 0 drop table Q

create table Numbs(n bigint) on [test_table_fg]
create table P(n bigint)     on [test_table_fg]
create table Q(n bigint)     on [test_table_fg]

--create clustered index IdxClr_Numbs on dbo.Numbs (c);
--create unique index IdxUni_Numbs on Numbs(n);
--create unique index IdxUni_P     on P(n);
--create unique index IdxUni_Q     on Q(n);
go

delete from Numbs
delete from P
delete from Q
go

insert Numbs(n) values (1),(2)
insert P(n)     values (1),(2)
insert Q(n)     values (1),(2)
go

insert Numbs(n)
select dbo.Cantor(P.n,Q.n)
  from Numbs as P
 cross join Numbs as Q
 where P.n + Q.n < (select max(n) from Numbs) + 2
   and dbo.Cantor(P.n,Q.n) > (select max(n) from Numbs)
   and dbo.Cantor(P.n,Q.n) < 1000000
go

if exists(select 1 from sys.server_event_sessions where name = N'GetLiveQueryPlanByServer')  
begin
    drop event session GetLiveQueryPlanByServer on server;  
end
go

create event session GetLiveQueryPlanByServer 
on server
add event sqlserver.query_thread_profile
(
    action (sqlserver.database_name) where (database_name = N'test_db')
)
add target package0.event_file
(
    set filename = N'GetLiveQueryPlanByServer', max_file_size = (5)
)
with
(
    startup_state = off
);
/*
The GetLiveQueryPlan session should be up and running at this point. 
To verify this, navigate to “Management” —> “Extended Events” —> “Sessions” 
and see the status of the GetLiveQueryPlan session
*/

go

-- start the event session  
alter event session GetLiveQueryPlanByServer on server state = start;  
go  

-- stop the event session  
alter event session GetLiveQueryPlanByServer on server state = stop;  
go

SELECT name, is_read_committed_snapshot_on,  * FROM sys.databases
go

go

insert Numbs(n)
select dbo.Cantor(P.n,Q.n)
  from Numbs as P
 cross join Numbs as Q
 where P.n + Q.n < (select max(n) from Numbs) + 2
   and dbo.Cantor(P.n,Q.n) > (select max(n) from Numbs)
   and dbo.Cantor(P.n,Q.n) < 100000

select * from Numbs order by n

go

insert Numbs (n)
select ((P.n + Q.n)*(P.n + Q.n) - (3 * P.n + Q.n) + 2) / 2 --dbo.Cantor(P.n,Q.n)
  from P
 cross join Q 
 where P.n + Q.n < (select max(n) from Numbs) + 2 --option(NO_PERFORMANCE_SPOOL)
   and ((P.n + Q.n)*(P.n + Q.n) - (3 * P.n + Q.n) + 2) / 2  > (select max(n) from Numbs)
   and ((P.n + Q.n)*(P.n + Q.n) - (3 * P.n + Q.n) + 2) / 2 < 1000000
 --  and dbo.Cantor(P.n,Q.n) > (select max(n) from Numbs)
 --  and dbo.Cantor(P.n,Q.n) < 100000
option(NO_PERFORMANCE_SPOOL)

insert P(n)
select n
  from Numbs
 where Numbs.n > (select max(n) from P)
   and Numbs.n < floor(sqrt(2*(1000000 - 1))) + 1

insert Q(n)
select n
  from Numbs
 where Numbs.n > (select max(n) from Q)
   and Numbs.n < floor(sqrt(2*(1000000 - 1))) + 1
   
select * from P
select * from Q

select count(1) from Numbs

set rowcount 4
select * from Numbs
go

declare @cur_id bigint, @min_id bigint = 0, @a int = 0

while (@a < 4)
begin
set rowcount 4
select n -- @cur_id = n            
        from Numbs
      where 1=1 --i.InterfaceObjectID = @InterfaceObjectID
	    and n       >= 0 -- @min_id
     order by n 
set rowcount 0
 select @min_id = @cur_id + 1, @a = @a+1

 select n            
        from Numbs
		where 1=1
 and n       >= @min_id
              and n       <= @cur_id

 
 print @cur_id

 end


go
exec sp_readerrorlog

dbcc ind
(
	'test_db' /*Database Name*/
	,'dbo.Numbs' /*Table Name*/
	,-1 /*Display information for all pages of all indexes*/
) WITH TABLERESULTS;
go

-- Redirecting DBCC PAGE output to console
dbcc traceon(3604)
go

dbcc page
(
	'test_db' /*Database Name*/
	,3 /*File ID*/
	,48 /*Page ID - Replace with PageId from DBCC IND output */ 
	,2 /*Output mode: 3 - display page header and row details */
) WITH TABLERESULTS;	


go

select 26565 * 26565

go

with 
 N1(C) as (select 0 union all select 0) -- 2 rows
,N2(C) as (select 0 from N1 as T1 CROSS JOIN N1 as T2) -- 4 rows
,N3(C) as (select 0 from N2 as T1 CROSS JOIN N2 as T2) -- 16 rows
,N4(C) as (select 0 from N3 as T1 CROSS JOIN N3 as T2) -- 256 rows
,N5(C) as (select 0 from N4 as T1 cross join N4 as T2) -- 65,536 rows
,N6(C) as (select 0 from N5 as T1 cross join N3 as T2) -- 1,048,576 rows
,N7(C) as (select 0 from N6 as T1 cross join N2 as T2) -- 1,048,576 rows
,IDs(ID) as (select row_number() over (order by (select null)) from N7)
insert Numbs (n)
select ID from IDs

go


select session_id,
       Transaction_Isolation_Level,
	   open_transaction_count,
	   *
  from sys.dm_exec_sessions 
 where session_id=@@spid

set transaction isolation level Read Uncommitted --Serializable -- READ COMMITTED

begin tran

--select session_id,Transaction_Isolation_Level, * 
--  from sys.dm_exec_sessions
-- where session_id=@@spid
  
  update SetOfNumbers
     set Item = 4
    from SetOfNumbers
   where Item = 6
  
  print @@rowcount

rollback 
commit

select * from sys.dm_tran_locks

go
--  ðåøåíèå Áðàéàíà Ïðåññëåðà
create or alter function [dbo].[fn_GenerateNumbers]
(
    @start int,
    @end  int
) returns table
return
-- Íå ÿâëÿåòñÿ ôóíêöèåé ïàêåòîâ äèàñîôò
with
b0 as (select X from (values (0),(0x00000001),(0x00000002),(0x00000003),(0x00000004),(0x00000005),(0x00000006),(0x00000007),(0x00000008),(0x00000009),(0x0000000A),(0x0000000B),(0x0000000C),(0x0000000D),(0x0000000E),(0x0000000F)) as b0(X)),
b1 as (select X from (values (0),(0x00000010),(0x00000020),(0x00000030),(0x00000040),(0x00000050),(0x00000060),(0x00000070),(0x00000080),(0x00000090),(0x000000A0),(0x000000B0),(0x000000C0),(0x000000D0),(0x000000E0),(0x000000F0)) as b1(X)),
b2 as (select X from (values (0),(0x00000100),(0x00000200),(0x00000300),(0x00000400),(0x00000500),(0x00000600),(0x00000700),(0x00000800),(0x00000900),(0x00000A00),(0x00000B00),(0x00000C00),(0x00000D00),(0x00000E00),(0x00000F00)) as b2(X)),
b3 as (select X from (values (0),(0x00001000),(0x00002000),(0x00003000),(0x00004000),(0x00005000),(0x00006000),(0x00007000),(0x00008000),(0x00009000),(0x0000A000),(0x0000B000),(0x0000C000),(0x0000D000),(0x0000E000),(0x0000F000)) as b3(X)),
b4 as (select X from (values (0),(0x00010000),(0x00020000),(0x00030000),(0x00040000),(0x00050000),(0x00060000),(0x00070000),(0x00080000),(0x00090000),(0x000A0000),(0x000B0000),(0x000C0000),(0x000D0000),(0x000E0000),(0x000F0000)) as b4(X)),
b5 as (select X from (values (0),(0x00100000),(0x00200000),(0x00300000),(0x00400000),(0x00500000),(0x00600000),(0x00700000),(0x00800000),(0x00900000),(0x00A00000),(0x00B00000),(0x00C00000),(0x00D00000),(0x00E00000),(0x00F00000)) as b5(X)),
b6 as (select X from (values (0),(0x01000000),(0x02000000),(0x03000000),(0x04000000),(0x05000000),(0x06000000),(0x07000000),(0x08000000),(0x09000000),(0x0A000000),(0x0B000000),(0x0C000000),(0x0D000000),(0x0E000000),(0x0F000000)) as b6(X)),
b7 as (select X from (values (0),(0x10000000),(0x20000000),(0x30000000),(0x40000000),(0x50000000),(0x60000000),(0x70000000)) as b7(X))

select s.X
from (
    select
          b7.X
        | b6.X
        | b5.X
        | b4.X
        | b3.X
        | b2.X
        | b1.X
        | b0.X
        + @start
         X
    from b0
    join b1 on b0.X <= @end-@start and b1.X <= @end-@start
    join b2 on b2.X <= @end-@start
    join b3 on b3.X <= @end-@start
    join b4 on b4.X <= @end-@start
    join b5 on b5.X <= @end-@start
    join b6 on b6.X <= @end-@start
    join b7 on b7.X <= @end-@start
) s
where @end >= s.X
go


select * from dbo.fn_GenerateNumbers(1, 10000)


