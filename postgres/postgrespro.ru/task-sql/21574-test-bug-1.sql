
drop table if exists t1;
create table if not exists t1 ( tm timestamp );

do $$
    declare
        p_total_bytes bigint;
        arr int[];
        ctx_rec RECORD;
    begin
        --raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
        FOR ctx_rec IN
            SELECT name, sum(total_bytes) AS total
            FROM pg_backend_memory_contexts
            GROUP BY name
            ORDER BY name
            LOOP
                RAISE NOTICE '% : %', ctx_rec.name, ctx_rec.total;
        END LOOP;
        raise notice '--- 1 ---------------------------------';
        for i in 1 .. 1500000
            loop
                arr := array_append(arr, i);
                begin
                    perform array_length(arr, 1);
                    begin autonomous
                    insert into t1 values (clock_timestamp ());
                    end;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
        raise notice '--- 2 ---------------------------------';
        FOR ctx_rec IN
            SELECT name, sum(total_bytes) AS total
            FROM pg_backend_memory_contexts
            GROUP BY name
            ORDER BY name
            LOOP
                RAISE NOTICE '% : %', ctx_rec.name, ctx_rec.total;
        END LOOP;
        raise notice '--- 3 ---------------------------------';
        -- raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
    end $$;



-- drop table if exists t1;
-- create table if not exists t1 ( tm timestamp );
--
-- do $$
--     declare
--         p_total_bytes bigint;
--         arr int[];
--     begin
--         raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
--         for i in 1 .. 1600000
--             loop
--                 arr := array_append(arr, i);
--                 begin
--                     perform array_length(arr, 1);
--                     begin autonomous
--                     insert into t1 values (clock_timestamp ());
--                     end;
--                 exception
--                     when others then null;
--                 end;
--             end loop;
--         select sum(total_bytes) into p_total_bytes from pg_backend_memory_contexts;
--         raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
--         raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
--     end $$;
