


select battery_level, count(*) as n
from sensor_readings_2025_11
group by battery_level;

update sensor_readings_2025_11
set battery_level = 83,
    sensor_type = 'test'
where battery_level = 83;



