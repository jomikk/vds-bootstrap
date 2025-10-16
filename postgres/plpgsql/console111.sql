
select pg_backend_pid();

select version();

select * from pg_database;

select pg_database_size('imikhaylovskiy');

select * FROM pg_tablespace;

select * from pg_class;

select current_schema();

select * from pg_tables where schemaname = 'public';


drop table if exists sklad;

create table sklad (id serial UNIQUE,
	name text NOT NULL DEFAULT '',
	kolvo int NOT NULL DEFAULT 0,
	price numeric(17,2) NOT NULL DEFAULT 0.0
);

select pg_relation_filepath('sklad');

drop table if exists sales;
create table sales(
	id serial PRIMARY KEY,
	kolvo int NOT NULL DEFAULT 0,
	summa numeric(17,2) NOT NULL DEFAULT 0.0,
	fk_skladID int references sklad(id) ON DELETE CASCADE,
	salesDate date
);

select * from sales;

insert into sklad(name) values ('apple');

insert into sklad(name) values ('banana'),('banana2');
insert into sales(fk_skladID) values (2);
--insert into sales(id, fk_skladID) values (1, 2);
insert into sklad(name) values ('apple2');
insert into sklad(name) values ('pineapple') returning *;

begin;
select * from sklad;


select * from sales;
commit;

-- try on conflict
insert into sklad(id,name) values (1,'banana')
on conflict (id) do update set name=excluded.name || ';' || sklad.name;

update sklad set kolvo = 1 where id = 1;
select * from sklad;
update sklad set kolvo = 2;

select * from sales;


select pg_current_wal_insert_lsn();

select pg_walfile_name('0/19B98D8');



select pg_advisory_lock( hashtext('test'));


select pg_advisory_unlock( hashtext('test'));
