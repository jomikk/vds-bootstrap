


#### Ent

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export repo=~/task/16206/ent-master  up=origin/16206-ent-master  port=5432

mkdir -p ${repo} 
cd ${repo} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
    kill -9 $pid \
    && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}"
  ) || echo "[None] <pid> by socket .s.PGSQL.${port}"

  echo "PWD : $(pwd)"
  test -z $(ls -A . 2>/dev/null) && (git clone git@github.com:postgres/postgres.git .)
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${up} && echo -e "[Ok] git checkout -f ${up}"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
  mkdir -p build
  cd build && (
    echo "configure ..."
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
    
    echo "install ..."
    make -sj$(nproc) install-world-bin
    # make -sj$(nproc) -C contrib/partition_key_as_fraction install
    
    cd install && (
      test -d ./data || ./bin/initdb -D ./data -k
      
      export log=./data/postgresql.logfile
      export conf=./data/postgresql.conf

      ./bin/pg_ctl start -D ./data -l ${log}
      ./bin/psql --pset=pager=off \
                 -d "postgres" \
                 -c "select pg_backend_pid(), version();"
      # Не останавливаем для проведения installcheck
      # ./bin/pg_ctl stop -D ./data
    )
  ) 
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```








