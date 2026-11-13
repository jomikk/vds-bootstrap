
select pg_backend_pid();

select val from test where info='test';

update test
   set val = pg_backend_pid()
 where id < 100000;


