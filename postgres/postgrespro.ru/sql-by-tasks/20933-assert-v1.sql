
CREATE SCHEMA autopart_schema;
CREATE EXTENSION pgpro_autopart SCHEMA autopart_schema;

CREATE TABLE jomikk AS (SELECT id, 'payload' || id FROM generate_series(1,100) id);

CREATE SCHEMA user_schema;
CREATE TABLE user_schema.t_month (dt date PRIMARY KEY, t text) PARTITION BY RANGE (dt);

CREATE SCHEMA user_schema;
SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');
CREATE TABLE user_schema.t_month (dt date PRIMARY KEY, t text) PARTITION BY RANGE (dt);
SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');

/*+ Set(parallel_setup_cost 2859.791) Set(xacts 8GB) */
/*+ Set(parallel_setup_cost 2859.791) Set(effective_cache_size 8GB) */
/*+ Set(parallel_setup_cost 2859.791) Set(effective_cache_size 8GB) */
/*+ Set(parallel_setup_cost 2859.791) Set(effective_cache_size 8GB) */
/*+ Set(parallel_setup_cost 2859.791) Set(effective_cache_size 8GB) */
-- Learn on a query
SELECT count(*) FROM jomikk;
SELECT count(*) FROM jomikk;

CREATE SCHEMA IF NOT EXISTS jomikk;

SELECT count(*) FROM jomikk;
SELECT count(*) FROM jomikk WHERE id < 10;

SELECT set_config('search_path', current_setting('search_path') || ', jomikk', false);

SELECT count(*) FROM jomikk;
SELECT count(*) FROM jomikk WHERE id < 10;

DROP TABLE jomikk CASCADE;

SELECT set_config('search_path', current_setting('search_path') || ', jomikk', false);

SELECT count(*) FROM jomikk;
DROP SCHEMA IF EXISTS jomikk CASCADE;
SELECT count(*) FROM jomikk WHERE id < 10;

DROP TABLE jomikk CASCADE;
DROP SCHEMA IF EXISTS jomikk CASCADE;


