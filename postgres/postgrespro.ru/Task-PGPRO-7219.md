
## Common link.

[Подключение и работа с фермами](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249666465)

[Известные проблемы, мешающие прохождению тестов и регламент работы с ними](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=273856445)

[Ведение тестовой документации (Test Management)](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249683715)

## Task - PGPRO-7219

Снять ограничение 2^53 на максимальный размер 64-битного GUC:

[Jira](https://jira.postgrespro.ru/browse/PGPRO-7219)






```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/7219

export pg=ent-16
export up=origin/7219-REL_16-test

mkdir -p ${task} ${task}/patch/ ${task}/tmp/
test -d ${task}/patch/ && (test -f ${task}/patch/empty.patch || touch ${task}/patch/empty.patch)

export patch=${task}/patch/empty.patch

# git diff > ~/task/17144/patch/test.patch
# export patch=${task}/patch/test.patch

export port=5433

cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}") || echo "[None] <pid> by socket .s.PGSQL.${port}"

  test -d ${pg} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${pg}
  
  cd ${pg} && (
    # ! Need UDP for: git fetch 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${up} && echo -e "[Ok] git checkout -f ${up}"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} 
      echo -e "\033[32m[Ok] git apply patch :\033[0m ${patch}" 
       
      mkdir -p build
      cd build && (
        echo "configure ..."
        #           --enable-svt5 \
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
        CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
          --enable-debug --enable-tap-tests --enable-cassert \
          --prefix=$(pwd)/install --with-pgport=${port} \
          --quiet
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
        # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
        #   --enable-debug --enable-tap-tests --enable-cassert \
        #   --without-readline --without-zlib --without-icu \
        #   --quiet --prefix=$(pwd)/install
        
        echo "install ..."
        make -sj$(nproc) install-world-bin
        
        cd install && (
          ./bin/initdb -D ./data -k
     
          export LOG=./data/postgresql.logfile
          export CONF=./data/postgresql.conf
          
              
          ./bin/pg_ctl start -D ./data -l ${LOG}
          ./bin/psql --pset=pager=off \
                      -d 'postgres' \
                      -c "select pg_backend_pid(), version();"
          # Не останавливаем для проведения installcheck
          # ./bin/pg_ctl stop -D ./data
        )
        cd ..
        # make -s -C src/test/modules/test_autovacuum installcheck PROVE_TESTS=t/001_basic.pl PG_TEST_NOCLEAN=1 TAB_COUNT=1500 TEST_LOOP=10 || echo "-- [TAP ERR] --"
        make -s -C src/test/gucs check PG_TEST_EXTRA=gucs PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
      )
    )
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


## Git

```bash
pgpro-git
  go-git
#    BRANCH='7219-REL16-test'
#    git log origin/${BRANCH} -n 20 --pretty=format:"%H %ad %an: %s" --date=iso
    count=15    
    for branch in '7219-REL16-test' '7219-ent-16-squash' '7219-ent-16'; do
      echo; echo "----- ${branch} --------------------------------------------------------------" 
      echo '>'
      git log origin/${branch} -n ${count} --pretty=format:"%H %ad %n   --> %an: %s%n" --date=iso      
    done
```


## Tests


```bash
pgpro-git; go-git; copy-mk

  go-node commit COMMIT=1 NODE=test-16
# go-node commit COMMIT=5 NODE=ent-16-2025-04-03 

do-node stop start psql-x COMMAND="select version(); \
                                  show huge_page_size; \
                                  select * from pg_settings where name = 'huge_page_size';" 

tail ../Server/bin/postgres.log
```

```bash
pgpro-git; go-git; copy-mk

  go-node commit COMMIT=1 NODE=test-16
# go-node commit COMMIT=5 NODE=ent-16-2025-04-03 

do-node item-conf ITEM="huge_page_size = 2097151.998"
# do-node item-conf ITEM='huge_page_size = 4095.7987'

do-node stop start psql-x COMMAND="select version(); \
                                  show huge_page_size; \
                                  select * from pg_settings where name = 'huge_page_size';" 

tail ../Server/bin/postgres.log
```


```bash
pgpro-git; go-git; copy-mk
  
up-node COMMIT=1 NODE=test-16-tap PORT=52005 PATCH=1 CONFIGURE_PARAMS='--enable-tap-tests'
do-node prefix stop delete all check install init start status 

echo '> jomik'
```


```bash
pgpro-git; go-git; copy-mk
  
go-node commit COMMIT=1 NODE=test-16-tap

do-make check PG_TEST_EXTRA=gucs -C src/test/gucs
  
echo '> jomik'
```


This check:
```c++
/*
* GUC check_hook for huge_page_size
  */
  bool
  check_huge_page_size(int64 *newval, void **extra, GucSource source)
  {
  if (*newval != 0)
  {
  GUC_check_errdetail("huge_page_size must be 0 on this platform.");
  return false;
  }
  return true;
  }


```


```text
Антон Мельников добавил(а) комментарий - 26 мар 2025 13:12
1) перенести изменения в существующую функцию parse_int64(), а отдельную функцию не делать.
2) одну из существующих GUC переменных, позволяющую указывать единицы измерения, сделать 64-битной и использовать ее для тестов.

