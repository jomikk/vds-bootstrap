
-- create schema if not exists user_schema;
-- create table user_schema.t_month (dt date primary key, t text) partition by range (dt);
select public.func2();

create schema if not exists jomikk;
select set_config('search_path', current_setting('search_path') || ', jomikk', false);
drop schema if exists jomikk cascade;
