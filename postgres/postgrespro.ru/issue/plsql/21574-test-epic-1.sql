drop table if exists t1;
create table if not exists t1 ( tm timestamp );

do
$$
    begin
        raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
        for i in 1..1000000 loop
                begin autonomous
                insert into t1 values (clock_timestamp ());
                end;
            end loop;
        raise notice 'TopTransactionContext 2: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
    end;
$$;

do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    -- разные подтранзакции с разными parentSubid
                    perform 1;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;

do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    begin
                        null;
                    exception
                        when others then null;
                    end;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;


do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    -- Каждая итерация создает разные данные
                    perform set_config('my.var', i::text, false);
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;

do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    begin
                        null;
                    exception
                        when others then null;
                    end;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;


do $$
    declare
        p_total_bytes bigint;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    -- Каждый раз новая подтранзакция с новым ID
                    savepoint sp;
                    release savepoint sp;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;

do $$
    declare
        p_total_bytes bigint;
        arr int[];
    begin
        for i in 1 .. 2000000
            loop
                arr := array_append(arr, i);  -- растет массив
                begin
                    perform array_length(arr, 1);
                    begin autonomous
                      insert into t1 values (clock_timestamp ());
                    end;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;


do $$
    declare
        p_total_bytes bigint;
        dummy text;
    begin
        for i in 1 .. 2000000
            loop
                begin
                    -- Каждый раз новый "уникальный" контекст
                    perform pg_backend_pid();  -- просто запрос
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;


do $$
    declare
        p_total_bytes bigint;
    begin
        create temp table test_undo (id int primary key);
        for i in 1 .. 20000
            loop
                begin
                    insert into test_undo values (i);
                    update test_undo set id = id + 100000;
                    delete from test_undo;
                exception
                    when others then null;
                end;
            end loop;
        select sum(total_bytes) into p_total_bytes
        from pg_backend_memory_contexts;
        raise notice 'total_bytes = %', pg_size_pretty(p_total_bytes);
    end $$;
