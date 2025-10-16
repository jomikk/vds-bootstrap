
-- ms sql
-- select convert( smalldatetime, datename( yy, getdate() ) + datename( mm, getdate() ) + datename( dd, getdate() ) )

-- pg
select to_char(current_date,'YY')||to_char(current_date,'MM')||to_char(current_date,'DD');


-- Создаем домен в upcase приводится к нижнему регистру и поиск только по нижнему
create domain DSACC_SWIFT as char(35) not null default '';

select * from pg_type where typname = 'dsacc_swift';

-- в ms sql приведение типа вызовет ошибку: Type DSACC_SWIFT is not a defined system type.
-- в pg ошибки нет.
select cast(1234 as DSACC_SWIFT);



create type test as (a DSACC_SWIFT);


do language plpgsql
$$
declare
  a DSACC_SWIFT = '123';
begin

end
$$;


