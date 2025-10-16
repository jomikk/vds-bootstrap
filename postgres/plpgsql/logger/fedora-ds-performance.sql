select version();


select pg_current_logfile();

-- columns
deallocate prepare col;
prepare col as
 select tb.relname  as tb_name,
        col.attnum  as col_num,
        col.attname as col_name,
        t.typname   as col_type,
        bt.typname  as col_basetype
   from      pg_class tb
  inner join pg_attribute col
          on 'r'          = tb.relkind
         and col.attrelid = tb.oid
  inner join pg_type t
          on t.oid = col.atttypid
   left join pg_type bt
          on bt.oid = t.typbasetype
  where tb.relname = lower($1::text) -- 'precalculateplanamount'
  order by tb.oid, col.attnum;


-- indexes
deallocate prepare idx;
prepare idx as
-- index
 select tb.relname  as tb_name,
        idx.relname as idx_name,
        col.attname as col_name,
        t.typname   as col_type,
        col.attnum,
        i.indkey
   from      pg_class tb
  inner join pg_index i
          on 'r'           = tb.relkind
         and i.indrelid    = tb.oid
  inner join pg_attribute col
          on 'r'           = tb.relkind
         and col.attrelid  = tb.oid
         and col.attnum   in (select unnest(i.indkey))
  inner join pg_type t
         on t.oid = col.atttypid
  inner join pg_class idx
          on idx.oid     = i.indexrelid
         and idx.relkind = 'i'
   where tb.relname = lower($1::text) -- 'precalculateplanamount'
  order by tb.oid, idx.oid ;--, col.attnum;


execute col('precalculateplanamount');
execute idx('precalculateplanamount');
-- =====================================================================================================================
-- =====================================================================================================================
-- =====================================================================================================================


SELECT * FROM unnest(ARRAY['a','b','c','d','e','f']) WITH ORDINALITY;






select * from pg_language;

-- pg_class
select c.oid,
       c.relname,
       c.relkind
  from pg_class c
 where c.relname = 'tcalcplanamount';

select * from pg_class where relname = 'spid';
select * from pg_attribute;
select * from pg_type where oid = 43238658;


-- pg_attribute
select tb.relname  as tb_name,
       col.attnum  as col_num,
       col.attname as col_name,
       --col.atttypid,
       t.typname   as col_type,
       bt.typname  as col_basetype
  from      pg_class tb
 inner join pg_attribute col
         on 'r'          = tb.relkind
        and col.attrelid = tb.oid
 inner join pg_type t
         on t.oid = col.atttypid
  left join pg_type bt
         on bt.oid = t.typbasetype
 where tb.relname = 'precalculateplanamount'
 order by tb.oid, col.attnum;


-- pg_index
select tb.relname  as tb_name,
       idx.relname as idx_name,
       col.attname as col_name,
       t.typname   as col_type
  from      pg_class tb
 inner join pg_index i
         on 'r'           = tb.relkind
        and i.indrelid    = tb.oid
  inner join pg_attribute col
         on 'r'           = tb.relkind
        and col.attrelid  = tb.oid
        and col.attnum   in (select unnest(i.indkey))
 inner join pg_type t
         on t.oid = col.atttypid
 inner join pg_class idx
         on idx.oid     = i.indexrelid
        and idx.relkind = 'i'
  where tb.relname = 'precalculateplanamount'
 order by tb.oid, idx.oid, col.attnum;





