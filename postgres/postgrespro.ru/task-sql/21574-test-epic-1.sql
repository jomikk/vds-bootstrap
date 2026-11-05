drop table if exists t1;
create table if not exists t1 ( tm timestamp );

do
$$
    begin
        raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
        for i in 1..1000 loop
                begin autonomous
                insert into t1 values (clock_timestamp ());
                end;
            end loop;
        raise notice 'TopTransactionContext 2: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
    end;
$$;
