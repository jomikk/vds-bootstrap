
\set k1 random(0, 49)
\set k2 random(0, 49)
\set k3 random(0, 49)
set max_parallel_workers_per_gather = 4;
set parallel_setup_cost = 0;
set parallel_tuple_cost = 0;
set min_parallel_index_scan_size = 0;


select count(*) from btree_saop_test
where a = any(array[:k1, :k2, :k3, :k1 + 50, -1])
  and b = any(array(select generate_series(1, 199, 2)))
  and c < 'f';

select a, b from btree_saop_test
where a = any(array[:k1, :k2])
  and b = any(array[10, 20, 30, 199])
order by a desc, b desc limit 50;


\set knn_row_count 30000

alter table bt_knn_test set (parallel_workers = 4);
analyze bt_knn_test;

set enable_sort = off;

explain (costs off)
with
    t1 as (
        select row_number() over () as n, i
        from bt_knn_test
        where i in (3, 4, 7, 8, 2)
        order by i <-> 4
    ),
    t2 as (
        select i * :knn_row_count + j as n, (array[4, 3, 2, 7, 8])[i + 1] as i
        from generate_series(0, 4) i, generate_series(1, :knn_row_count) j
    )
select * from t1 join t2 using (n) where t1.i <> t2.i;

with
    t1 as (
        select row_number() over () as n, i
        from bt_knn_test
        where i in (3, 4, 7, 8, 2)
        order by i <-> 4
    ),
    t2 as (
        select i * :knn_row_count + j as n, (array[4, 3, 2, 7, 8])[i + 1] as i
        from generate_series(0, 4) i, generate_series(1, :knn_row_count) j
    )
select * from t1 join t2 using (n) where t1.i <> t2.i;

reset enable_sort;
