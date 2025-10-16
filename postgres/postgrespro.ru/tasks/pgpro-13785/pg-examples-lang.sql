
drop table if exists configure;

create table configure
(
    id int default 1,
    nms int default 0,   -- Количество имен
    tys int default 0,   -- Количество игрушек
    prn int default 0,   -- Количество родителей
    cld int default 0,   -- Среднее количество детей у одного родителя
    constraint configure_check check ( id = 1 )
);

insert into configure(nms, tys, prn, cld) values (200,2000, 150000, 500);

-- ++++++++++++++++++++++++++++++++++++++++++++++

drop table if exists toys cascade ;

create table toys
(
    toy serial primary key,
    code varchar(8),
    cost decimal(32,2)
);

create or replace function get_code()
    returns varchar(8) AS $$
begin
return upper(substring(gen_random_uuid()::text from 28 for 8 )::varchar(8));
end
$$ LANGUAGE plpgsql;

create or replace function get_cost()
    returns decimal(32,2) AS $$
begin
return (random() * 1000)::decimal(32,2);
end
$$ LANGUAGE plpgsql;

insert into toys (code, cost)
select  get_code(), get_cost()
from generate_series(1, (select tys from configure));

select * from toys;

-- ++++++++++++++++++++++++++++++++++++++++++++++

drop table if exists names cascade ;

create table names
(
    name serial primary key,
    label varchar(36)
);

create or replace function get_label()
    returns varchar(36) AS $$
begin
return gen_random_uuid()::varchar(36);
end
$$ LANGUAGE plpgsql;

insert into names(label)
select get_label()
from generate_series(1, (select nms from configure));

select * from names;

-- ++++++++++++++++++++++++++++++++++++++++++++++





