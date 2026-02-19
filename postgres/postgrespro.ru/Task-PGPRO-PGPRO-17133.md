
In Nomine Patris, et Filii, et Spiritus Sancti



### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
[[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
  && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.5432") || echo "[None] <pid> by socket .s.PGSQL.5432"
```


```bash
ps aux | grep bin/[p]ostgres
```
```bash
# Принудительное переключение (потеряет изменения!)
git checkout -f origin/17133-ent-master
```

```bash
# (stdout)           (stdin)
# git -----pipe----> cat -----> (stdout терминала)
git remote -v | echo "Output what was passed into the pipe: $(cat)"

# xargs данные из пайпа (stdin) от git remote -v разбивает на аргументы (по умолчанию по пробелам/переводам строк) и добавляет их в конец команды echo
git remote -v | xargs echo "Output what was passed into the pipe: "
# 
git remote -v | xargs -I {} echo "Output what was passed into the pipe: {}"
# 
git remote -v | sed 's/^/Output what was passed into the pipe: /'
```



```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------


export task=~/task/17133/ 
export pgpro=std-master 
export pgpro_upstream=origin/17133-ent-master
# export pgpro_upstream=475cbde05c95f8929c1442fcd6b375aa27c2c56e
# export contrib=pgpro_stats contrib_upstream=origin/PGPRO-17165

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.5432") || echo "[None] <pid> by socket .s.PGSQL.5432"

  test -d ${pgpro} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${pgpro}
  
  cd ${pgpro} && ( 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${pgpro_upstream}
    git remote -v | echo "repo : $(cat)"
    git rev-parse HEAD | echo "commit : $(cat)"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
#    cd contrib && (
#      rm -rf ${contrib}
#      git clone git@git.postgrespro.ru:pgpro-dev/pgpro_stats.git ${contrib}
#      git -C ${contrib} checkout -f ${contrib_upstream}
#      git -C ${contrib} --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
#    )
#    cd ..
    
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
      # make -sj$(nproc) -C contrib/pgpro_stats install
      # make -sj$(nproc) -C src/test/modules/injection_points install
      
      cd install && (
        ./bin/initdb -D ./data -k
   
        export LOG=./data/postgresql.logfile
        export CONF=./data/postgresql.conf
#        sed -i "s/^#\?max_prepared_transactions = .*$/max_prepared_transactions = 5/" ${CONF} 
#        sed -i "s/^#\?compute_query_id = .*$/compute_query_id = 'regress'/" ${CONF}               
#        sed -i "s/^#\?shared_preload_libraries = .*$/shared_preload_libraries = 'pgpro_stats'/" ${CONF}
#        { 
#           echo "pgpro_stats.max = 10000"
#           echo "pgpro_stats.track = all"
#        } >> ${CONF}
#        echo "postgresql.conf :"
#        sed -n '/^max_prepared_transactions/{=;p}' ${CONF}
#        sed -n '/^compute_query_id/{=;p}' ${CONF}
#        sed -n '/^shared_preload_libraries/{=;p}' ${CONF}
#        sed -n '/^pgpro_stats.max/{=;p}' ${CONF}
#        sed -n '/^pgpro_stats.trac/{=;p}' ${CONF}          
                  
        ./bin/pg_ctl start -D ./data -l ${LOG}
        ./bin/psql --pset=pager=off -d 'postgres' \
                                    -c "select pg_backend_pid(), version(); 
                                        select * from pg_available_extensions where name = 'pgpro_gbtree';
                                        create extension pgpro_gbtree;
                                        select * from pg_extension where extname = 'pgpro_gbtree'; "
        # Не останавливаем для проведения installcheck
        # ./bin/pg_ctl stop -D ./data
      )
      cd ..
      # make -s -C src/test installcheck || echo "-- [TEST ERR] --"
    ) 
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep 2026-02-19
```







