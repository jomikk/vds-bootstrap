
```bash
git checkout -f origin/14980-ent-master
```


## Ent

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/14980

export pg=ent-master
export up=origin/14980-ent-master
export port=5432

#export pg=ent-master
#export up=origin/ent-master
#export port=5434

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
      echo "installcheck .. "
      make -s -C contrib/pgpro_gbtree installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    )
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
export pg=ent-master

item=0
cd ~/task/14980/${pg}/build/ && (
  while true; do
    item=$((item + 1))
    echo "date test: $(date +%Y-%m-%d), item : ${item}"
    make -s -C contrib/pgpro_gbtree installcheck PG_TEST_NOCLEAN=1
    echo "sleep 10s ... "
    sleep 10
    test -f ~/stop && exit 0;
  done   
)
cd -  
rm ~/stop
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
export pg=ent-master

item=0
cd ~/task/14980/${pg}/build/ && (
  while true; do
    item=$((item + 1))
    echo "date test: $(date +%Y-%m-%d), item : ${item}"
    # изменим parallel_schedule, добавив многократное исполнение partition_by_reference
    # make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || exit
    coredumpctl list | grep $(date +%Y-%m-%d)
    echo "sleep 10s ... "
    sleep 10
    test -f ~/stop && exit 0;    
  done
)
cd -
rm ~/stop
```



## Valgrind

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/14980

export pg=ent-master
export up=origin/14980-ent-master
export port=5433

#export pg=ent-master
#export up=origin/ent-master
#export port=5434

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

    echo "configure ... "
    # ----------------------------------------------------------------------------------------------------------------
    # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
    CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./configure \
      --enable-debug --enable-tap-tests --enable-cassert \
      --prefix=$(pwd)/install --with-pgport=${port} \
      --quiet
    # ----------------------------------------------------------------------------------------------------------------
    # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
    # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./configure \
    #   --enable-debug --enable-tap-tests --enable-cassert \
    #   --without-readline --without-zlib --without-icu \
    #   --prefix=$(pwd)/install --with-pgport=${port} \
    #   --quiet
      
    echo "install ... "
    make -sj$(nproc) install-world-bin
 
    PYTHONMALLOC=malloc .ci/run_install_check --valgrind  contrib/pgpro_gbtree
  
    echo "ci_base/postmaster.log: $(date)"
    grep VALGRINDERROR ci_base/postmaster.log
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
export pg=ent-master

item=0
cd ~/task/14980/${pg}/ && (
  while true; do
    item=$((item + 1))
    echo "date test: $(date +%F%t%T.%N), item : ${item}"
    PYTHONMALLOC=malloc .ci/run_install_check --valgrind  contrib/pgpro_gbtree
    ls -la ./ci_base/postmaster.log
    echo "grep VALGRINDERROR ci_base/postmaster.log : $(date)"
    grep VALGRINDERROR ci_base/postmaster.log
    echo "sleep 10s ... "
    echo
    sleep 10
  done   
)
cd -
```


```bash
export pg=ent-master

item=0
cd ~/task/14980/${pg}/ && (
  while true; do
    item=$((item + 1))
    echo "date test: $(date +%F%t%T.%N), item : ${item}"
    PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress
    ls -la ./ci_base/postmaster.log
    echo "grep VALGRINDERROR ci_base/postmaster.log : $(date)"
    grep VALGRINDERROR ci_base/postmaster.log
    echo "sleep 10s ... "
    echo
    sleep 10
  done   
)
cd -
```



```bash
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```bash
$(date +%F%t%Y-%m-%d%t%T)
$(date +%F%t%T.%N)
```



```sql




```


























