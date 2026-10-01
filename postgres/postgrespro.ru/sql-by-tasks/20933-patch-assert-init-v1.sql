create or replace function public.func_exception() returns void as
$body$
declare
    v_count int;
begin
    select 1 into v_count;
    if v_count > 0 then
        raise exception 'raise exception for func_exception';
    end if;
end
$body$
    language plpgsql;

create or replace function public.func1() returns void as
$body$
begin
    perform public.func_exception();
end
$body$
    language plpgsql;

create or replace function public.func2() returns void as
$body$
begin
    perform public.func1();
end
$body$
    language plpgsql;