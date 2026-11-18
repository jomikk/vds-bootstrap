CREATE EXTENSION postgres_fdw;

CREATE TYPE shard_meta AS (tag text, version int);

-- Родительская партиционированная таблица
CREATE TABLE async_events (
                              event_id bigint NOT NULL,
                              shard_key int NOT NULL,
                              amount numeric(10, 2),
                              meta shard_meta,
                              created_at timestamptz
) PARTITION BY HASH (shard_key);

-- Генерируем 32 шарда: каждый через отдельный FOREIGN SERVER с async_capable = true
DO $$
DECLARE
    i int;
BEGIN
FOR i IN 0..(32 - 1) LOOP
EXECUTE format(
    'CREATE TABLE remote_events_p%s (
        event_id bigint NOT NULL,
        shard_key int NOT NULL,
        amount numeric(10, 2),
        meta shard_meta,
        created_at timestamptz
    )', i
    );

EXECUTE format(
    'INSERT INTO remote_events_p%s
     SELECT g, %s, (g %% 1000) * 1.5, ROW(''shard_'' || %s, g %% 5)::shard_meta, now()
     FROM generate_series(1, 5000) g', i, i, i
    );

EXECUTE format(
    'CREATE SERVER async_srv_%s FOREIGN DATA WRAPPER postgres_fdw
     OPTIONS (host ''localhost'', dbname ''postgres'', port ''5432'', async_capable ''true'')',
    i);

EXECUTE format(
    'CREATE USER MAPPING FOR CURRENT_USER SERVER async_srv_%s', i
    );

EXECUTE format(
    'CREATE FOREIGN TABLE async_events_p%s PARTITION OF async_events
     FOR VALUES WITH (MODULUS 32, REMAINDER %s)
     SERVER async_srv_%s OPTIONS (table_name ''remote_events_p%s'')',
    i, i, i, i
    );
END LOOP;
END $$;


ANALYZE;

