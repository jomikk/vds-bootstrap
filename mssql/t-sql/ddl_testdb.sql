

-- Переключаемся на контекст другой БД
use [master]
go

-- kill @spid - тех процессов которые держат от удаленияю.
select * from sys.sysprocesses
go

drop database [testdb]
go

-- ################################################################################################
-- EXEC sp_set_session_context 'msdata', N'C:\imikhaylovskiy.job\@medata\mssql\'
-- SELECT SESSION_CONTEXT(N'msdata');  

create database [testdb]
on
primary
(
 name       = N'testdb_sys_f',
 filename   = N'C:\imikhaylovskiy.job\@medata\mssql\testdb.mdf',
 size       = 16MB,
 filegrowth = 8MB 
),
filegroup [testdb_data_fg] 
(
 name       = N'testdb_data_f',
 filename   = N'C:\imikhaylovskiy.job\@medata\mssql\testdb.ndf',
 size       = 64MB,
 filegrowth = 32MB
)
LOG ON
(
 name = N'testdb_log_f',
 filename   = N'C:\imikhaylovskiy.job\@medata\mssql\testdb.ldf',
 size       = 128MB,
 filegrowth = 64MB,
 maxsize    = 1GB
)

go

-- ################################################################################################

-- Переключаемся на конткст созданной БД.
use [testdb]
go

/*
  Get the isolation level etc..
*/
dbcc useroptions
go

/* 
  Get Detail about Filegroups 
*/
select * from sys.filegroups
go

exec sp_spaceused 
       @oneresultset = 1

go

EXEC sp_configure 'show advanced options', 1
GO
RECONFIGURE
GO

-- enable Database Mail XPs
EXEC sp_configure 'Database Mail XPs', 1
GO
RECONFIGURE
GO

-- check if it has been changed
EXEC sp_configure 'Database Mail XPs'
GO

-- hide advanced options
EXEC sp_configure 'show advanced options', 0
GO
RECONFIGURE
GO


EXEC msdb.dbo.sp_send_dbmail
    @profile_name = 'Adventure Works Administrator',
    @recipients = 'mikivan1980@mail.ru',
    @body = 'The stored procedure finished successfully.',
    @subject = 'Automated Success Message';




