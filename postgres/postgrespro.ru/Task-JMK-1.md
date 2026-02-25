
## Task

Проверить как работает на ваниле и ent опция unix_socket_directories. 
Все Ок.

```bash
export task=~/task/jmk-1/
mkdir -p ${task}, ${task}/tmp
```

## Vanilla


```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/jmk-1/

export pg=vanilla
export up=origin/master

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.5432") || echo "[None] <pid> by socket .s.PGSQL.5432"

  test -d ${pg} || git clone git@github.com:postgres/postgres.git ${pg}
  
  cd ${pg} && (
    # ! Need UDP for: git fetch 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${up}
    git remote -v | echo "repo : $(cat)"
    git rev-parse HEAD | echo "commit : $(cat)"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    git --no-pager tag | grep 'REL_18'
    
      mkdir -p build
      cd build && (
        echo "configure ..."
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
#        CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
#          --enable-debug --enable-tap-tests --enable-cassert \
#          --quiet --prefix=$(pwd)/install
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
         CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
           --enable-debug --enable-tap-tests \
           --without-readline --without-zlib --without-icu \
           --quiet --prefix=$(pwd)/install
        
        echo "install ..."
        make -sj$(nproc) install-world-bin
        
        cd install && (
          ./bin/initdb -D ./data -k
     
          export LOG=./data/postgresql.logfile
          export CONF=./data/postgresql.conf
          sed -i "s/^#\?unix_socket_directories = .*$/unix_socket_directories = '\/home\/jomikk\/task\/jmk-1\/tmp'/" ${CONF} 
          sed -n '/^unix_socket_directories/{=;p}' ${CONF}
                   
          ./bin/pg_ctl start -D ./data -l ${LOG}
          ./bin/psql --pset=pager=off \
                      -h '/home/jomikk/task/jmk-1/tmp' \
                      -d 'postgres' \
                      -c "select pg_backend_pid(), version(); 
                          select name, setting from pg_settings where name = 'unix_socket_directories'; "
          # Не останавливаем для проведения installcheck
          # ./bin/pg_ctl stop -D ./data
        )
        cd ..
        make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 PGHOST='/home/jomikk/task/jmk-1/tmp' || echo "-- [TAP ERR] --"
      ) 
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep 2026-02-19
```


```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/jmk-1/
export pg=vanilla


mkdir -p ${task}
cd ${task}/${pg}/build/install && (
        export LOG=./data/postgresql.logfile
        ./bin/pg_ctl start -D ./data -l ${LOG}
        # ./bin/pg_ctl stop -D ./data
)
cd -
ps ax -o pid,cmd | grep  "[b]ackground freezer"
```

```bash
export task=~/task/jmk-1/
export pg=vanilla

cd ${task}/${pg}/build/ && (
  # Сбор данных в CSV для построения графиков
  while true; do
    make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 PGHOST='/home/jomikk/task/jmk-1/tmp' || echo "-- [TAP ERR] --"
    sleep 5
  done
)
cd -
```


## Pro



```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/jmk-1/

export pg=ent-master
export up=origin/ent-master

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
          sed -i "s/^#\?unix_socket_directories = .*$/unix_socket_directories = '\/home\/jomikk\/task\/jmk-1\/tmp'/" ${CONF} 

          sed -n '/^unix_socket_directories/{=;p}' ${CONF}
                    
          ./bin/pg_ctl start -D ./data -l ${LOG}
          ./bin/psql --pset=pager=off \
                      -h '/home/jomikk/task/jmk-1/tmp' \
                      -d 'postgres' \
                      -c "select pg_backend_pid(), version(); 
                          select name, setting from pg_settings where name = 'unix_socket_directories'; "
          # Не останавливаем для проведения installcheck
          # ./bin/pg_ctl stop -D ./data
        )
        cd ..
        make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 PGHOST='/home/jomikk/task/jmk-1/tmp' || echo "-- [TAP ERR] --"
      ) 
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep 2026-02-19
```






