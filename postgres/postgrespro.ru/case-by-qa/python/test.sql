create table report (stmt text, is_valid bool);

select * from pg_available_extensions;

select * from pg_extension;

create or replace function is_valid(create_sql text, insert_sql text)
    returns boolean as $$
begin
    -- пытаемся выполнить explain
    execute 'explain ' || create_sql;
    execute 'insert into report select ''' || create_sql || ' '', true';
    execute create_sql;
    execute insert_sql;
    return true;
exception
    when others then
        execute 'insert into report select ''' || create_sql || ' '', false';
        return false;
end;
$$ language plpgsql;