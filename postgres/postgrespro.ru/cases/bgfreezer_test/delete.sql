with victim as materialized (
    select id
    from test tablesample system (10)
    where uid_date = date '2099-01-01'
    limit 250
        for update skip locked
)
delete from test as t
    using victim
where t.uid_date = date '2099-01-01'
  and t.id = victim.id;

