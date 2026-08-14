SELECT count(*)
  FROM xpress.msgarchivestore TABLESAMPLE SYSTEM (10)
 WHERE uid_date = DATE '2099-01-01'
   AND payload <> '';
