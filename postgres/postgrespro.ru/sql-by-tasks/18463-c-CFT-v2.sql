ALTER SYSTEM SET bgfreezer_log = 1;
SELECT pg_reload_conf();

SET enable_background_freezer = 'on';

SET test.rows = 2000;

DROP TABLE if exists test;
CREATE TABLE test (
  id bigint PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
  attr00 text,
  attr01 text,
  attr02 text,
  attr03 text,
  attr04 text,
  attr05 text,
  attr06 text,
  attr07 text,
  attr08 text,
  attr09 text,
  attr10 text,
  attr11 text,
  attr12 text,
  attr13 text,
  attr14 text,
  attr15 text,
  attr16 text,
  attr17 text,
  attr18 text,
  attr19 text,
  attr20 text,
  attr21 text,
  attr22 text,
  attr23 text,
  attr24 text,
  attr25 text,
  attr26 text,
  attr27 text,
  attr28 text,
  attr29 text,
  attr30 text,
  attr31 text,
  attr32 text,
  attr33 text,
  attr34 text,
  attr35 text,
  attr36 text,
  attr37 text,
  attr38 text,
  attr39 text,
  attr40 text
);
ALTER TABLE test SET (autovacuum_enabled = false);

INSERT INTO test SELECT FROM generate_series(1, current_setting('test.rows', true)::int);

DO $code$
    DECLARE
        n bigint;
        i int;
        c int;
        m int;
    BEGIN
        PERFORM setseed(0);
        SELECT current_setting('test.rows', true)::int INTO m;

        FOR i IN 1..m LOOP
                FOR c IN 0..40 LOOP
                        SELECT round(max(id)*random())::bigint INTO n FROM test;
                        EXECUTE format('UPDATE test SET attr%s=$1 WHERE id=$1', to_char(c,'FM00')) USING n;
                    END LOOP;
                COMMIT;
                IF (i % 100) = 0 THEN
                    RAISE NOTICE 'Processed % rows', i;
                END IF;
            END LOOP;

        COMMIT;
    END;
$code$;