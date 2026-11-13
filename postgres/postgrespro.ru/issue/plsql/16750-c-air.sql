
select version();

select * from pg_config;


select * from airplanes;
 
select *
from seats
where airplane_code = 'E70' and fare_conditions = 'Business';

select s.airplane_code,
       string_agg(s.fare_conditions || '(' || s.num || ')', ', ') as fare_conditions
from (select airplane_code, fare_conditions, count(*) ::text as num
      from seats
      group by airplane_code, fare_conditions) s
group by s.airplane_code
order by s.airplane_code;

select count(*)                               airports,
       count(distinct country || ',' || city) cities,
       count(distinct country)                countries
from airports;
 
select airport_code, airport_name, coordinates, timezone
from airports
where country = 'Россия' and city = 'Москва';
 
select r.route_no, a.airport_code, a.airport_name, a.city, a.country, r.days_of_week,
r.duration
from routes r
    join airports a on a.airport_code = r.arrival_airport
where departure_airport = (select airport_code from airports where airport_name = 
'Фьюмичино')
    and validity @> '2025-11-01 00:00:00cet'::timestamptz;
 
select bookings.now();
 
select
    status,
    count(*) as count,
    min(scheduled_departure) as min_scheduled_departure,
    max(scheduled_departure) as max_scheduled_departure
from flights
group by status
order by min_scheduled_departure;
 
select *
from timetable t
where t.departure_airport = 'SVX'
  and t.arrival_airport = 'WUH'
  and t.scheduled_departure > bookings.now()
order by t.scheduled_departure
limit 1;
 
select * from bookings where book_ref = 'JU35I4';
 
select *
from tickets
where book_ref = 'JU35I4';
 
select r.route_no,
    dep.airport_code dep_airport, dep.country dep_country, dep.city dep_city,
    arr.airport_code arr_airport, arr.country arr_country, arr.city arr_city
from segments s
    join flights f on f.flight_id = s.flight_id
    join routes r on r.route_no = f.route_no and r.validity @> f.scheduled_departure
    join airports dep on dep.airport_code = r.departure_airport
    join airports arr on arr.airport_code = r.arrival_airport
where s.ticket_no = '0005433348362'
order by f.scheduled_departure;
 
select f.route_no, f.flight_id, f.status, bp.seat_no, bp.boarding_no, bp.boarding_time
from flights f
    join boarding_passes bp on bp.flight_id = f.flight_id
where bp.ticket_no = '0005433348362'
order by f.scheduled_departure;




