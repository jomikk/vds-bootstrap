
select * from pg_extension;

create extension if not exists pageinspect;

create table view_page(id serial, val_int int, val_str varchar(32));

insert into view_page(val_int,val_str)
select seq::int, ('id '|| seq::text || ', random ' || random()::text)::varchar(32)
  from generate_series(1,10,1) as seq;

insert into view_page(val_int,val_str)
select seq::int, ('id '|| seq::text || ', random ' || random()::text)::varchar(32)
  from generate_series(100,103,1) as seq;


select * from view_page;

select * from get_raw_page('view_page', 0);

select * from page_header(get_raw_page('view_page', 0));


select * from heap_page_items(get_raw_page('view_page', 0));













