#!/usr/bin/env bash


rm -f /tmp/test
python ${notes}/case-by-qa/python/issue-19108.py | while IFS=';' read -r index type1 type2; do
#  echo "index : ${index}"
#  echo "type1 : ${type1}"
#  echo "type2 : ${type2}"
  echo "${index}" | ${install}/bin/postgres --syntax &> /dev/null && echo "${index};${type1};${type2}" >> /tmp/test
done

echo "Valid index : $(wc -l < /tmp/test)"

psql=("${install}/bin/psql" -X -v ON_ERROR_STOP=1 -d postgres)

item=0
cat /tmp/test | while IFS=';' read -r index type1 type2; do
  item=$((item + 1))
  echo -ne "\r  item : ${item}"
  ${psql[@]} <<SQL >/dev/null 2>&1
create extension if not exists pgpro_gbtree;

drop table if exists orders cascade;
create table orders (
  order_id ${type1},
  order_date date,
  constraint orders_pk primary key (order_date)
) partition by range (order_date);

create table q1 partition of orders for values from ('2026-01-01') to ('2026-07-01');

${index};

create table order_items (
  order_id ${type2},
  product_id int,
  constraint order_items_fk foreign key (order_id) references orders (order_id)
) partition by reference (order_items_fk);

select * from order_items where order_id = 103::${type2};
select * from orders where order_id = 103::${type1};
SQL
  result=$?
  test ${result} -eq 0 && echo "${item} : ${index};${type1};${type2}" >> /tmp/ok
  test -n "$(coredumpctl --no-pager --since="2 minutes ago" 2>/dev/null)" && break;
done

echo
echo
echo "Stmt ok : $(wc -l < /tmp/ok)"
coredumpctl --no-pager --since="2 minutes ago"

