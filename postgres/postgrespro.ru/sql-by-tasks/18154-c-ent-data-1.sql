
insert into test select (10000 * random())::int from generate_series(1,10000) as g(id);
