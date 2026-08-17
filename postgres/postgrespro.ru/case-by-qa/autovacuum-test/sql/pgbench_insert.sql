INSERT INTO xpress.msgarchivestore (uid_date, payload)
SELECT DATE '2099-01-01',
       repeat(md5(random()::text || g::text), 16)
  FROM generate_series(1, 50000000) AS g;
