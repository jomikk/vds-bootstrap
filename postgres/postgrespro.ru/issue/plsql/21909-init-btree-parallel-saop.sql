
create table if not exists btree_saop_test (
                                 a int,
                                 b int,
                                 c text
);

insert into btree_saop_test
select i % 50, i % 200, md5(i::text)
from generate_series(1, 500000) i;

create index if not exists idx_btree_saop on btree_saop_test (a, b, c);
analyze btree_saop_test;

drop table if exists bt_knn_test;

\set knn_row_count 30000

create table bt_knn_test as select i from generate_series(1, 10) i, generate_series(1, :knn_row_count) j;
create index bt_knn_test_idx on bt_knn_test (i);



