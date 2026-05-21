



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


