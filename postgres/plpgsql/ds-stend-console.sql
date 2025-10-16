
select * from pg_proc where proname like 'outer_func';


CREATE OR REPLACE FUNCTION outer_func() RETURNS integer AS $$
BEGIN
RETURN inner_func();
END;
$$ LANGUAGE plpgsql;

CREATE OR REPLACE FUNCTION inner_func() RETURNS integer AS $$
DECLARE
stack text;
BEGIN
GET DIAGNOSTICS stack = PG_CONTEXT;
RAISE NOTICE E'--- Стек вызова ---\n%', stack;
RETURN 1;
END;
$$ LANGUAGE plpgsql;

SELECT outer_func();

select u.Brief,
       lm.HostName,
      -- isnull(sp.program_name, '** session is closed **') as [Application],
       case when sp.pid is null then '** session is closed **'
          else sp.application_name end as "[Application]",
       cast(lm.ProcessID - 1000 as int) as SPID,
       min(lm.InDateTime) as "[First recording time]",
       max(lm.InDateTime) as "[Last recording time]",
       count(1)           as "[Number of records]"
  from tLogMessage lm
 inner join tUser  u   --WITH (NOLOCK index = XPKtUser)
         on lm.UserID = u.UserID
 left join pg_stat_activity sp
       on sp.pid = lm.ProcessID - 1000
--   left join sys.sysprocesses sp
--          on sp.spid = cast(lm.ProcessID - 1000 as int)
 group by u.Brief, lm.HostName,sp.pid,sp.application_name, --sp.program_name,
  lm.ProcessID;


select * from pg_stat_activity ;


select * from tCorpActionIssuer;

select * from pg_proc where proname like 'norm%'; -- 'normalizediffamount'



select * from pg_proc where proname like '%getapi%';

declare cont_var text;

GET DIAGNOSTICS cont_var = PG_CONTEXT;

execute getapiprocessid();



SHOW shared_preload_libraries;



select * from pg_stat_io;




