
use [testdb]
go

--set statistics time on;
--go

-- ################################################################################################
create or alter 
  function Cantor(@p int, @q int)
returns int
begin
  return (select ((@p + @q)*(@p + @q) - (3 * @p + @q) + 2) / 2)
end
go

select @@spid, dbo.Cantor(2, 3)
go

-- ################################################################################################
drop table if exists SetOfNumbers
go

create table SetOfNumbers(Item tinyint) on [testdb_data_fg]

--create index IdxUni_SetOfNumbers on SetOfNumbers(Item);

--drop index if exists IdxUni_SetOfNumbers on SetOfNumbers;

go

begin tran 
delete from SetOfNumbers
go

insert SetOfNumbers(Item) values (1),(2)
go

while ((select count(1) from SetOfNumbers) < 231 )
begin
  insert SetOfNumbers(Item)
  select dbo.Cantor(P.Item, Q.Item)
    from SetOfNumbers as P
   cross join SetOfNumbers as Q
   where P.Item + Q.Item < (select max(Item) from SetOfNumbers) + 2
     and dbo.Cantor(P.Item,Q.Item) > (select max(Item) from SetOfNumbers)
     and dbo.Cantor(P.Item,Q.Item) < 256
end
go


select * from SetOfNumbers
go

-- ################################################################################################
/*
dbcc page ( {'dbname' | dbid}, filenum, pagenum [, printopt={0|1|2|3} ])

The filenum and pagenum parameters are taken from the page IDs that come from various system tables 
and appear in DBCC or other system error messages. A page ID of, say, (1:354) has filenum = 1 and pagenum = 354.

The printopt parameter has the following meanings:

0 - print just the page header
1 - page header plus per-row hex dumps and a dump of the page slot array (unless its a page that doesn't have one, like allocation bitmaps)
2 - page header plus whole page hex dump
3 - page header plus detailed per-row interpretation
*/
dbcc ind
(
	'testdb' /*Database Name*/
	,'SetOfNumbers' /*Table Name*/
	,-1 /*Display information for all pages of all indexes*/
) WITH TABLERESULTS;
go

-- Redirecting DBCC PAGE output to console
dbcc traceon(3604)
go

dbcc page
(
	'testdb' /*Database Name*/
	,3 /*File ID*/
	,248 /*Page ID - Replace with PageId from DBCC IND output */ 
	,2 /*Output mode: 3 - display page header and row details */
) WITH TABLERESULTS;	
go


drop table if exists #DBCCPAGE;

create table #dbccpage (
       ParentObject varchar(255),
       [Object]     varchar(255),
       Field       varchar(255),
       [Value]     varchar(255));


delete #dbccpage

insert into #dbccpage
execute ('dbcc page (''test_db'', 3, 8097, 3) with tableresults;');


select * from #dbccpage
 where Field = 'Item'

WAITFOR DELAY '00:00:05';

select * from SetOfNumbers
go

exec sp_configure 
go

SELECT name, is_read_committed_snapshot_on,  * FROM sys.databases
go

alter database test_db set read_committed_snapshot on
go

set transaction isolation level Read Uncommitted -- Serializable   --READ COMMITTED

--select session_id,Transaction_Isolation_Level, * 
--  from sys.dm_exec_sessions
-- where session_id=@@spid

begin tran

--  WAITFOR DELAY '00:00:10';
  
 -- select session_id,Transaction_Isolation_Level, * 
 -- from sys.dm_exec_sessions
 --where session_id=@@spid

  update SetOfNumbers
     set Item = 6
    from SetOfNumbers
   where Item = 4
  
  print @@rowcount
  
  --update SetOfNumbers
  --   set Item = 4
  --  from SetOfNumbers
  -- where Item = 6
  
  --print @@rowcount


commit



go

-- ################################################################################################
drop table if exists Words
go

create table Words(id int, item int, letter char) on [testdb_data_fg]
go

delete from Words where id = 2
go

--declare @word varchar(8000) = 'Hello form ms sql server. I`m word into table.',
--       @id   int           = 1
declare @word varchar(8000) = 'or',
        @id   int           = 2


insert into Words(id, item, letter)
select @id,
       Item,
       substring(@word,Item,1)
  from SetOfNumbers
 where Item < len(@word) + 1
go

select * from Words
 order by id, item
go

--declare @word_id int = 1,
--        @subw_id int = 2

/*
  основное условие - литеры должны быть пронумерованы последовательно без пропусков.
*/
with
Position([begin],[end]) as
(
select (w.item - sw.item) + 1, (w.item - sw.item) + count(1)
  from Words w
 inner join Words sw
         on sw.letter = w.letter
        and sw.id     = 2
 where w.id = 1
 group by (w.item - sw.item)
having count(1) = (select count(1) from Words sw2 where sw2.id = 2)
)
select w.item, w.letter
  from Words w
 where w.id = 1 
   and exists(select 1 
                from Position p
		 	   where w.item between p.[begin] and p.[end])  
 order by w.item

go

drop table  if exists  ObjStr

create table ObjStr
             (
              p int, 
              q int default 1, 
              letter char
             ) 
          on [testdb_data_fg]


go

insert ObjStr
       (
	    p,
	    letter
	   )
values (2, 'h'),
       (3,'e'),
       (5,'l'),
       (6,'o')


  select cast(p as float)/ q,
         * 
    from ObjStr 
order by cast(p as float)/ q

insert ObjStr
       (
	    p,q,
	    letter
	   )
select c1.p * c2.q + c2.p * c1.q,
       2*c1.q*c2.q,
      'l'
from ObjStr c1, ObjStr c2
where 1=1
  and c1.p = 8
  and c2.p = 5

go




