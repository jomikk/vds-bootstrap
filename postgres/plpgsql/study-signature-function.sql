

create function f(int,int, out int, out int)
as
$$
begin
  $3 = $1 + $2;
  $4 = $1 * $2;
end;
$$
language 'plpgsql';


select * from f(2,3);

select pg_backend_pid();




