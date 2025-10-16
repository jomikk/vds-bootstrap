-- DBL_DISABLE

go

DCL_PROC_BEGIN(tmpdroptype)
              @Param  varchar(30)
              
as
__BEGIN_PROCEDURE__(tmpdroptype)
  M_FORCEPLAN
  declare @NAME1  Varchar(30)

  __DECLARE_CURSOR__(sysTyp_Cur)
     select distinct st.name
       from sysobjects so
      inner join systypes st
              on st.tdefault = so.id
      where so.type = 'D'
        and so.name = @Param

     open sysTyp_Cur
     fetch sysTyp_Cur into @NAME1
     while ( __FETCH_STATUS__ = 0)
     begin
       exec sp_droptype @NAME1
       fetch sysTyp_Cur into @NAME1
     end
     __DEALLOCATE_CURSOR__ sysTyp_Cur

__END_PROCEDURE__(tmpdroptype)

go

X_ANYMODE(tmpdroptype)

go





 declare @NAME1  Varchar(30),
         @strSQL NVARCHAR(255)
         
 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select *
                from sysobjects
               where type = 'D'
                 and name = 'EMPTY_STR')
   begin
   
     exec tmpdroptype 'EMPTY_STR'
      
     drop default EMPTY_STR
   end
 end

 select @strSQL = 'create default  EMPTY_STR                      AS '''''


 
 if not exists (select 1
                  from sysobjects
                 where type = 'D'
                   and name = 'EMPTY_STR')
   exec (@strSQL)
   

go

 declare @NAME1  Varchar(30),
         @strSQL NVARCHAR(255)
         
 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
                from sysobjects
               where type = 'D'
                 and name = 'HASH_STR')
   begin
   
     exec tmpdroptype 'HASH_STR'
      
     drop default HASH_STR
   end
 end

 select @strSQL = 'create default  HASH_STR                       AS ''%'''


 
 if not exists (select 1
                  from sysobjects
                 where type = 'D'
                   and name = 'HASH_STR')
   exec (@strSQL)
   

go

 declare @NAME1  Varchar(30),
         @strSQL NVARCHAR(255)
         
 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
                from sysobjects
               where type = 'D'
                 and name = 'ONE')
   begin
   
     exec tmpdroptype 'ONE'
      
     drop default ONE
   end
 end

 select @strSQL = 'create default  ONE                            AS 1'


 
 if not exists (select 1
                  from sysobjects
                 where type = 'D'
                   and name = 'ONE')
   exec (@strSQL)
   

go

 declare @NAME1  Varchar(30),
         @strSQL NVARCHAR(255)
         
 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
                from sysobjects
               where type = 'D'
                 and name = 'TODAY')
   begin
   
     exec tmpdroptype 'TODAY'
      
     drop default TODAY
   end
 end

 select @strSQL = 'create default  TODAY                          AS convert( smalldatetime, datename( yy, getdate() ) + datename( mm, getdate() ) + datename( dd, getdate() ) )'


 
 if not exists (select 1
                  from sysobjects
                 where type = 'D'
                   and name = 'TODAY')
   exec (@strSQL)
   

go

 declare @NAME1  Varchar(30),
         @strSQL NVARCHAR(255)
         
 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
                from sysobjects
               where type = 'D'
                 and name = 'ZERO_DATE')
   begin
   
     exec tmpdroptype 'ZERO_DATE'
      
     drop default ZERO_DATE
   end
 end

 select @strSQL = 'create default  ZERO_DATE                      AS ''19000101'''


 
 if not exists (select 1
                  from sysobjects
                 where type = 'D'
                   and name = 'ZERO_DATE')
   exec (@strSQL)
   

