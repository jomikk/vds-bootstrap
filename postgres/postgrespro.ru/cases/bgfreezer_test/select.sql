select count(*)
  from test tablesample system (10)
 where uid_date = date '2099-01-01'
   and payload <> '';
