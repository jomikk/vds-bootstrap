
\set k1 random(0, 49)
\set k2 random(0, 49)
\set k3 random(0, 49)
SET max_parallel_workers_per_gather = 4;
SET parallel_setup_cost = 0;
SET parallel_tuple_cost = 0;
SET min_parallel_index_scan_size = 0;


SELECT count(*) FROM btree_saop_test
WHERE a = ANY(ARRAY[:k1, :k2, :k3, :k1 + 50, -1])
  AND b = ANY(ARRAY(SELECT generate_series(1, 199, 2)))
  AND c < 'f';

SELECT a, b FROM btree_saop_test
WHERE a = ANY(ARRAY[:k1, :k2])
  AND b = ANY(ARRAY[10, 20, 30, 199])
ORDER BY a DESC, b DESC LIMIT 50;



