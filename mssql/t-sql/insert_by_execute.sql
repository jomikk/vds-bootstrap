
use [test_db]
go

begin

declare @q nvarchar(4000)

set @q = 'select X.Item, Y.Item from SetOfNumbers as X, SetOfNumbers as Y'

-- ================================================================================================
/*
  Old version behaves is (Jan, 2013): 
  > A table variable behaves like a local variable. 
  > It has a well-defined scope, which is the function, stored procedure, or batch in which it is declared.
  > 
  > Within its scope, a table variable may be used like a regular table. 
  > It may be applied anywhere a table or table expression is used in SELECT, INSERT, UPDATE, and DELETE statements. 
  > However, table may not be used in the following statements:
  > 
  > INSERT INTO table_variable EXEC stored_procedure
  > 
  > SELECT select_list INTO table_variable statements.
*/
declare @tmp TABLE (ItemX tinyint, ItemY tinyint)

insert into  @tmp (ItemX, ItemY)
exec sp_executesql @q

select * from @tmp

-- ================================================================================================
create table #tmp (ItemX tinyint, ItemY tinyint)

insert into  #tmp (ItemX, ItemY)
exec sp_executesql @q

select * from #tmp

end
go





