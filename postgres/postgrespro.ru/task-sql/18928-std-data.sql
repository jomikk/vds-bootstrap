
select pg_backend_pid();

create table test (id int, val int, info text);

insert into test (id, val, info)
select g.id, pg_backend_pid(), md5(random()::text) from generate_series(1, 20000) as g(id);




