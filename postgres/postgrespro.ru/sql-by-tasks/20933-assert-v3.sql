-- repeat by ~10 loops

CREATE SCHEMA IF NOT EXISTS autopart_schema;
CREATE EXTENSION pgpro_autopart SCHEMA autopart_schema;

CREATE SCHEMA IF NOT EXISTS user_schema;
CREATE TABLE user_schema.t_month (dt date PRIMARY KEY, t text) PARTITION BY RANGE (dt);

-- CREATE SCHEMA user_schema;
SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');
CREATE TABLE user_schema.t_month (dt date PRIMARY KEY, t text) PARTITION BY RANGE (dt);
SELECT autopart_schema.ap_enable_automatic_partition_creation('t_month', 'user_schema', 'month');


CREATE SCHEMA IF NOT EXISTS jomikk;
SELECT set_config('search_path', current_setting('search_path') || ', jomikk', false);
DROP SCHEMA IF EXISTS jomikk CASCADE;
