



## Check




## Installcheck

Интересные приемы в https://jira.postgrespro.ru/browse/TEST-1008



```bash

  # EXTRA_REGRESS_OPTS='--load-extension=pgpro_stats' - эквивалентно запуску: create extension pgpro_stats;
  #
  # Однако, она работает уже тогда, когда 
  # pgpro_stats как библиотека добавлена в postgresql.conf в shared_preload_libraries = 'pgpro_stats'

  echo "installcheck : src/test/regress ... "
  make -sj$(nproc) -C src/test/regress installcheck EXTRA_REGRESS_OPTS='--load-extension=pgpro_stats'


```

```bash
# Из https://jira.postgrespro.ru/browse/PGPRO-18174 предложение Максима.

cat temp.conf
# enable_part_by_ref = false
TEMP_CONFIG=/home/orlov/proj/18174/build/temp.conf make check
# initializing database system by copying initdb template
```


```sql
-- можно упросить sql создания тестовой таблицы. Вместо цикла DO использовать единственный запрос:
INSERT INTO test_xid64_table(i, t) SELECT random()::int, md5(random()::text) FROM generate_series(1, 20); 
```


```bash
$ make check-tests -s TESTS="test_setup create_view atx0 atx1 atx2 atx3 atx4 atx_pt json vacuum_parallel subscription sysviews select_views portals_p2 foreign_key"
# +++ regress check in src/test/regress +++
# using temp instance on port 61709 with PID 14129
ok 1  - test_setup       442 ms
ok 2  - create_view      87 ms
ok 3  - atx0             229 ms
ok 4  - atx1             1436 ms
ok 5  - atx2             746 ms
ok 6  - atx3             1452 ms
ok 7  - atx4             989 ms
ok 8  - atx_pt           148 ms
ok 9  - json             340 ms
ok 10 - vacuum_parallel  359 ms
ok 11 - subscription     179 ms
ok 12 - sysviews         167 ms
ok 13 - select_views     213 ms
ok 14 - portals_p2       76 ms
ok 15 - foreign_key      2550 ms

```