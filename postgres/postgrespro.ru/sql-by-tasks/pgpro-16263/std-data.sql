select version(), pg_backend_pid();

create table t (id int);

drop table if exists sensor_readings cascade ;

CREATE TABLE sensor_readings (
  device_id integer NOT NULL,
  recorded_at timestamptz NOT NULL DEFAULT now(),
  sensor_type varchar(20) NOT NULL,
  value double precision NOT NULL,
  battery_level smallint
) PARTITION BY RANGE (recorded_at);

-- Создаем партиции по месяцам
CREATE TABLE sensor_readings_2025_11
    PARTITION OF sensor_readings
        FOR VALUES FROM ('2025-11-01') TO ('2025-12-01');

CREATE TABLE sensor_readings_2025_12
    PARTITION OF sensor_readings
        FOR VALUES FROM ('2025-12-01') TO ('2026-01-01');

-- Создаем BRIN индекс на каждой партиции
CREATE INDEX idx_readings_2025_11_brin ON sensor_readings_2025_11
    USING brin (recorded_at, device_id) WITH (pages_per_range = 32);

CREATE INDEX idx_readings_2025_12_brin ON sensor_readings_2025_12
    USING brin (recorded_at, device_id) WITH (pages_per_range = 32);



-- Более быстрая генерация с использованием generate_series
CREATE OR REPLACE FUNCTION generate_iot_data_fast(
    num_devices integer DEFAULT 100,
    days_back integer DEFAULT 30,  -- меньший период для скорости
    interval_minutes integer DEFAULT 5  -- каждые 5 минут
) RETURNS void AS $$
DECLARE
    curr_time timestamptz ;
BEGIN
    curr_time := '2025-12-17'::timestamptz;
    INSERT INTO sensor_readings (device_id, recorded_at, sensor_type, value, battery_level)
    SELECT
        device_id,
        reading_time,
        sensor_type,
        normal_value + anomaly_value as value,
        100 - (row_number() OVER (PARTITION BY device_id) /
               (24.0 * 60 / interval_minutes * days_back * 0.1)) as battery_level
    FROM (
             SELECT
                 d.device_id,
                 t.reading_time,
                 st.sensor_type,
                 -- Нормальное значение + случайный шум
                 20 + random() * 30 as normal_value,
                 -- Аномалии в 5% случаев
                 CASE WHEN random() < 0.05 THEN 50 + random() * 100 ELSE 0 END as anomaly_value
             FROM
                 generate_series(1, num_devices) as d(device_id),
                 generate_series(curr_time - (days_back || ' days')::interval, curr_time, (interval_minutes || ' minutes')::interval) as t(reading_time),
                 (VALUES ('temperature'), ('humidity'), ('pressure'), ('co2')) as st(sensor_type)
         ) as data;
END;
$$ LANGUAGE plpgsql;

-- delete from sensor_readings;

SELECT generate_iot_data_fast(7, 30, 2);

SELECT pg_relation_filepath('idx_readings_2025_11_brin');

SET enable_seqscan = off;

SELECT *
  FROM sensor_readings_2025_11
 WHERE recorded_at = '2025-11-18'
   AND device_id = 1;

UPDATE public.sensor_readings_2025_11
   SET device_id = 2
 WHERE device_id = 1
   AND recorded_at = '2025-11-18 22:46:00.000000 +00:00';

vacuum;

REINDEX INDEX "public"."idx_readings_2025_11_brin";
