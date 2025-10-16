
/*
  Get version by server 
*/
select @@VERSION
go

/*
  Get os host info 
*/
select p.host_platform,
       p.host_distribution,
       p.host_release,
       p.host_service_pack_level,
	   case 
	        when p.host_sku =  4 then 'Enterprise Edition' 
	        when p.host_sku =  7 then 'Standard Server Edition' 
	        when p.host_sku =  8 then 'Datacenter Server Edition' 
	        when p.host_sku = 10 then 'Enterprise Server Edition' 
	        when p.host_sku = 48 then 'Professional Edition' 
			else 'unknown' 
	    end as [host_sku]
  from sys.dm_os_host_info p
go

/*
  You can look CLR version information
*/
select * from sys.dm_clr_properties



if object_id('sys.dm_os_enumerate_fixed_drives') is not null 
SELECT fixed_drive_path,drive_type_desc, free_space_in_bytes/(1024*1024) as MB_Free 
FROM sys.dm_os_enumerate_fixed_drives 
else 
exec xp_fixedDrives

IF object_id('sys.dm_os_enumerate_fixed_drives') is not null SELECT mf.type_desc,mf.name,mf.physical_name, fd.drive_type_desc,fd.free_space_in_bytes/(1024*1024) as MB_Free FROM sys.master_files mf JOIN sys.dm_os_enumerate_fixed_drives fd on substring(mf.physical_name,1,3)=fd.fixed_drive_path WHERE database_id in (1,2,db_id()) ELSE BEGIN create table #tmpDrives (drive char(1),free_space_in_bytes bigint) INSERT INTO #tmpDrives exec xp_fixeddrives SELECT mf.type_desc,mf.name,mf.physical_name, 'FIXED' as drive_type_desc,round((fd.free_space_in_bytes*1.0)/1024,0) as MB_Free FROM sys.master_files mf JOIN #tmpDrives fd on substring(mf.physical_name,1,1)=fd.drive WHERE database_id in (1,2,db_id()) DROP TABLE #tmpDrives END

