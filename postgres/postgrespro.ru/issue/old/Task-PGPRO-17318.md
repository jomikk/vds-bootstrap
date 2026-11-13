



## Pro

```markdown
Даниил Давыдов

Я бы выставил большой 
max_parallel_workers, 
max_parallel_autovacuum_workers,
autovacuum_max_workers 
и где нибудь на виртуалке поставил это крутиться

Еще выставить низкий 
autovacuum_naptime, 
autovacuum_cost_что_то_там, 
autovacuum_vacuum_threshold
И пустить нагрузку по частому обновлению строк в таблицах

При чем таблиц должно быть не меньше, чем autovacuum worker'ов
```

```text
-- ===== ---------------------------------------------------------------------------------------------------------------
https://postgrespro.ru/docs/postgresql/18/runtime-config-resource
-- <   > ---------------------------------------------------------------------------------------------------------------
max_worker_processes

max_parallel_workers (integer) #

Задаёт максимальное число рабочих процессов, которое кластер сможет поддерживать для параллельных операций. 
Значение по умолчанию — 8. При увеличении или уменьшения этого значения также может иметь смысл скорректировать 
max_parallel_maintenance_workers и max_parallel_workers_per_gather. 
Заметьте, что значение данного параметра, превышающее max_worker_processes, не будет действовать, 
так как параллельные рабочие процессы берутся из пула рабочих процессов, ограничиваемого этим параметром.

-- ===== ---------------------------------------------------------------------------------------------------------------
https://postgrespro.ru/docs/enterprise/18/runtime-config-vacuum
-- <   > ---------------------------------------------------------------------------------------------------------------

autovacuum_worker_slots

max_parallel_autovacuum_workers (integer) #

Задаёт максимальное число дополнительных процессов автоочистки, которые могут использоваться для параллельной очистки таблиц в пределах одного кластера. 
Значение должно быть меньше, чем autovacuum_worker_slots. По умолчанию используется значение 0, что означает, что очистка таблицы в параллельном режиме не выполняется. 
В настоящее время параллельная автоочистка находится в экспериментальной фазе, и её пока не следует использовать в производственной среде.
-- ---------------------------------------------------------------------------------------------------------------------

autovacuum_max_workers (integer) #

Задаёт максимальное число процессов автоочистки (не считая процесс, запускающий автоочистку), которые могут выполняться одновременно. Значение по умолчанию — 3. 
Задать этот параметр можно только в postgresql.conf или в командной строке при запуске сервера.

Обратите внимание, что если для этого параметра установить значение выше autovacuum_worker_slots, то работать он не будет, 
поскольку рабочие процессы автоочистки берутся из пула слотов, устанавливаемого этим параметром.
-- ---------------------------------------------------------------------------------------------------------------------

autovacuum_naptime (integer) #

Задаёт минимальную задержку между двумя запусками автоочистки для отдельной базы данных. 
Демон автоочистки проверяет базу данных через заданный интервал времени и выдаёт команды VACUUM и ANALYZE, когда это требуется для таблиц этой базы. 
Если это значение задаётся без единиц измерения, оно считается заданным в секундах. По умолчанию задержка равна одной минуте (1min). 
Этот параметр можно задать только в postgresql.conf или в командной строке при запуске сервера.
-- ---------------------------------------------------------------------------------------------------------------------

autovacuum_vacuum_threshold (integer) #

Задаёт минимальное число изменённых или удалённых кортежей, при котором будет выполняться VACUUM для отдельно взятой таблицы. 
Значение по умолчанию — 50 кортежей. Задать этот параметр можно только в postgresql.conf или в командной строке при запуске сервера. 
Однако данное значение можно переопределить для избранных таблиц, изменив их параметры хранения.
-- ---------------------------------------------------------------------------------------------------------------------

autovacuum_vacuum_cost_delay (floating point) #

Задаёт задержку при превышении предела стоимости, которая будет применяться при автоматических операциях VACUUM. 
Если это значение задаётся без единиц измерения, оно считается заданным в миллисекундах. При значении -1 применяется обычная задержка vacuum_cost_delay. 
Значение по умолчанию — 2 миллисекунды. Задать этот параметр можно только в postgresql.conf или в командной строке при запуске сервера. 
Однако его можно переопределить для отдельных таблиц, изменив их параметры хранения.

autovacuum_vacuum_cost_limit (integer) #

Задаёт предел стоимости, который будет учитываться при автоматических операциях VACUUM. При значении -1 (по умолчанию) применяется обычное значение vacuum_cost_limit. 
Заметьте, что это значение распределяется пропорционально среди всех работающих процессов автоочистки, если их больше одного, 
так что сумма ограничений всех процессов никогда не превосходит данный предел. 
Задать этот параметр можно только в postgresql.conf или в командной строке при запуске сервера. 
Однако его можно переопределить для отдельных таблиц, изменив их параметры хранения.


```


