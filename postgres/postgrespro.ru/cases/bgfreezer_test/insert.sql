insert into test (uid_date, payload)
select
  date '2099-01-01',
  repeat(md5(random()::text || g::text), 16)
  from generate_series(1, 500) as g;
