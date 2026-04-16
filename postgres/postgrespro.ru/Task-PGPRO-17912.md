
git checkout -f origin/17912-ent-master

## Debug build

```bash
export task=~/pgpro  repo=.  up=origin/17912-ent-master  port=54321

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}") || echo "[None] <pid> by socket .s.PGSQL.${port}"

  test -d ${repo} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${repo}
  
  cd ${repo} && (
    echo "repo pwd : $(pwd)"
    # git fetch --all
    # git clean -dfxq
    # git reset --hard
    # git checkout -f ${up} && echo -e "[Ok] git checkout -f ${up}"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    mkdir -p build
    cd build && (
      echo "build pwd : $(pwd)"
      echo "configure ... "
      # ----------------------------------------------------------------------------------------------------------------
      # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure \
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
      
      test -d ./build && (echo "rm -rf ./build" && rm -rf ./build)
            
      echo "install ... "
      make -sj$(nproc) install-world-bin
      
      cd install && (
        echo "install pwd : $(pwd)"
        # test -d ./data && (echo "rm -rf ./data" && rm -rf ./data)
        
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
      echo "installcheck .. "
      make -s -C contrib/pgpro_gbtree installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    )
  )
)
cd -
ss -xlp | grep .s.PGSQL.
# coredumpctl list | grep $(date +%Y-%m-%d)
    # git apply --check ${patch} \
    #  && (git apply ${patch} && echo "[Ok] git apply patch: ${patch}" ) || echo "[No] git apply patch: ${patch}"
 
```



## Ent

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/17912  pg=ent-master  up=origin/ent-master  port=5432

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}") || echo "[None] <pid> by socket .s.PGSQL.${port}"

  test -d ${pg} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${pg}
  
  cd ${pg} && (
    # git fetch --all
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
      # Ver.2, ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
      # CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure \
      #   --enable-debug --enable-tap-tests --enable-cassert \
      #   --prefix=$(pwd)/install --with-pgport=${port} \
      #   --quiet
      # ----------------------------------------------------------------------------------------------------------------
      # Ver.3, ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure \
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
      echo "installcheck .. "
      make -s -C contrib/pgpro_gbtree installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    )
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


