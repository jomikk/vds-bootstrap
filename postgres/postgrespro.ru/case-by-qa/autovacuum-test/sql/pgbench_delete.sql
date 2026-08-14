WITH victim AS MATERIALIZED (
    SELECT id
      FROM xpress.msgarchivestore TABLESAMPLE SYSTEM (10)
     WHERE uid_date = DATE '2099-01-01'
     LIMIT 250
     FOR UPDATE SKIP LOCKED
)
DELETE FROM xpress.msgarchivestore AS t
 USING victim
 WHERE t.uid_date = DATE '2099-01-01'
   AND t.id = victim.id;
