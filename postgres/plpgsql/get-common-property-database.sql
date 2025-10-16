
select version(),
       pg_backend_pid(),
       pg_postmaster_start_time(),
       inet_client_addr(),
       inet_server_port(),
       current_user,
       current_database();


-- run v17 but is - ? PostgreSQL 16.1, compiled by Visual C++ build 1937, 64-bit

CREATE TABLE copy_test(id INT, NAME varchar(8));

select * from copy_test;


COPY copy_test FROM E'C:\\pg.develop\\pgsql\\bin\\sample_data2.csv' DELIMITER ',' csv header encoding 'UTF8';;

COPY copy_test FROM E'C:/pg.develop/pgsql/bin/sample_data2.csv' DELIMITER ',' csv header encoding 'UTF8';;



copy copy_test to E'C:\\pg.develop\\pgsql\\bin\\sample_data2.csv' delimiter ',' csv header encoding 'UTF8';


create table rti_data(id serial, line varchar(2000));

-- Replace into C:/pg.develop/Task_share_new-TP2024-10-16-13h44m14s038.rti newline on unix style E'\b'
COPY rti_data (line) FROM E'C:/pg.develop/Task_share_new-TP2024-10-16-13h44m14s038.rti' with (format text, delimiter E'\b', encoding 'win1251');




select * from rti_data

