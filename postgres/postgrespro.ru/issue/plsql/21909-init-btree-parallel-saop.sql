
CREATE TABLE if not exists btree_saop_test (
                                 a int,
                                 b int,
                                 c text
);

INSERT INTO btree_saop_test
SELECT i % 50, i % 200, md5(i::text)
FROM generate_series(1, 500000) i;

CREATE INDEX if not exists idx_btree_saop ON btree_saop_test (a, b, c);
ANALYZE btree_saop_test;