huge_page_size — параметр, который определяет использование больших страниц памяти (Huge Pages) в различных системах, включая PostgreSQL
```




```text
Дарья Шанина добавил(а) комментарий - 25 мар 2025 14:37
Антон Мельников ,

отдельную ветку сдеала;
коммит теперь один, лишнее убрала;
тесты прошли.

Вопрос - какие тесты прошли?
Если встать на начало доработок на ветке 
и сделать - 
make all check contrib check-world
получаем провал на check-world

# +++ isolation check in src/test/modules/brin +++
# using temp instance on port 61704 with PID 190291
not ok 1     - summarization-and-inprogress-insertion       18 ms
# (test process exited with exit code 1)
1..1
# 1 of 1 tests failed.


```


```bash
export task=~/task/7219
export pg=ent-16

cd ${task}/${pg}/build/install && (
  ./bin/psql --pset=pager=off \
     -d 'postgres' \
     -c "select pg_settings_get_flags('huge_page_size'), pg_settings_get_flags('autovacuum_vacuum_threshold');"
)
cd -
```


```sql
select pg_settings_get_flags('huge_page_size'), pg_settings_get_flags('autovacuum_vacuum_threshold');
```


```sql
-- Можно проверить что что-то из conf не может быть применено
select * from pg_file_settings where error is not null;
```



```bash
export task=~/task/7219
export pg=ent-16

cd ${task}/${pg}/build/install && (
        export LOG=./data/postgresql.logfile
        export CONF=./data/postgresql.conf
        
        sed -n '/^#\?huge_page_size/{=;p}' ${CONF}
        
        echo;
        ./bin/psql --pset=pager=off \
          -d 'postgres' \
          -c "
               select current_setting('huge_page_size');
               select * from pg_file_settings where name = 'huge_page_size';
             "            
        
        sed -i "s/^#\?huge_page_size = .*$/huge_page_size = 2MB/" ${CONF}
                
        sed -n '/^huge_page_size/{=;p}' ${CONF}
        
        echo;
        ./bin/psql --pset=pager=off \
          -d 'postgres' \
          -c "
               select current_setting('huge_page_size'); 
               select * from pg_file_settings where name = 'huge_page_size';
             "

        sed -i "s/^#\?huge_page_size = .*$/huge_page_size = 2147483646/" ${CONF}
                
        sed -n '/^huge_page_size/{=;p}' ${CONF}
        
        echo;
        ./bin/psql --pset=pager=off \
          -d 'postgres' \
          -c "
               select current_setting('huge_page_size'); 
               select * from pg_file_settings where name = 'huge_page_size';
             " 
             
        echo "restart ... ";
        ./bin/pg_ctl restart -D ./data -l ${LOG}
        # ./bin/pg_ctl stop -D ./data
        
        echo;
        ./bin/psql --pset=pager=off \
          -d 'postgres' \
          -c "
               select current_setting('huge_page_size'); 
               select * from pg_file_settings where name = 'huge_page_size';
             "
)
cd -
```


```bash
export task=~/task/7219
export pg=ent-16

