create table if not exists usr(
  id bigint primary key generated always as identity,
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
ALTER TABLE usr SET (autovacuum_enabled = false);
INSERT INTO usr SELECT FROM generate_series(1, 1000);
SELECT oid, relname FROM pg_class WHERE oid::regclass::text = 'usr';

do $code$
declare
    n bigint;
    i int;
    c int;
begin
    PERFORM setseed(0);
    for i in 1..1000 loop
        for c in 0..40 loop
            select round(max(id)*random())::bigint into n from usr;
            execute format('update usr set attr%s=$1 where id=$1',to_char(c,'FM00')) using n;
        end loop;
        commit;
        if i%500=0 then
            raise notice 'Processed % rows', i;
        end if;
    end loop;
    commit;
end;
$code$;
