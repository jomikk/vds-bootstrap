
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
      
      # Сделает все тесты которые по сути директории в src/test 
      make -s -C src/test check
      
      # Будет выполнен только тесты инициализации
      make -s -C src/bin/initdb check
      
      # +++ regress check in src/test/regress +++ 
#      make -s check
      
#      make -s -C src/test/recovery check PROVE_FLAGS='--timer'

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

  make -s -C src/bin/initdb check
  
  make -s -C src/test/regress check
  make -s -C src/test/recovery check
  
  make -s -C src/test/atx check
  make -s -C src/test/authentication check
)
cd -
```
```bash
cd ~/task/16341/pgpro/build && (

#  make -s -C src/test/atx check
  make -s -C src/test/xid-64 check
)
cd -
```



```text
3e246c9cc8b72df61ab23a87a12aa3bff733ac25
   --> commit date: 2025-12-11 10:01:34 +0300, author date: 2025-12-10 04:06:04 +0300
   --> Marina Polyakova: PGPRO-16341: fix new 64xid messages

```


### Valgrind

```bash
# Скрипт подготовки БД с доступными расширениями fdw, при условии что все необходимые клиенты установлены.
# ----------------------------------------------------------------------------------------------------------------------
export TASK=~/task/16341/

mkdir -p ${TASK}

cd ${TASK} && (
      
  test -d valgrind || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git valgrind
 
  cd valgrind && (
  
    for branch in 'origin/16341-std-15'; do 
#    branch='origin/16341-ent-16'
    # fix by make -s -C src/bin/initdb check
    # branch='155e8c76d1dcc3bdb3cf146e84c78805e3a451bc'
    # err   
#     branch='3e246c9cc8b72df61ab23a87a12aa3bff733ac25'
  
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout ${branch}
  
    echo -e "\033[92m repo : $(git remote -v) \033[0m"
    echo -e "\033[92m commit : $(git rev-parse HEAD) \033[0m"
    
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
      echo "pwd : $(pwd)"
      echo "configure ... "  
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./configure \
            --enable-debug --enable-tap-tests \
            --quiet \
            --prefix=$(pwd)/install
            # если поменять префикс на такой, .ci не отработает, это какая-то ерунда.
            # --prefix=$(pwd)/pgsql  
     
      echo "world-bin ..."
      make -sj$(nproc) world-bin
      
      
      PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/bin/initdb
      PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery
      test -d src/test/atx && PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/atx

#      PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress
#      PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery

      export LOG=ci_base/postmaster.log
      
      grep VALGRINDERROR ci_base/postmaster.log
      
     done; 
#    mkdir -p build
#   
#    cd build && (
#      echo "pwd : $(pwd)"
#      echo "configure ... "  
#      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
#            --enable-debug --enable-tap-tests \
#            --quiet \
#            --prefix=$(pwd)/install
#            # если поменять префикс на такой, .ci не отработает, это какая-то ерунда.
#            # --prefix=$(pwd)/pgsql  
#     
#      echo "world-bin ..."
#      make -sj$(nproc) world-bin
#      
#      cp -r ../.ci .
#      
#      PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress
#      PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery
#
#      export LOG=ci_base/postmaster.log
#      
#      grep VALGRINDERROR ci_base/postmaster.log
#      # +++ regress check in src/test/regress +++ 
##      make -s check
#      
##      make -s -C src/test/recovery check PROVE_FLAGS='--timer'
#
##
##      cd install && (
##        echo "pwd : $(pwd)"
##
##        ./bin/initdb -D ./data -k --no-locale
## 
##        # Check options - postgresql.conf
##        # --snip--
##      
##        ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
##        # Версия и список доступных fdw расширений в базе данных     
##        ./bin/psql --pset=pager=off -d 'postgres' \
##                                    -c "select version();select * from pg_available_extensions where name like '%fdw';"
##        ./bin/pg_ctl stop -D ./data
##      )
#    )
  )
)

cd -
```


### Upgrade


```bash
# Подготовка двух версий ПГ старой и новой для тестирования обновления.
export upd=~/task/16341/upd && mkdir -p ${upd}