cd ${task}/${pg}/build/install && (
        export LOG=./data/postgresql.logfile
        export CONF=./data/postgresql.conf
        
        sed -n '/^#\?work_mem/{=;p}' ${CONF}
        
        echo;
        ./bin/psql --pset=pager=off \
          -d 'postgres' \
          -c "
               select current_setting('work_mem');
               select * from pg_file_settings where name = 'work_mem';
             "            
        
        sed -i "s/^#\?work_mem = .*$/work_mem = 16MB/" ${CONF}
                
        sed -n '/^work_mem/{=;p}' ${CONF}
        
        echo;
        ./bin/psql --pset=pager=off \
          -d 'postgres' \
          -c "
               select current_setting('work_mem'); 
               select * from pg_file_settings where name = 'work_mem';
             "
             
        echo "restart ... ";
        ./bin/pg_ctl restart -D ./data -l ${LOG}
        # ./bin/pg_ctl stop -D ./data
        
        echo;
        ./bin/psql --pset=pager=off \
          -d 'postgres' \
          -c "
               select current_setting('work_mem'); 
               select * from pg_file_settings where name = 'work_mem';
             "
)
cd -
```



```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/7219

export pg=ent-16
export up=origin/7219-REL_16-test

export port=5433

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}") || echo "[None] <pid> by socket .s.PGSQL.${port}"

  test -d ${pg} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${pg}
  
  cd ${pg} && (
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${up} && echo -e "[Ok] git checkout -f ${up}"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    mkdir -p build
    cd build && (
      echo "configure ... "
      # ----------------------------------------------------------------------------------------------------------------
      # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
        --enable-debug --enable-tap-tests --enable-cassert \
        --prefix=$(pwd)/install --with-pgport=${port} \
        --quiet
      # ----------------------------------------------------------------------------------------------------------------
      # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
      # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
      #   --enable-debug --enable-tap-tests --enable-cassert \
      #   --without-readline --without-zlib --without-icu \
      #   --prefix=$(pwd)/install --with-pgport=${port} \
      #   --quiet
      
      echo "install ... "
      make -sj$(nproc) install-world-bin
      
      cd install && (
        ./bin/initdb -D ./data -k
   
        export log=./data/postgresql.logfile
        export conf=./data/postgresql.conf

        ./bin/pg_ctl start -D ./data -l ${log}
        ./bin/psql --pset=pager=off \
                    -d "postgres" \
                    -c "select pg_backend_pid(), version();"
        # Не останавливаем для проведения installcheck
        # ./bin/pg_ctl stop -D ./data
      )
      cd ..
      make -s -C src/test/gucs check PG_TEST_EXTRA=gucs PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    )
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```



```bash
#export guc=work_mem 
#export value='16MB'

export guc=huge_page_size
export value=2MB

export pi=~/task/7219/ent-16/build/install

cd ${pi} && (
  export log=./data/postgresql.logfile
  export conf=./data/postgresql.conf

  export stmt="
               select 'current_setting' as method, '${guc}' as name, current_setting('${guc}') as value;
               select 'pg_file_settings' as method, name, setting as value, applied, error  
                 from pg_file_settings where name = '${guc}';
             "
             
  get-guc() {
    sed -n "/^#\?${guc}/{=;p}" ${conf}
    echo
    ./bin/psql --pset=pager=off -d "postgres" -c "${stmt}"
  }
       
  echo "Get guc (by ${conf}):"
  get-guc
 
  echo "Try set guc :"
  sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}        
  get-guc          
               
  echo "Restart ... "
  ./bin/pg_ctl restart -D ./data -l ${log}
  
  echo; echo "Check guc :"
  get-guc
)
cd -
```












show work_mem;
show temp_buffers;

select current_setting('work_mem');

