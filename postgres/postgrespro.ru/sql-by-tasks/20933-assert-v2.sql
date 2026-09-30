-- repeat by ~10 loops

CREATE SCHEMA autopart_schema;
CREATE EXTENSION pgpro_autopart SCHEMA autopart_schema;

-- if comment then 10 loops
-- CREATE TABLE jomikk AS (SELECT id, 'payload' || id FROM generate_series(1,100) id);

CREATE SCHEMA user_schema;
CREATE TABLE user_schema.t_month (dt date PRIMARY KEY, t text) PARTITION BY RANGE (dt);

CREATE SCHEMA user_schema;
SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');
CREATE TABLE user_schema.t_month (dt date PRIMARY KEY, t text) PARTITION BY RANGE (dt);
SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');


CREATE SCHEMA IF NOT EXISTS jomikk;

SELECT set_config('search_path', current_setting('search_path') || ', jomikk', false);
-- if comment then 10 loops
-- DROP TABLE jomikk CASCADE;
-- if comment then 10 loops
-- SELECT set_config('search_path', current_setting('search_path') || ', jomikk', false);

DROP SCHEMA IF EXISTS jomikk CASCADE;
