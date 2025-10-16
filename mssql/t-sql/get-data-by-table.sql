
select @@VERSION
go

use [Prod_2]
go

  select count(1),[type_desc] 
    from sys.all_objects
group by [type_desc]
go


-- all_objects.name is length = 256
declare @table varchar(256) = 'tCalcPlanAmount'


select * from sys.all_objects
where name = @table









select name, length from systypes




