drop table if exists t1;
create table if not exists t1 ( tm timestamp );

do $$
    declare
        p_total_bytes bigint;
        arr int[];
    begin
        raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
        for i in 1 .. 1200000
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
        raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
    end $$;

drop table if exists t1;
create table if not exists t1 ( tm timestamp );

do $$
    declare
        p_total_bytes bigint;
        arr int[];
    begin
        raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
        for i in 1 .. 1400000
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
        raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
    end $$;

drop table if exists t1;
create table if not exists t1 ( tm timestamp );

do $$
    declare
        p_total_bytes bigint;
        arr int[];
    begin
        raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
        for i in 1 .. 1600000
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
        raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
    end $$;

drop table if exists t1;
create table if not exists t1 ( tm timestamp );

do $$
    declare
        p_total_bytes bigint;
        arr int[];
    begin
        raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
        for i in 1 .. 1800000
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
        raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
    end $$;

drop table if exists t1;
create table if not exists t1 ( tm timestamp );

do $$
    declare
        p_total_bytes bigint;
        arr int[];
    begin
        raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
        for i in 1 .. 2000000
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
        raise notice 'TopTransactionContext 1: %', sum (total_bytes) from pg_backend_memory_contexts where name = 'TopTransactionContext';
    end $$;
