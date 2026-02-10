
### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ps aux | grep bin/[p]ostgres
```
```bash
# Принудительное переключение (потеряет изменения!)
git checkout -f origin/PGPRO-16416-ent-18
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