go

 declare @NAME1  Varchar(30),
         @strSQL NVARCHAR(255)
         
 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
                from sysobjects
               where type = 'D'
                 and name = 'ZERO_STR')
   begin
   
     exec tmpdroptype 'ZERO_STR'
      
     drop default ZERO_STR
   end
 end

 select @strSQL = 'create default  ZERO_STR                       AS ''         0'''


 
 if not exists (select 1
                  from sysobjects
                 where type = 'D'
                   and name = 'ZERO_STR')
   exec (@strSQL)
   

go

 declare @NAME1  Varchar(30),
         @strSQL NVARCHAR(255)
         
 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
                from sysobjects
               where type = 'D'
                 and name = 'ZERO')
   begin
   
     exec tmpdroptype 'ZERO'
      
     drop default ZERO
   end
 end

 select @strSQL = 'create default  ZERO                           AS 0'


 
 if not exists (select 1
                  from sysobjects
                 where type = 'D'
                   and name = 'ZERO')
   exec (@strSQL)
   

go

 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DAY')

   exec sp_droptype 'DAY'

   exec sp_addtype DAY, "smalldatetime", "NOT NULL"
   exec sp_bindefault TODAY, DAY
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DAY')
   begin
     exec sp_addtype DAY, "smalldatetime", "NOT NULL"
     exec sp_bindefault TODAY, DAY
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DAY", ' +
                  '@RealTypeName = ' + '"smalldatetime"'
         )
 end
   
go


