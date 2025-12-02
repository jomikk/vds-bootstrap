ALTER TABLE accounts DROP PARTITION accounts_1;
ALTER TABLE accounts DROP PARTITION accounts_2;
       
drop table IF EXISTS accounts_1_local;
drop table IF EXISTS accounts_2_local;
drop table IF EXISTS accounts;
CREATE USER MAPPING FOR jomikk SERVER loopback OPTIONS (user 'jomikk');
create table accounts (accountid text , balance numeric not null) PARTITION BY HASH(accountid);
create table accounts_1_local (accountid text , balance numeric not null);
create table accounts_2_local (accountid text , balance numeric not null);
create foreign table accounts_1 partition of accounts
   for values with (modulus 2, remainder 0)
server loopback options (table_name 'accounts_1_local');
create foreign table accounts_2 partition of accounts
   for values with (modulus 2, remainder 1)
server loopback options (table_name 'accounts_2_local');
insert into accounts values ('checking', 600), ('savings', 600);
-- (crash) ---
update accounts a1 set balance = 1 from accounts_2 a2 where a1.accountid > a2.accountid;
