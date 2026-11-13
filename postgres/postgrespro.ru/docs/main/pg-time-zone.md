
```sql



-- смотрим текущую тайм зону
-- 1
show TIME ZONE;
-- 2
select current_setting('timezone');
-- 3
select
    current_setting('timezone') as timezone_name,
    now()::timestamptz as current_utc_time,
    extract(timezone from now()) / 3600 as offset_hours;
-- 4
select pg_timezone_names.name from pg_timezone_names where name = current_setting('timezone');



CREATE TABLE large_table (
                             id BIGSERIAL PRIMARY KEY,
                             user_id INTEGER NOT NULL,
                             created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    -- Дополнительные поля для реалистичности
                             event_type VARCHAR(50),
                             event_data JSONB,
                             session_id UUID,
                             duration_seconds INTEGER
);

-- Индексы для производительности
CREATE INDEX idx_large_table_user_id ON large_table(user_id);
CREATE INDEX idx_large_table_created_at ON large_table(created_at);
CREATE INDEX idx_large_table_user_created ON large_table(user_id, created_at);

-- Функция для генерации тестовых данных
CREATE OR REPLACE FUNCTION generate_test_data(num_rows INTEGER)
    RETURNS VOID AS $$
DECLARE
    i INTEGER;
    base_date TIMESTAMPTZ := '2024-01-01 00:00:00+00'::TIMESTAMPTZ;
BEGIN
    FOR i IN 1..num_rows LOOP
            INSERT INTO large_table (
                user_id,
                created_at,
                event_type,
                session_id,
                duration_seconds
            ) VALUES (
                         -- user_id от 1 до 1000
                         (i % 1000) + 1,
                         -- created_at в течение 3 месяцев с небольшим random偏移
                         base_date + (random() * INTERVAL '90 days'),
                         -- event_type
                         CASE (i % 5)
                             WHEN 0 THEN 'click'
                             WHEN 1 THEN 'view'
                             WHEN 2 THEN 'purchase'
                             WHEN 3 THEN 'login'
                             ELSE 'logout'
                             END,
                         -- session_id
                         gen_random_uuid(),
                         -- duration_seconds
                         (random() * 3600)::INTEGER
                     );

            -- Прогресс каждые 100000 записей
            IF i % 100000 = 0 THEN
                RAISE NOTICE 'Сгенерировано % записей', i;
            END IF;
        END LOOP;
END;
$$ LANGUAGE plpgsql;

-- Генерация 10 миллионов записей
SELECT generate_test_data(10000);

-- -- Составной индекс для user_id и created_at (для фильтрации)
-- CREATE INDEX idx_large_table_user_created ON large_table(user_id, created_at);
--
-- -- Индекс для created_at (для сортировки)
-- CREATE INDEX idx_large_table_created ON large_table(created_at);
--
-- -- Индекс для выражений (PostgreSQL 14+ поддерживает индексы на выражениях)
-- CREATE INDEX idx_large_table_ny_time ON large_table((created_at AT TIME ZONE 'America/New_York'));
-- CREATE INDEX idx_large_table_london_date ON large_table((DATE(created_at AT TIME ZONE 'Europe/London')));
--

-- Если запрос выполняется часто, можно создать материализованное представление
CREATE MATERIALIZED VIEW large_table_daily_stats AS
SELECT
    user_id,
    created_at AT TIME ZONE 'America/New_York' as ny_time,
    DATE(created_at AT TIME ZONE 'Europe/London') as london_date,
    created_at AT TIME ZONE 'Asia/Tokyo' as tokyo_time,
    ROW_NUMBER() OVER (
        PARTITION BY DATE(created_at AT TIME ZONE 'Europe/London')
        ORDER BY created_at AT TIME ZONE 'Asia/Tokyo'
        ) as rn
FROM large_table;

-- Индексы на материализованном представлении
CREATE INDEX idx_mv_london_date ON large_table_daily_stats(london_date);





-- ОПАСНО: массовая конвертация с разными зонами в оконной функции
SELECT
    user_id,
    created_at AT TIME ZONE 'America/New_York' as ny_time,
    ROW_NUMBER() OVER (
        PARTITION BY DATE(created_at AT TIME ZONE 'Europe/London')
        ORDER BY created_at AT TIME ZONE 'Asia/Tokyo'
        ) as rn
FROM large_table;

-- ОПАСНО: динамическое формирование имен зон
SELECT * FROM generate_series(1, 1000) i
                  CROSS JOIN LATERAL (
    SELECT NOW() AT TIME ZONE (
        CASE i % 3
            WHEN 0 THEN 'Europe/London'
            WHEN 1 THEN 'America/New_York'
            ELSE 'Asia/Tokyo'
            END
        )
    ) t;




-- Установка сессии в конкретный часовой пояс
SET TIME ZONE 'Europe/Moscow';
SET TIME ZONE 'Asia/Vladivostok';
SET TIME ZONE 'America/New_York';

-- Теперь все операции будут использовать этот пояс
SELECT CURRENT_TIMESTAMP;

select current_setting('timezone');


SELECT pg_reload_conf();
```


```sql


-- Включить расширенную отладку памяти (если есть патчи)
SET debug_memory_usage = on;

-- Установить пользовательский файл аббревиатур
SET timezone_abbreviations = 'tzleaktest.conf';


-- Многократно перезагружаем конфигурацию
DO $$
    BEGIN
        FOR i IN 1..1000000 LOOP
                PERFORM pg_reload_conf();
                -- Небольшая задержка, чтобы процесс успел отработать
                PERFORM pg_sleep(0.1);
            END LOOP;
    END;
$$;


SELECT * FROM pg_stat_activity WHERE query LIKE '%reload%';
SELECT pg_size_pretty(pg_total_relation_size('pg_tablespace'));



show work_mem;
show temp_buffers;

select current_setting('work_mem');

-- Уменьшить work_mem, чтобы принудить к сбросу на диск
SET work_mem = '64kB';
SET temp_buffers = '800kB';

-- Выполнить запрос с большим количеством строк
-- Ожидать segmentation fault при обращении к last_history_line

drop table if exists person_base;
drop table if exists person_base_data;

create table if not exists person_base (id bigint, disc text);

create table if not exists person_base_data (
  person_fl_id bigint,
  history_line bigint,
  type_code text,
  doc_date date
);

-- Много строк для одного person_fl_id (например, 10 000+) + 100000000 + 100000000 + 100000000

insert into person_base
select id, md5(random()::text)
  from generate_series(1, 1000) as p(id);

insert into person_base_data
select 1,
       generate_series(1, 1000),
       'type' || (random()*10)::int,
       (now() - ((random() * 365)::int || ' days')::interval)::date;


select count(*)
  from person_base as fl(id)
  join lateral (
                select first_value(type_code) over(order by history_line) type_code,
                       min(history_line) over () first_history_line,
                       max(history_line) over () last_history_line,
                       first_value(doc_date) over(order by history_line) doc_date,
                       history_line = max(history_line) over () as is_last
                  from person_base_data
                 where person_fl_id = fl.id
               ) pbdp on true;

-- Можно проверить что что то из conf не может быть применено
select * from pg_file_settings where error is not null;


select pg_settings_get_flags('huge_page_size');



select *;

```