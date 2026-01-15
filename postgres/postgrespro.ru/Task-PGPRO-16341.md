
### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ss -tulpn | grep :14886
```


### Git

```bash
cd ~/task/16341/pgpro && (

  # Поиск только в удаленных ветках

  echo 'branch by commit from jobs - https://git.postgrespro.ru/pgpro-dev/postgrespro/-/jobs/7328661'
  git --no-pager branch -r --contains '43d3f7422ae50f3262ac7a5e48002c83310e1df3'

  echo 'branch by commit from jobs - https://git.postgrespro.ru/pgpro-dev/postgrespro/-/jobs/7351075'
  git --no-pager branch -r --contains '3e246c9cc8b72df61ab23a87a12aa3bff733ac25'
)

cd -
```
```terminaloutput
branch by commit from jobs - https://git.postgrespro.ru/pgpro-dev/postgrespro/-/jobs/7328661
error: no such commit 43d3f7422ae50f3262ac7a5e48002c83310e1df3
branch by commit from jobs - https://git.postgrespro.ru/pgpro-dev/postgrespro/-/jobs/7351075
  origin/16341-ent-16
  origin/16341-ent-16-2
```





```bash
export branches=(
# 0 : job with err - https://git.postgrespro.ru/pgpro-dev/postgrespro/-/jobs/7328661
"43d3f7422ae50f3262ac7a5e48002c83310e1df3"
# 1: fix
"origin/16261-ent-18"
)

echo "branch : ${branches[0]}"
echo "branch : ${branches[1]}"

cd ~/task/16341/pgpro
git --no-pager log --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso | grep 
```


```bash
# Скрипт подготовки БД с доступными расширениями fdw, при условии что все необходимые клиенты установлены.
# ----------------------------------------------------------------------------------------------------------------------
export TASK=~/task/16341/

mkdir -p ${TASK}

cd ${TASK} && (
      
  test -d pgpro || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git pgpro
 
  cd pgpro && (
  
    branch='origin/16341-ent-16'
    # fix by make -s -C src/bin/initdb check
    # branch='155e8c76d1dcc3bdb3cf146e84c78805e3a451bc'
    # err   
    # branch='3e246c9cc8b72df61ab23a87a12aa3bff733ac25'
  
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout ${branch}
  
    echo -e "\033[92m repo : $(git remote -v) \033[0m"
    echo -e "\033[92m commit : $(git rev-parse HEAD) \033[0m"
    
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    mkdir -p build
   
    cd build && (
      echo "pwd : $(pwd)"
      echo "configure ... "    
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
      
      echo "world-bin ..."
      make -sj$(nproc) world-bin
      
      # +++ regress check in src/test/regress +++ 
      make -s check
      
      make -s -C src/test/recovery check PROVE_FLAGS='--timer'

#
#      cd install && (
#        echo "pwd : $(pwd)"
#
#        ./bin/initdb -D ./data -k --no-locale
# 
#        # Check options - postgresql.conf
#        # --snip--
#      
#        ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
#        # Версия и список доступных fdw расширений в базе данных     
#        ./bin/psql --pset=pager=off -d 'postgres' \
#                                    -c "select version();select * from pg_available_extensions where name like '%fdw';"
#        ./bin/pg_ctl stop -D ./data
#      )
    )
  )
)

cd -
```

```bash
cd ~/task/16341/pgpro/build && (

  make -s -C src/test/atx check
)
cd -
```



```text
3e246c9cc8b72df61ab23a87a12aa3bff733ac25
   --> commit date: 2025-12-11 10:01:34 +0300, author date: 2025-12-10 04:06:04 +0300
   --> Marina Polyakova: PGPRO-16341: fix new 64xid messages

```




