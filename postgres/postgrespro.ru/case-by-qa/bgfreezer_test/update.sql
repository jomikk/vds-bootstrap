with victim as materialized (
    select id from test tablesample system (10)
    where uid_date = date '2099-01-01'
    limit 500 for update skip locked
)
update test as t
   set payload = repeat(md5(clock_timestamp()::text || t.id::text), 16),
       updated_at = clock_timestamp()
  from victim
  where t.uid_date = date '2099-01-01'
    and t.id = victim.id;
