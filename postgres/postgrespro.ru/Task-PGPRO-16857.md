
Как продолжение по
https://jira.postgrespro.ru/browse/PGPRO-16263


src/backend/storage/buffer/block_repair.c:29
RepairCorruptedBlock can be executed in critical section.




### Sockets
```bash
(
ss -xlp | grep .s.PGSQL.
pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p') && [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && echo "pid = ${pid}" || echo "socket off"
)
```
```bash
ps aux | grep bin/[p]ostgres
```

### PGPRO

```bash
# Скрипт подготовки кода и БД под upstream для IDE.
# ----------------------------------------------------------------------------------------------------------------------
export task=~
export upstream=origin/16857-ent-18
#export patch=./../patch/log.patch

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p') && [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.5432") || echo "[None] <pid> by socket .s.PGSQL.5432"
      
  test -d pgpro || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git pgpro
  
  cd pgpro && ( 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout ${upstream}
    echo -e "\033[92mRepo : $(git remote -v) \033[0m"
    echo -e "\033[92mCommit : $(git rev-parse HEAD) \033[0m"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    # git apply --check ${patch} \
    #     && (git apply ${patch} && echo -e "\033[32m[Ok] git apply patch:\033[0m${patch}") \
    #     || echo -e "\033[31m[No] git apply patch:\033[0m${patch}"
    mkdir -p build
    cd build && (
      echo "configure ..."    
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
      echo "install-world-bin ..."
#      make -sj$(nproc) install-world-bin
#      make -s -C src/test/modules/test_aio install
#      make -s -C src/test/modules/test_tempbuffers install
    )
  )
)

ss -xlp | grep .s.PGSQL.
cd -
```



## Elog

Базовые спецификаторы:
Спец-р	Тип	                            Пример вывода
%s	    Строка (char*)	                "Hello" → Hello
%c  	Один символ (char)	            'A' → A
%d / %i	Целое число (int)	            42 → 42
%u	    Беззнаковое целое	            42 → 42
%f	    Вещественное (float/double)	    3.14159 → 3.141590
%e / %E	Вещественное в эксп. форме	    1000.0 → 1.000000e+03
%g / %G	Кратчайшее представление	    3.14 → 3.14, 0.0001 → 1e-04
%x / %X	Шестнадцатеричное (нижн/верхн)	255 → ff / FF
%o	    Восьмеричное	                64 → 100
%p	    Указатель (адрес)	            &var → 0x7ffd...
%%	    Символ процента	                %% → %

```c++
elog(LOG, "shmctl(%d, %d, 0) failed: %m", (int) shmid, IPC_RMID);

elog(LOG, "[src//backend//storage//buffer//heap_convert.c:155:convert_page]: pg_class.relkind = %c", rd_rel->relkind);

elog(LOG, "[src//backend//storage//buffer//heap_convert.c:260:convert_heap]: pg_class.relkind = %c", rd_rel->relkind);

elog(LOG, "[src//backend//storage//buffer//heap_convert.c:387:compute_xid_min_max]: %d", 0);

elog(LOG, "[src//backend//storage//buffer//heap_convert.c:428:HeapTupleSafeGetUpdateXid]: %d", 0);

elog(LOG, "[src//backend//storage//buffer//heap_convert.c:521:repack_heap_tuples]: %d", 0);


elog(LOG, "[src//backend//storage//buffer//bufmgr.c:7765:buffer_readv_complete]: is_temp = %d", is_temp);

elog(LOG, "[src//backend//storage//buffer//bufmgr.c:7892:buffer_readv_report]: convfail_count = %u", convfail_count);

elog(LOG, "[src//backend//storage//buffer//bufmgr.c:8013:shared_buffer_readv_complete_local]: convfail_count = %u", convfail_count);


elog(LOG, "[src//backend//access//heap//heapam.c:9010:HeapTupleSafeGetUpdateXid]: %d", 0);

elog(LOG, "[src//backend//access//heap//heapam.c:9017:return MultiXactIdSafeGetUpdateXid]: %d", 0);
```


```bash
# Скрипт подготовки кода и БД под upstream для IDE.
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/
export upstream=origin/16857-ent-18
export patch=./../patch//log-16857.patch

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p') && [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.5432") || echo "[None] <pid> by socket .s.PGSQL.5432"
      
  test -d pgpro || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git pgpro
  
  cd pgpro && ( 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout ${upstream}
    echo -e "\033[92mRepo : $(git remote -v) \033[0m"
    echo -e "\033[92mCommit : $(git rev-parse HEAD) \033[0m"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    git apply --check ${patch} \
        && (git apply ${patch} && echo -e "\033[32m[Ok] git apply patch:\033[0m${patch}") \
        || echo -e "\033[31m[No] git apply patch:\033[0m${patch}"
    mkdir -p build
    cd build && (
      echo "configure ..."    
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
      echo "install-world-bin ..."
      make -sj$(nproc) install-world-bin
#      make -s -C src/test/modules/test_aio install
#      make -s -C src/test/modules/test_tempbuffers install
      cd install && (
        echo "pwd : $(pwd)"
        ./bin/initdb -D ./data -k --no-locale
 
        # Check options - postgresql.conf
        export LOG=./data/postgresql.logfile
        export CONF=./data/postgresql.conf
      
        echo "Check options - postgresql.conf; $(date)"
        sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${CONF}
        sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${CONF}
        sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${CONF}
        sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${CONF}
#        sed -i "s/^#\?io_method = .*$/io_method = io_uring/" ${CONF}
        sed -i "s/^#\?io_max_concurrency = .*$/io_max_concurrency = 4/" ${CONF}
  
        sed -n '/^log_min_messages/{=;p}' ${CONF}
        sed -n '/^log_min_error_statement/{=;p}' ${CONF}
        sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
        sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
        sed -n '/io_method/{=;p}' ${CONF}
        sed -n '/io_max_concurrency/{=;p}' ${CONF}
      
        ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
        ./bin/psql --pset=pager=off -d 'postgres' \
                                    -c "select pg_backend_pid(), version();"
        ./bin/pg_ctl stop -D ./data
      )
    )
  )
)

ss -xlp | grep .s.PGSQL.
cd -
```