```bash
ps aux | grep [p]ostgres
```


```bash
cd ~/pgpro/ && (
  # Принудительное переключение (потеряет изменения!)
  git fetch --all
  git checkout -f origin/17318-ent-18
)
cd -
```

```bash
export task=~/task/17318/
mkdir -p ${task} ${task}/patch/ ${task}/tmp/
```

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/17318/

# Основной форс патч с тестом.
export patch1=${task}/patch/0001-QA-branch.patch

# Патч пустышка заменяет патч воспроизведения.
export patch2=${task}/patch/empty.patch
# LOG: autovacuum launcher process (PID 103045) was terminated by signal 11: Segmentation fault
# export patch2=${task}/patch/0001-QA-branch-sig11.patch

export pg=ent-18
#export up=origin/17318-ent-18
export up=origin/17318-ent-16

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.5432") || echo "[None] <pid> by socket .s.PGSQL.5432"

  test -d ${pg} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${pg}
  
  cd ${pg} && (
    # ! Need UDP for: git fetch 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${up}
    git remote -v | echo "repo : $(cat)"
    git rev-parse HEAD | echo "commit : $(cat)"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    # git --no-pager tag | grep 'REL_18'
    
    git apply --check --allow-empty ${patch1} && (
      git apply --allow-empty ${patch1} 
      echo -e "\033[32m[Ok] git apply patch1:\033[0m${patch1}" 
      
    git apply --check --allow-empty ${patch2} && (
      git apply --allow-empty ${patch2} 
      echo -e "\033[32m[Ok] git apply patch2:\033[0m${patch2}"
          
      mkdir -p build
      cd build && (
        echo "configure ..."
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
        CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
          --enable-debug --enable-tap-tests --enable-cassert \
          --quiet --prefix=$(pwd)/install
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
        # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
        #   --enable-debug --enable-tap-tests \
        #   --without-readline --without-zlib --without-icu \
        #   --quiet --prefix=$(pwd)/install
        
        echo "install ..."
        make -sj$(nproc) install-world-bin
        
        cd install && (
          ./bin/initdb -D ./data -k
     
          export LOG=./data/postgresql.logfile
          export CONF=./data/postgresql.conf
          # sed -i "s/^#\?unix_socket_directories = .*$/unix_socket_directories = '\/home\/jomikk\/task\/jmk-1\/tmp'/" ${CONF} 
          # sed -n '/^unix_socket_directories/{=;p}' ${CONF}
                    
          ./bin/pg_ctl start -D ./data -l ${LOG}
          ./bin/psql --pset=pager=off \
                      -d 'postgres' \
                      -c "select pg_backend_pid(), version(); 
                          select name, setting from pg_settings where name = 'unix_socket_directories'; "
          # Не останавливаем для проведения installcheck
          # ./bin/pg_ctl stop -D ./data
        )
        cd ..
        make -s -C src/test/modules/test_autovacuum installcheck PROVE_TESTS=t/001_basic.pl PG_TEST_NOCLEAN=1 TAB_COUNT=1500 TEST_LOOP=10 || echo "-- [TAP ERR] --"
      ) 
    ))
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep 2026-02-26
```


```bash
# По мере работы теста можно смотреть сколько воркеров создается.
# Изменяя TAB_COUNT=1500 TEST_LOOP=10 варьируем воркеры и нагрузку на них 
watch -n 1 'ps aux | grep "[a]utovacuum\s*[lw]"'
```

```text
ent-17
test_autovacuum/tmp_check/t_001_basic_node1_data/pgdata/postgresql.conf" line 971
настройки autovacuum_worker_slots = 30 в 18+ 
т.е. перл тест корректируется и настройка для соответствующих изданий не добавляется.
```



