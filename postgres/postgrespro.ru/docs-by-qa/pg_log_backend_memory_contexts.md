
```sql

-- Запросить дамп памяти для этого процесса


select pg_log_backend_memory_contexts(229200);

create or replace function check_memory_growth(pid int)
    returns void
as $$
declare
    r record;
begin
    while true
        loop
            raise notice 'pg_log_backend_memory_contexts : ';
            perform pg_log_backend_memory_contexts(pid);
            perform pg_sleep(5);
        end loop;
end;
$$ language plpgsql;




select check_memory_growth(22170);

```


