create extension if not exists pgpro_gbtree;

create table orders (
                        order_id int,
                        order_date date,
                        constraint orders_pk primary key (order_date)
) partition by range (order_date);

create table q1 partition of orders for values from ('2026-01-01') to ('2026-07-01');

create unique index orders_gidx on orders using gbtree (order_id);

create table order_items (
                             order_id bigint,
                             product_id int,
                             constraint order_items_fk foreign key (order_id) references orders (order_id)
) partition by reference (order_items_fk);

select * from order_items where order_id = 103;


