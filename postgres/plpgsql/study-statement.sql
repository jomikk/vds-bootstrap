
--- В представлении pg_shmem_allocations показываются блоки памяти, выделенные в основном сегменте общей памяти сервера.
select *
  from pg_catalog.pg_shmem_allocations
 order by "off";

/*
Максимальный размер сегмента задается при компиляции параметром --with-segsize= и по умолчанию равен 1 Гб.
Это значение выбрано для того, чтобы PostgreSQL мог работать на ФС не поддерживающих файлы больше 1 Гб.
Когда объем данных в сегменте превышает заданный порог, создаются сегменты 16393.1, 16393.2 и так далее.

pg_config --configure
*/
select * from pg_config;

show data_directory;

select * from pg_database;

drop table if exists upload;
create unlogged table if not exists upload (item serial, line text);

-- /var/lib/pgsql/pgdata/7542422
-- lrwxrwxrwx 1 postgres postgres 18 Jan 26  2024 /var/lib/pgsql/pgdata -> /db-migrate/pgdata
delete from upload;
copy upload(line) from program 'ls -lSa /db-migrate/pgdata/base/7542422' with (format text, delimiter E'\07');
select * from upload;

select * from pg_class where relfilenode = 47161829;

select 46904836::regclass::name; -- pg_class.oid and cast to type name is len 63 chars





do $$
declare var_Name       mvarchar (160) = 'Общество с ограниченной ответственность "Зима"';
/*
 этот запрос зависает от того что в секции объявления для var_Name1      mvarchar (160) ;
 не указано значение, по доке - значение, которое присваивается переменной при входе в блок.
 Если отсутствует, то переменная инициализируется SQL-значением NULL.
 Видимо эта функция не умеет работать с нулл , уточняйте что там с ней такое.
*/
        var_Name1      mvarchar (160) ;
        var_Name2      mvarchar (160) ;
        var_RegPlace   DSCOMMENT      ;
        var_BirthPlace DSCOMMENT      = 'уфмс Москва';
begin
SELECT dssql.replace(var_Name      , dssql.char_(10), ' '::mvarchar)::mvarchar (160),
       dssql.replace(var_Name1     , dssql.char_(10), ' '::mvarchar)::mvarchar (160),
       dssql.replace(var_Name2     , dssql.char_(10), ' '::mvarchar)::mvarchar (160),
       dssql.replace(var_RegPlace  , dssql.char_(10), ' '::mvarchar)::DSCOMMENT,
       dssql.replace(var_BirthPlace, dssql.char_(10), ' '::mvarchar)::DSCOMMENT
INTO var_Name,
           var_Name1,
           var_Name2,
           var_RegPlace,
           var_BirthPlace;

raise notice 'var_Name       = %', var_Name      ;
raise notice 'var_Name1      = %', var_Name1     ;
raise notice 'var_Name2      = %', var_Name2     ;
raise notice 'var_RegPlace   = %', var_RegPlace  ;
raise notice 'var_BirthPlace = %', var_BirthPlace;
end;$$;


select *
  from pg_catalog.pg_shmem_allocations
 order by "size" desc;


  deallocate prepare test;

  prepare test(mvarchar(160),DSCOMMENT)
      as
      select dssql.replace($1, dssql.char_(10), ' '::mvarchar)::mvarchar (160),
             dssql.replace($2, dssql.char_(10), ' '::mvarchar)::DSCOMMENT;

  execute test('Общество с ограниченной ответственность "Зима"'::mvarchar (160),'уфмс Москва'::DSCOMMENT);

select pg_backend_pid();

select *
  from pg_locks
 order by pid;

commit;

select position('wer' in NULL);


select * from pg_class where oid =12073;
select * from pg_database where oid = 7542422;
--
--VXID становится целью блокировки, когда транзакция удерживает ресурс, необходимый другой транзакции, или когда возникает конфликт блокировок. PostgreSQL использует VXID для внутреннего управления транзакциями и разрешения deadlock'ов.

SELECT
    lock.virtualtransaction AS vxid,
    lock.pid AS blocking_pid,
    blocked.pid AS blocked_pid,
    blocked.virtualtransaction,
 p.*
   -- blocked.query AS blocked_query
FROM pg_locks lock
JOIN pg_locks blocked
ON lock.locktype = blocked.locktype
join  pg_stat_activity  p on p.pid =  blocked.pid
where  lock.virtualtransaction  = '183/40193'
  AND lock.pid != blocked.pid;

    AND lock.DATABASE IS NOT DISTINCT FROM blocked.DATABASE
    AND lock.relation IS NOT DISTINCT FROM blocked.relation
    AND lock.page IS NOT DISTINCT FROM blocked.page
    AND lock.tuple IS NOT DISTINCT FROM blocked.tuple
    AND lock.virtualxid IS NOT DISTINCT FROM blocked.virtualxid
    AND lock.transactionid IS NOT DISTINCT FROM blocked.transactionid
    AND lock.classid IS NOT DISTINCT FROM blocked.classid
    AND lock.objid IS NOT DISTINCT FROM blocked.objid
    AND lock.objsubid IS NOT DISTINCT FROM blocked.objsubid
    AND lock.pid != blocked.pid
WHERE NOT lock.granted;


--- В представлении pg_shmem_allocations показываются блоки памяти, выделенные в основном сегменте общей памяти сервера.
select *
  from pg_catalog.pg_shmem_allocations
 order by off;

select *
  from pg_catalog.pg_prepared_statements
 where name = lower('test');

deallocate prepare test;


do $$
declare
    var_Name       mvarchar (160) = 'Общество с ограниченной ответственность "Зима"';
    var_BirthPlace DSCOMMENT      = 'уфмс Москва';
begin
  --deallocate prepare test;

  prepare test(mvarchar(160),DSCOMMENT) as
      select dssql.replace($1, dssql.char_(100), ' '::mvarchar)::mvarchar (160),
             dssql.replace($2, dssql.char_(10), ' '::mvarchar)::DSCOMMENT;

execute 'execute test(''Word1dddWord2'',''Wooooord1dddWoooooord2'')'
   into var_Name,
        var_BirthPlace;

raise notice 'var_Name       = %', var_Name      ;
raise notice 'var_BirthPlace = %', var_BirthPlace;
end
$$;



do $$
declare
  var1 text = '';
  var2 text = cast(count(1) as text) from townerpayment;
begin
  raise notice 'var1 = %',var1;
  raise notice 'var2 = %',var2;
end;
$$ language 'plpgsql';








