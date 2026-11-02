CREATE TABLE fk_partitioned_fk (b int, a int) PARTITION BY RANGE (a, b);
--- and now the same insert work
INSERT INTO fk_partitioned_fk_3 (a, b) VALUES (2502, 2503);
SELECT FROM pgpro_multiplan_register_query('-- this always works
INSERT INTO fk_partitioned_fk (a,b) VALUES (NULL, NULL);');
-- this always works
INSERT INTO fk_partitioned_fk (a,b) VALUES (NULL, NULL);
