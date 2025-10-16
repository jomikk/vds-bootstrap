

```bash
\fa-administrator\Administrator\Server\DB\dstype.h
```


```sql
-- MS SQL
select convert( smalldatetime, datename( yy, getdate() ) + datename( mm, getdate() ) + datename( dd, getdate() ) )

-- PG
select to_char(current_date,'YY')||to_char(current_date,'MM')||to_char(current_date,'DD');

```




