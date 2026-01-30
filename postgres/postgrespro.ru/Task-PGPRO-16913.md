

### Sockets

```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ps aux | grep bin/[p]ostgres
```



```bash
export upstream=origin/16913-ent-18
export repo=~/task/16913/pgpro

test -d ${repo} && (
  echo
  echo "local:"
  git --no-pager -C ${repo} log -n 5 \
      --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  echo
  echo "upstream:"    
  git --no-pager -C ${repo} log ${upstream} -n 5 \
      --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso      
)
```


```bash
# Скрипт подготовки БД.
# ----------------------------------------------------------------------------------------------------------------------
mkdir -p ~/task/16913/

cd ~/task/16913/ && (
      
  test -d pgpro || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git pgpro
  
  cd pgpro && (
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout origin/16913-ent-18
    echo -e "\033[92m repo : $(git remote -v) \033[0m"
    echo -e "\033[92m commit : $(git rev-parse HEAD) \033[0m"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    mkdir -p build
    cd build && (
      echo "configure ..."    
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
      echo "install-world-bin ..."
      make -sj$(nproc) install-world-bin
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
#        ./bin/pg_ctl stop -D ./data
      )
    )
  )
)

ss -xlp | grep .s.PGSQL.
cd -
```



