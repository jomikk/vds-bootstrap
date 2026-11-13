select version(), pg_backend_pid();

create table t (id int);

drop table if exists sensor_readings cascade ;

create table sensor_readings (
  device_id integer not null,
  recorded_at timestamptz not null default now(),
  sensor_type varchar(20) not null,
  value double precision not null,
  battery_level smallint
) partition by range (recorded_at);

-- создаем партиции по месяцам
create table sensor_readings_2025_11
    partition of sensor_readings
        for values from ('2025-11-01') to ('2025-12-01');

create table sensor_readings_2025_12
    partition of sensor_readings
        for values from ('2025-12-01') to ('2026-01-01');

-- создаем brin индекс на каждой партиции
create index idx_readings_2025_11_brin on sensor_readings_2025_11
    using brin (recorded_at, device_id) with (pages_per_range = 32);

create index idx_readings_2025_12_brin on sensor_readings_2025_12
    using brin (recorded_at, device_id) with (pages_per_range = 32);



create or replace function generate_iot_data_fast(
    num_devices integer default 100,
    days_back integer default 30,
    interval_minutes integer default 5
) returns void as $$
declare
    curr_time timestamptz ;
begin
    curr_time := '2025-12-17'::timestamptz;
    insert into sensor_readings (device_id, recorded_at, sensor_type, value, battery_level)
    select
        device_id,
        reading_time,
        sensor_type,
        normal_value + anomaly_value as value,
        100 - (row_number() over (partition by device_id) /
               (24.0 * 60 / interval_minutes * days_back * 0.1)) as battery_level
    from (
             select
                 d.device_id,
                 t.reading_time,
                 st.sensor_type,
                 -- нормальное значение + случайный шум
                 20 + random() * 30 as normal_value,
                 -- аномалии в 5% случаев
                 case when random() < 0.05 then 50 + random() * 100 else 0 end as anomaly_value
             from
                 generate_series(1, num_devices) as d(device_id),
                 generate_series(curr_time - (days_back || ' days')::interval, curr_time, (interval_minutes || ' minutes')::interval) as t(reading_time),
                 (values ('temperature'), ('humidity'), ('pressure'), ('co2')) as st(sensor_type)
         ) as data;
end;
$$ language plpgsql;

-- delete from sensor_readings;

select generate_iot_data_fast(7, 30, 2);

select pg_relation_filepath('idx_readings_2025_11_brin');

set enable_seqscan = off;

select *
  from sensor_readings_2025_11
 where recorded_at = '2025-11-18'
   and device_id = 1;

update sensor_readings_2025_11
   set device_id = 2
 where device_id = 1
   and recorded_at = '2025-11-18 22:46:00.000000 +00:00';

vacuum;

reindex index "public"."idx_readings_2025_11_brin";
