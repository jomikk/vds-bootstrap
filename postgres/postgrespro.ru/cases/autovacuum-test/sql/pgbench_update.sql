WITH victim AS MATERIALIZED (
    SELECT id
      FROM xpress.msgarchivestore TABLESAMPLE SYSTEM (10)
     WHERE uid_date = DATE '2099-01-01'
     LIMIT 500
     FOR UPDATE SKIP LOCKED
)
UPDATE xpress.msgarchivestore AS t
   SET payload = repeat(md5(clock_timestamp()::text || t.id::text), 16),
       updated_at = clock_timestamp()
  FROM victim
 WHERE t.uid_date = DATE '2099-01-01'
   AND t.id = victim.id;
