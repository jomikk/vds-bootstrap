### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ps aux | grep bin/[p]ostgres
```
```bash
# Принудительное переключение (потеряет изменения!)
git checkout -f origin/13553-std-16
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


### Скрипт подготовки кода и БД под upstream для IDE.

```bash
# ----------------------------------------------------------------------------------------------------------------------
export task=~
export upstream=origin/PGPRO-16416-ent-18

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

### Task

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/8937/
export patch=./../patch/log-8937-t2.patch

export pgpro=std-16
export upstream=origin/13553-std-16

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
    git checkout ${upstream}
    git remote -v | echo "repo : $(cat)"
    git rev-parse HEAD | echo "commit : $(cat)"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} 
      echo -e "\033[32m[Ok] git apply patch:\033[0m${patch}" 
      
      mkdir -p build
      cd build && (
        echo "configure ..." 
        # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
        CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
          --enable-debug --enable-tap-tests --enable-cassert \
          --quiet --prefix=$(pwd)/install
  
        # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
        # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
        #   --enable-debug --enable-tap-tests \
        #   --without-readline --without-zlib --without-icu \
        #   --quiet --prefix=$(pwd)/install
        
        echo "install-world-bin ..."
        make -sj$(nproc) install-world-bin
        make -s -C src/test/modules/injection_points install
        make -s -C src/test/modules/test_aio install
        make -s -C src/test/modules/test_tempbuffers install
        
        cd install && (
          echo "pwd : $(pwd)"
          # ./bin/initdb -D ./data -k --no-locale
          ./bin/initdb -D ./data -k
   
          # Check options - postgresql.conf
          export LOG=./data/postgresql.logfile
          export CONF=./data/postgresql.conf
        
          ./bin/pg_ctl start -D ./data -l ${LOG}
          ./bin/psql --pset=pager=off -d 'postgres' \
                                      -c "select pg_backend_pid(), version();"
          # Не останавливаем для проведения installcheck
          ./bin/pg_ctl stop -D ./data
        )
        cd ..
 
        make -s -C src/test/recovery installcheck PROVE_TESTS=t/007_sync_rep.pl PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"

      ) 
    ) || echo -e "\033[31m[No] git apply patch:\033[0m${patch}"
  )
)

ss -xlp | grep .s.PGSQL.
  coredumpctl list | grep 2026-02-13
cd -
```