select DB_NAME()

 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSACC_SWIFT')

   exec sp_droptype 'DSACC_SWIFT'

   exec sp_addtype DSACC_SWIFT, "char(35)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSACC_SWIFT
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSACC_SWIFT')
   begin
     exec sp_addtype DSACC_SWIFT, "char(35)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSACC_SWIFT
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSACC_SWIFT", ' +
                  '@RealTypeName = ' + '"char(35)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSACCNUMBER')

   exec sp_droptype 'DSACCNUMBER'

   exec sp_addtype DSACCNUMBER, "char(25)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSACCNUMBER
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSACCNUMBER')
   begin
     exec sp_addtype DSACCNUMBER, "char(25)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSACCNUMBER
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSACCNUMBER", ' +
                  '@RealTypeName = ' + '"char(25)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSACCNUMBER35')

   exec sp_droptype 'DSACCNUMBER35'

   exec sp_addtype DSACCNUMBER35, "varchar(35)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSACCNUMBER35
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSACCNUMBER35')
   begin
     exec sp_addtype DSACCNUMBER35, "varchar(35)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSACCNUMBER35
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSACCNUMBER35", ' +
                  '@RealTypeName = ' + '"varchar(35)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSACCNUMVAR')

   exec sp_droptype 'DSACCNUMVAR'

   exec sp_addtype DSACCNUMVAR, "varchar(25)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSACCNUMVAR
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSACCNUMVAR')
   begin
     exec sp_addtype DSACCNUMVAR, "varchar(25)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSACCNUMVAR
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSACCNUMVAR", ' +
                  '@RealTypeName = ' + '"varchar(25)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSBIC')

   exec sp_droptype 'DSBIC'

   exec sp_addtype DSBIC, "varchar(15)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSBIC
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSBIC')
   begin
     exec sp_addtype DSBIC, "varchar(15)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSBIC
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSBIC", ' +
                  '@RealTypeName = ' + '"varchar(15)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSBIGMONEY')

   exec sp_droptype 'DSBIGMONEY'

   exec sp_addtype DSBIGMONEY, "numeric(28,10)", "NOT NULL"
   exec sp_bindefault ZERO, DSBIGMONEY
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSBIGMONEY')
   begin
     exec sp_addtype DSBIGMONEY, "numeric(28,10)", "NOT NULL"
     exec sp_bindefault ZERO, DSBIGMONEY
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSBIGMONEY", ' +
                  '@RealTypeName = ' + '"numeric(28,10)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSBIT0')

   exec sp_droptype 'DSBIT0'

   exec sp_addtype DSBIT0, "bit", "NOT NULL"
   exec sp_bindefault ZERO, DSBIT0
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSBIT0')
   begin
     exec sp_addtype DSBIT0, "bit", "NOT NULL"
     exec sp_bindefault ZERO, DSBIT0
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSBIT0", ' +
                  '@RealTypeName = ' + '"bit"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSBIT1')

   exec sp_droptype 'DSBIT1'

   exec sp_addtype DSBIT1, "bit", "NOT NULL"
   exec sp_bindefault ONE, DSBIT1
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSBIT1')
   begin
     exec sp_addtype DSBIT1, "bit", "NOT NULL"
     exec sp_bindefault ONE, DSBIT1
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSBIT1", ' +
                  '@RealTypeName = ' + '"bit"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSBRIEFNAME')

   exec sp_droptype 'DSBRIEFNAME'

   exec sp_addtype DSBRIEFNAME, "char(10)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSBRIEFNAME
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSBRIEFNAME')
   begin
     exec sp_addtype DSBRIEFNAME, "char(10)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSBRIEFNAME
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSBRIEFNAME", ' +
                  '@RealTypeName = ' + '"char(10)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSBRIEFVAR')

   exec sp_droptype 'DSBRIEFVAR'

   exec sp_addtype DSBRIEFVAR, "varchar(10)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSBRIEFVAR
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSBRIEFVAR')
   begin
     exec sp_addtype DSBRIEFVAR, "varchar(10)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSBRIEFVAR
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSBRIEFVAR", ' +
                  '@RealTypeName = ' + '"varchar(10)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSCOMMENT')

   exec sp_droptype 'DSCOMMENT'

   exec sp_addtype DSCOMMENT, "varchar(255)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSCOMMENT
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSCOMMENT')
   begin
     exec sp_addtype DSCOMMENT, "varchar(255)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSCOMMENT
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSCOMMENT", ' +
                  '@RealTypeName = ' + '"varchar(255)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSCOMMENT300')

   exec sp_droptype 'DSCOMMENT300'

   exec sp_addtype DSCOMMENT300, "varchar(300)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSCOMMENT300
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSCOMMENT300')
   begin
     exec sp_addtype DSCOMMENT300, "varchar(300)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSCOMMENT300
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSCOMMENT300", ' +
                  '@RealTypeName = ' + '"varchar(300)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSCOMMENTC')

   exec sp_droptype 'DSCOMMENTC'

   exec sp_addtype DSCOMMENTC, "char(255)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSCOMMENTC
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSCOMMENTC')
   begin
     exec sp_addtype DSCOMMENTC, "char(255)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSCOMMENTC
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSCOMMENTC", ' +
                  '@RealTypeName = ' + '"char(255)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSDATETIME')

   exec sp_droptype 'DSDATETIME'

   exec sp_addtype DSDATETIME, "datetime", "NOT NULL"
   exec sp_bindefault ZERO_DATE, DSDATETIME
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSDATETIME')
   begin
     exec sp_addtype DSDATETIME, "datetime", "NOT NULL"
     exec sp_bindefault ZERO_DATE, DSDATETIME
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSDATETIME", ' +
                  '@RealTypeName = ' + '"datetime"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSDAY_STR')

   exec sp_droptype 'DSDAY_STR'

   exec sp_addtype DSDAY_STR, "char(8)", "NOT NULL"
   exec sp_bindefault ZERO_DATE, DSDAY_STR
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSDAY_STR')
   begin
     exec sp_addtype DSDAY_STR, "char(8)", "NOT NULL"
     exec sp_bindefault ZERO_DATE, DSDAY_STR
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSDAY_STR", ' +
                  '@RealTypeName = ' + '"char(8)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSDEPHASH')

   exec sp_droptype 'DSDEPHASH'

   exec sp_addtype DSDEPHASH, "char(120)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSDEPHASH
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSDEPHASH')
   begin
     exec sp_addtype DSDEPHASH, "char(120)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSDEPHASH
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSDEPHASH", ' +
                  '@RealTypeName = ' + '"char(120)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSFIELDNAME')

   exec sp_droptype 'DSFIELDNAME'

   exec sp_addtype DSFIELDNAME, "char(30)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSFIELDNAME
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSFIELDNAME')
   begin
     exec sp_addtype DSFIELDNAME, "char(30)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSFIELDNAME
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSFIELDNAME", ' +
                  '@RealTypeName = ' + '"char(30)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSFIELDNAMEVAR')

   exec sp_droptype 'DSFIELDNAMEVAR'

   exec sp_addtype DSFIELDNAMEVAR, "varchar(30)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSFIELDNAMEVAR
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSFIELDNAMEVAR')
   begin
     exec sp_addtype DSFIELDNAMEVAR, "varchar(30)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSFIELDNAMEVAR
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSFIELDNAMEVAR", ' +
                  '@RealTypeName = ' + '"varchar(30)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSFLOAT')

   exec sp_droptype 'DSFLOAT'

   exec sp_addtype DSFLOAT, "float", "NOT NULL"
   exec sp_bindefault ZERO, DSFLOAT
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSFLOAT')
   begin
     exec sp_addtype DSFLOAT, "float", "NOT NULL"
     exec sp_bindefault ZERO, DSFLOAT
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSFLOAT", ' +
                  '@RealTypeName = ' + '"float"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSFORMCLASS')

   exec sp_droptype 'DSFORMCLASS'

   exec sp_addtype DSFORMCLASS, "char(50)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSFORMCLASS
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSFORMCLASS')
   begin
     exec sp_addtype DSFORMCLASS, "char(50)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSFORMCLASS
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSFORMCLASS", ' +
                  '@RealTypeName = ' + '"char(50)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSFULLNAME')

   exec sp_droptype 'DSFULLNAME'

   exec sp_addtype DSFULLNAME, "char(60)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSFULLNAME
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSFULLNAME')
   begin
     exec sp_addtype DSFULLNAME, "char(60)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSFULLNAME
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSFULLNAME", ' +
                  '@RealTypeName = ' + '"char(60)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSHASH')

   exec sp_droptype 'DSHASH'

   exec sp_addtype DSHASH, "varchar(120)", "NOT NULL"
   exec sp_bindefault HASH_STR, DSHASH
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSHASH')
   begin
     exec sp_addtype DSHASH, "varchar(120)", "NOT NULL"
     exec sp_bindefault HASH_STR, DSHASH
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSHASH", ' +
                  '@RealTypeName = ' + '"varchar(120)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSIDENTIFIER')

   exec sp_droptype 'DSIDENTIFIER'

   exec sp_addtype DSIDENTIFIER, "numeric(15,0)", "NOT NULL"
   exec sp_bindefault ZERO, DSIDENTIFIER
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSIDENTIFIER')
   begin
     exec sp_addtype DSIDENTIFIER, "numeric(15,0)", "NOT NULL"
     exec sp_bindefault ZERO, DSIDENTIFIER
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSIDENTIFIER", ' +
                  '@RealTypeName = ' + '"numeric(15,0)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSIDENTNAME')

   exec sp_droptype 'DSIDENTNAME'

   exec sp_addtype DSIDENTNAME, "char(30)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSIDENTNAME
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSIDENTNAME')
   begin
     exec sp_addtype DSIDENTNAME, "char(30)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSIDENTNAME
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSIDENTNAME", ' +
                  '@RealTypeName = ' + '"char(30)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSINDEXHASH')

   exec sp_droptype 'DSINDEXHASH'

   exec sp_addtype DSINDEXHASH, "char(80)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSINDEXHASH
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSINDEXHASH')
   begin
     exec sp_addtype DSINDEXHASH, "char(80)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSINDEXHASH
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSINDEXHASH", ' +
                  '@RealTypeName = ' + '"char(80)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSINT_KEY_ONE')

   exec sp_droptype 'DSINT_KEY_ONE'

   exec sp_addtype DSINT_KEY_ONE, "int", "NOT NULL"
   exec sp_bindefault ONE, DSINT_KEY_ONE
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSINT_KEY_ONE')
   begin
     exec sp_addtype DSINT_KEY_ONE, "int", "NOT NULL"
     exec sp_bindefault ONE, DSINT_KEY_ONE
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSINT_KEY_ONE", ' +
                  '@RealTypeName = ' + '"int"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSINT_KEY')

   exec sp_droptype 'DSINT_KEY'

   exec sp_addtype DSINT_KEY, "int", "NOT NULL"
   exec sp_bindefault ZERO, DSINT_KEY
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSINT_KEY')
   begin
     exec sp_addtype DSINT_KEY, "int", "NOT NULL"
     exec sp_bindefault ZERO, DSINT_KEY
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSINT_KEY", ' +
                  '@RealTypeName = ' + '"int"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSLABEL')

   exec sp_droptype 'DSLABEL'

   exec sp_addtype DSLABEL, "varchar(80)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSLABEL
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSLABEL')
   begin
     exec sp_addtype DSLABEL, "varchar(80)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSLABEL
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSLABEL", ' +
                  '@RealTypeName = ' + '"varchar(80)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSMEMO')

   exec sp_droptype 'DSMEMO'

   exec sp_addtype DSMEMO, "varchar(1954)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSMEMO
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSMEMO')
   begin
     exec sp_addtype DSMEMO, "varchar(1954)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSMEMO
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSMEMO", ' +
                  '@RealTypeName = ' + '"varchar(1954)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSMEMO1000')

   exec sp_droptype 'DSMEMO1000'

   exec sp_addtype DSMEMO1000, "varchar(1000)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSMEMO1000
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSMEMO1000')
   begin
     exec sp_addtype DSMEMO1000, "varchar(1000)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSMEMO1000
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSMEMO1000", ' +
                  '@RealTypeName = ' + '"varchar(1000)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSMONEY')

   exec sp_droptype 'DSMONEY'

   exec sp_addtype DSMONEY, "money", "NOT NULL"
   exec sp_bindefault ZERO, DSMONEY
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSMONEY')
   begin
     exec sp_addtype DSMONEY, "money", "NOT NULL"
     exec sp_bindefault ZERO, DSMONEY
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSMONEY", ' +
                  '@RealTypeName = ' + '"money"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSNMEMO')

   exec sp_droptype 'DSNMEMO'

   exec sp_addtype DSNMEMO, "nvarchar(1954)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSNMEMO
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSNMEMO')
   begin
     exec sp_addtype DSNMEMO, "nvarchar(1954)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSNMEMO
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSNMEMO", ' +
                  '@RealTypeName = ' + '"nvarchar(1954)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSNOMINAL')

   exec sp_droptype 'DSNOMINAL'

   exec sp_addtype DSNOMINAL, "numeric(32, 14)", "NOT NULL"
   exec sp_bindefault ZERO, DSNOMINAL
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSNOMINAL')
   begin
     exec sp_addtype DSNOMINAL, "numeric(32, 14)", "NOT NULL"
     exec sp_bindefault ZERO, DSNOMINAL
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSNOMINAL", ' +
                  '@RealTypeName = ' + '"numeric(32, 14)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSNUMBER')

   exec sp_droptype 'DSNUMBER'

   exec sp_addtype DSNUMBER, "char(10)", "NOT NULL"
   exec sp_bindefault ZERO_STR, DSNUMBER
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSNUMBER')
   begin
     exec sp_addtype DSNUMBER, "char(10)", "NOT NULL"
     exec sp_bindefault ZERO_STR, DSNUMBER
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSNUMBER", ' +
                  '@RealTypeName = ' + '"char(10)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSNUMBER12')

   exec sp_droptype 'DSNUMBER12'

   exec sp_addtype DSNUMBER12, "char(12)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSNUMBER12
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSNUMBER12')
   begin
     exec sp_addtype DSNUMBER12, "char(12)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSNUMBER12
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSNUMBER12", ' +
                  '@RealTypeName = ' + '"char(12)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSNUMBER20')

   exec sp_droptype 'DSNUMBER20'

   exec sp_addtype DSNUMBER20, "char(20)", "NOT NULL"
   exec sp_bindefault ZERO_STR, DSNUMBER20
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSNUMBER20')
   begin
     exec sp_addtype DSNUMBER20, "char(20)", "NOT NULL"
     exec sp_bindefault ZERO_STR, DSNUMBER20
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSNUMBER20", ' +
                  '@RealTypeName = ' + '"char(20)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSNUMBER3')

   exec sp_droptype 'DSNUMBER3'

   exec sp_addtype DSNUMBER3, "char(3)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSNUMBER3
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSNUMBER3')
   begin
     exec sp_addtype DSNUMBER3, "char(3)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSNUMBER3
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSNUMBER3", ' +
                  '@RealTypeName = ' + '"char(3)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSNUMBER5')

   exec sp_droptype 'DSNUMBER5'

   exec sp_addtype DSNUMBER5, "char(5)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSNUMBER5
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSNUMBER5')
   begin
     exec sp_addtype DSNUMBER5, "char(5)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSNUMBER5
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSNUMBER5", ' +
                  '@RealTypeName = ' + '"char(5)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSOPERDAY')

   exec sp_droptype 'DSOPERDAY'

   exec sp_addtype DSOPERDAY, "smalldatetime", "NOT NULL"
   exec sp_bindefault ZERO_DATE, DSOPERDAY
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSOPERDAY')
   begin
     exec sp_addtype DSOPERDAY, "smalldatetime", "NOT NULL"
     exec sp_bindefault ZERO_DATE, DSOPERDAY
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSOPERDAY", ' +
                  '@RealTypeName = ' + '"smalldatetime"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSPERCENT')

   exec sp_droptype 'DSPERCENT'

   exec sp_addtype DSPERCENT, "numeric(7,4)", "NOT NULL"
   exec sp_bindefault ZERO, DSPERCENT
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSPERCENT')
   begin
     exec sp_addtype DSPERCENT, "numeric(7,4)", "NOT NULL"
     exec sp_bindefault ZERO, DSPERCENT
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSPERCENT", ' +
                  '@RealTypeName = ' + '"numeric(7,4)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSSMALLINT')

   exec sp_droptype 'DSSMALLINT'

   exec sp_addtype DSSMALLINT, "smallint", "NOT NULL"
   exec sp_bindefault ZERO, DSSMALLINT
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSSMALLINT')
   begin
     exec sp_addtype DSSMALLINT, "smallint", "NOT NULL"
     exec sp_bindefault ZERO, DSSMALLINT
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSSMALLINT", ' +
                  '@RealTypeName = ' + '"smallint"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSSPID')

   exec sp_droptype 'DSSPID'

   exec sp_addtype DSSPID, "numeric(15,0)", "NOT NULL"
   exec sp_bindefault ZERO, DSSPID
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSSPID')
   begin
     exec sp_addtype DSSPID, "numeric(15,0)", "NOT NULL"
     exec sp_bindefault ZERO, DSSPID
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSSPID", ' +
                  '@RealTypeName = ' + '"numeric(15,0)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSSYMBOL')

   exec sp_droptype 'DSSYMBOL'

   exec sp_addtype DSSYMBOL, "char(1)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSSYMBOL
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSSYMBOL')
   begin
     exec sp_addtype DSSYMBOL, "char(1)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSSYMBOL
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSSYMBOL", ' +
                  '@RealTypeName = ' + '"char(1)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSTEXT')

   exec sp_droptype 'DSTEXT'

   exec sp_addtype DSTEXT, "text", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSTEXT
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSTEXT')
   begin
     exec sp_addtype DSTEXT, "text", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSTEXT
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSTEXT", ' +
                  '@RealTypeName = ' + '"text"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSTINYINT')

   exec sp_droptype 'DSTINYINT'

   exec sp_addtype DSTINYINT, "tinyint", "NOT NULL"
   exec sp_bindefault ZERO, DSTINYINT
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSTINYINT')
   begin
     exec sp_addtype DSTINYINT, "tinyint", "NOT NULL"
     exec sp_bindefault ZERO, DSTINYINT
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSTINYINT", ' +
                  '@RealTypeName = ' + '"tinyint"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSUSERNAME')

   exec sp_droptype 'DSUSERNAME'

   exec sp_addtype DSUSERNAME, "char(30)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSUSERNAME
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSUSERNAME')
   begin
     exec sp_addtype DSUSERNAME, "char(30)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSUSERNAME
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSUSERNAME", ' +
                  '@RealTypeName = ' + '"char(30)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSUUID')

   exec sp_droptype 'DSUUID'

   exec sp_addtype DSUUID, "binary(16)", "NOT NULL"
   exec sp_bindefault ZERO, DSUUID
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSUUID')
   begin
     exec sp_addtype DSUUID, "binary(16)", "NOT NULL"
     exec sp_bindefault ZERO, DSUUID
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSUUID", ' +
                  '@RealTypeName = ' + '"binary(16)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSVARFULLNAME')

   exec sp_droptype 'DSVARFULLNAME'

   exec sp_addtype DSVARFULLNAME, "varchar(60)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSVARFULLNAME
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSVARFULLNAME')
   begin
     exec sp_addtype DSVARFULLNAME, "varchar(60)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSVARFULLNAME
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSVARFULLNAME", ' +
                  '@RealTypeName = ' + '"varchar(60)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSVARFULLNAME160')

   exec sp_droptype 'DSVARFULLNAME160'

   exec sp_addtype DSVARFULLNAME160, "varchar(160)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSVARFULLNAME160
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSVARFULLNAME160')
   begin
     exec sp_addtype DSVARFULLNAME160, "varchar(160)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSVARFULLNAME160
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSVARFULLNAME160", ' +
                  '@RealTypeName = ' + '"varchar(160)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSVARFULLNAME40')

   exec sp_droptype 'DSVARFULLNAME40'

   exec sp_addtype DSVARFULLNAME40, "varchar(40)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSVARFULLNAME40
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSVARFULLNAME40')
   begin
     exec sp_addtype DSVARFULLNAME40, "varchar(40)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSVARFULLNAME40
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSVARFULLNAME40", ' +
                  '@RealTypeName = ' + '"varchar(40)"'
         )
 end
   
go


 if UPPER(DB_NAME()) = 'TEMPDB' or UPPER(DB_NAME()) = 'MODEL'
 begin
   if exists (select 1
               from systypes
              where name = 'DSVARINDEX')

   exec sp_droptype 'DSVARINDEX'

   exec sp_addtype DSVARINDEX, "varchar(6)", "NOT NULL"
   exec sp_bindefault EMPTY_STR, DSVARINDEX
 end
 else
 begin
   if not exists (select 1
                    from systypes
                   where name = 'DSVARINDEX')
   begin
     exec sp_addtype DSVARINDEX, "varchar(6)", "NOT NULL"
     exec sp_bindefault EMPTY_STR, DSVARINDEX
   end
   if object_id( 'DsServiceType_Save' ) is not null
     exec( 'exec DsServiceType_Save ' +
                  '@TypeName = ' + '"DSVARINDEX", ' +
                  '@RealTypeName = ' + '"varchar(6)"'
         )
 end
   
go


