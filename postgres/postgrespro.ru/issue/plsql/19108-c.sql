create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders (
                        order_date date,
  order_id varchar(1)--,

  --constraint orders_pk primary key (order_date)
) partition by range (order_date);

create table q1 partition of orders for values from ('2026-01-01') to ('2026-07-01');

create /*unique*/ index orders_gidx on orders using btree (order_id);

create table order_items (
                             order_id1 varchar(120) default 1000::varchar(120),
                             product_id int,
                             constraint order_items_fk foreign key (order_id1) references orders (order_id)
) partition by reference (order_items_fk);

select * from order_items where order_id1 = 103::varchar(12);
select * from orders where order_id = 103::varchar(12);

