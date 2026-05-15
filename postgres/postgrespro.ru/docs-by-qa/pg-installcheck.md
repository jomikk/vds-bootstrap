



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


