/*
  Before work with script do set manual transaction mode.
*/
-- =====================================================================================================================
begin transaction
      isolation level repeatable read;

select now(), pg_backend_pid(), txid_current();

create table tb1(f int);
create table tb2(f int);

commit;

-- =====================================================================================================================
-- dbeaver: SQL Error [25P01]: ERROR: ROLLBACK TO SAVEPOINT can only be used in transaction blocks
-- if for this script execute by JetBrains: [3B001] ERROR: savepoint "del" does not exist
-- then go Settings -> Database -> Query Execution -> Execute [Ctrl+Enter] and
-- set property <For selection execute> as - Exactly as one statement
begin transaction
      isolation level repeatable read;

select now(), pg_backend_pid(), txid_current()

delete from tb1;

savepoint del;

  begin transaction
      isolation level repeatable read;

    insert into tb1 values(1);
    insert into tb2 values(2);

  commit;

insert into tb2 values(3);

rollback to savepoint del;

insert into tb2 values(4);

commit;

select * from tb1;
select * from tb2;

-- =====================================================================================================================
begin transaction;

select now(), pg_backend_pid(), txid_current();

drop table transaction_info;

create table transaction_info
             (
              txid int,
              txid_current int,
              now timestamp,
              pid int
             );
commit;

delete from transaction_info;
delete from tb2;
commit;


begin transaction;

  insert into transaction_info values (1, txid_current(), now(), pg_backend_pid() );
  --select xmin, xmax, * from transaction_info;

  delete from tb1;

savepoint tr1;
begin transaction;

  insert into transaction_info values (2, txid_current(), now(), pg_backend_pid() );
    --select xmin, xmax, * from transaction_info;

  insert into tb2 values(1);

  insert into transaction_info values (3, txid_current(), now(), pg_backend_pid() );
    --select xmin, xmax, * from transaction_info;

savepoint tr2;
/* после саве начинается неявная транзакция, или можно указать явно тогда неявной не будет.*/
begin transaction;

  insert into transaction_info values (4, txid_current(), now(), pg_backend_pid() );
  --select xmin, xmax, * from transaction_info;

  insert into tb2 values(2);
  insert into tb2 values(3);

  insert into transaction_info values (5, txid_current(), now(), pg_backend_pid() );

rollback to savepoint tr2; -- объемлющая транзакция не задевается.
  /* без саве поинта begin transaction; игнорируется не поднимается новая транзакция когда другая не закончена*/
begin transaction;

  insert into tb2 values(4);

  insert into transaction_info values (6, txid_current(), now(), pg_backend_pid() );

rollback;
  insert into transaction_info values (7, txid_current(), now(), pg_backend_pid() );
commit;


select xmin, xmax, * from transaction_info;
select * from tb2;
commit;

CREATE EXTENSION pageinspect;

select * from heap_page_items(get_raw_page('transaction_info',0));

-- =====================================================================================================================

delete from transaction_info;
delete from tb2;
commit;


begin transaction;
do $$
begin
  insert into transaction_info values (1, txid_current(), now(), pg_backend_pid() );
  --select xmin, xmax, * from transaction_info;

  delete from tb1;

--savepoint tr1;
begin

  insert into transaction_info values (2, txid_current(), now(), pg_backend_pid() );
    --select xmin, xmax, * from transaction_info;

  insert into tb2 values(1);

  insert into transaction_info values (3, txid_current(), now(), pg_backend_pid() );
    --select xmin, xmax, * from transaction_info;

end; --savepoint tr2;
/* после саве начинается неявная транзакция, или можно указать явно тогда неявной не будет.*/
begin

  insert into transaction_info values (4, txid_current(), now(), pg_backend_pid() );
  --select xmin, xmax, * from transaction_info;

  insert into tb2 values(2);
  insert into tb2 values(3);

  insert into transaction_info values (5, txid_current(), now(), pg_backend_pid() );

end; --rollback to savepoint tr2; -- объемлющая транзакция не задевается.
  /* без саве поинта begin transaction; игнорируется не поднимается новая транзакция когда другая не закончена*/
begin

  insert into tb2 values(4);

  insert into transaction_info values (6, txid_current(), now(), pg_backend_pid() );

--rollback;
  insert into transaction_info values (7, txid_current(), now(), pg_backend_pid() );
end;
--commit;

end
$$;

--rollback;
  insert into transaction_info values (8, txid_current(), now(), pg_backend_pid() );
commit;

select xmin, xmax, * from transaction_info;
select * from tb2;
commit;