cd ${upd} && (

  for version in 'old' 'new'; do
    
    test -d ${version} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${version}
 
    cd ${version} && (
    
      # err commit : 3e246c9cc8b72df61ab23a87a12aa3bff733ac25 on branch origin/16341-ent-16
      branch=''
      test "${version}" = "old" && branch='origin/16341-std-14'
      test "${version}" = "new" && branch='origin/16341-std-18-2'
   
      git fetch --all
      git clean -dfxq
      git reset --hard
      git checkout ${branch}
    
      echo -e "\033[92m repo : $(git remote -v) \033[0m"
      echo -e "\033[92m commit : $(git rev-parse HEAD) \033[0m"
      git status
      
      git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
      echo "configure ... "    
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./configure --enable-debug --enable-tap-tests --quiet --prefix=$(pwd)/install
      
      M_GLOBAL='src/Makefile.global'
      MAJORVERSION=$(sed -n -e 's/MAJORVERSION\s\+=\s\+//; t changed; b; :changed; ;s/\"//; p' ${M_GLOBAL})
      echo -e "\033[92mMAJORVERSION = ${MAJORVERSION}\033[0m"
  
      echo "world-bin ..."
      make -sj$(nproc) install-world-bin
        
  
      cd install && (
        echo "pwd : $(pwd)"

        ./bin/initdb -D ./data -k --no-locale
 
        # Check options - postgresql.conf
        # --snip--
        
        # ${!PG_PATH}/bin/initdb -k -D ${!PG_PATH}/data$version
        # ${!PG_PATH}/bin/initdb -k -D ${!PG_PATH}/data$version --no-locale      
        ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
        # Версия и список доступных fdw расширений в базе данных     
        ./bin/psql --pset=pager=off -d 'postgres' \
                                    -c "select version();select * from pg_available_extensions where name like '%fdw';"
        ./bin/pg_ctl stop -D ./data
      )
      cd ..
    )
    cd ..
  done;
)
cd -
```


```bash
# Проверка апгрейда
export upd=~/task/16341/upd

cd ${upd} && (
  echo; echo 'Upgrade: ------------------------------------------------------------------------------'
  new/install/bin/pg_upgrade \
        -D new/install/data -d old/install/data \
        -B new/install/bin  -b old/install/bin
  
  cd new/install && (
        echo "pwd : $(pwd)"

        # Check options - postgresql.conf
        # --snip--
        
        bin/pg_ctl start -D data -l data/postgresql.logfile

        # Версия и список доступных fdw расширений в базе данных     
        bin/psql --pset=pager=off -d 'postgres' \
                                  -c "select version();select * from pg_available_extensions where name like '%fdw';"
        bin/pg_ctl stop -D data
  )
)
cd -
```







      echo; echo '-----> After --------------------------------------------------------------------------'

#      echo; echo 'Old: ----------------------------------------------------------------------------------'
#      ~/work_dir/pg${old}/bin/pg_ctl start -D ~/work_dir/process_dir/data${old} -l ~/work_dir/pg${old}/bin/logfile && \
#      ~/work_dir/pg${old}/bin/psql -d 'postgres' -c "SELECT version();" && \
#      ~/work_dir/pg${old}/bin/pg_ctl stop -D ~/work_dir/process_dir/data${old}
#      pid=$(ss -xlp | grep .s.PGSQL. | sed -n 's/.*pid=\([0-9]*\).*/\1/p') && [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && kill -9 $pid || echo "socket off"

      echo; echo 'New: ----------------------------------------------------------------------------------'
      ~/work_dir/pg${new}/bin/pg_ctl start -D ~/work_dir/process_dir/data${new} -l ~/work_dir/pg${new}/bin/logfile && \
      ~/work_dir/pg${new}/bin/psql -d 'postgres' -c "SELECT version();" && \
      ~/work_dir/pg${new}/bin/psql -d 'postgres' -c "select * from v;" && \
      ~/work_dir/pg${new}/bin/pg_ctl stop -D ~/work_dir/process_dir/data${new}
      pid=$(ss -xlp | grep .s.PGSQL. | sed -n 's/.*pid=\([0-9]*\).*/\1/p') && [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (kill -9 $pid && echo "kill -9 ${pid}") || echo "socket off"
#      result=$?



