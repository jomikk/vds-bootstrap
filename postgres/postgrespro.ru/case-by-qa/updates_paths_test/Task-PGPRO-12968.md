

### Base test.


```bash
# Link 

pgpro-git; go-git;
# <Launch from repo git.postgrespro.ru/pgpro-dev/postgrespro>

BRANCHES=.br12968

cat > ~/${BRANCHES} << EOF
12968-ent-master-3
12968-ent-17
12968-ent-16
12968-ent-15
12968-ent-14
12968-ent-13
EOF

for branch in $(cat ~/${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f -B local/${branch#origin/} ${branch}

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
      --enable-debug \
      --enable-tap-tests \
      --quiet \
      --prefix=$(pwd)/build
      
  echo 'make -sj$(nproc) install -> '
  (make -sj$(nproc) install && echo -e "make -sj$(nproc) install -> result \033[92m Ok \033[0m" || echo -e "make -sj$(nproc) install -> \033[91m Err \033[0m" )

  echo 'make -sj$(nproc) -C contrib/pageinspect install -> '
  (make -sj$(nproc) -C contrib/pageinspect install && echo -e "make -sj$(nproc) -C contrib/pageinspect install -> result \033[92m Ok \033[0m" || echo -e "make -sj$(nproc) -C contrib/pageinspect install -> result \033[91m Err \033[0m" ) 
 
  ./build/bin/initdb -D ./build/data -k --no-locale
   
  ./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile
    
  make -s -C contrib/pageinspect check installcheck
    
  ./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile
  
done
```


### 2.1 Запуск Valgrind используя CI скрипты

```bash
# Link 
pgpro-git; go-git;
# <Launch from repo git.postgrespro.ru/pgpro-dev/postgrespro>

BRANCHES=.br12968

cat > ~/${BRANCHES} << EOF
12968-ent-master-3
12968-ent-17
12968-ent-16
12968-ent-15
12968-ent-14
12968-ent-13
EOF

export PG_TEST_EXTRA=big_values

date | tee -a ~/valgrind.log

for branch in $(cat ~/${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  {
    echo "branch: ${branch}"
    date
  } | tee -a ~/valgrind.log
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f -B local/${branch#origin/} ${branch}

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og"  ./configure \
    --enable-debug \
    --enable-tap-tests \
    --quiet \
    --prefix=$(pwd)/build
  
  make -sj$(nproc)
  make -sj$(nproc) -C contrib/pageinspect 
  
  {
    echo "build"
    date
  } | tee -a ~/valgrind.log

  PYTHONMALLOC=malloc .ci/run_install_check --valgrind contrib/pageinspect

  {
    echo "ci_base/postmaster.log: $(date)"
    grep VALGRINDERROR ci_base/postmaster.log
  } | tee -a ~/valgrind.log

done
```



### 3. Запуск с санитайзерами GCC

```bash
# Clone to postgrespro-sanitize

cd ~/Development/Repo/git.postgrespro.ru
rm -rf pgpro-dev/postgrespro-sanitize
git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ./pgpro-dev/postgrespro-sanitize
cd pgpro-dev/postgrespro-sanitize
```


```bash
# На собранном /usr/bin/gcc недостает библиотек,, либо ссылок на библиотеки, собираем на /usr/bin/gcc-15

cd ~/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro-sanitize

BRANCHES=.br12968

cat > ~/${BRANCHES} << EOF
12968-ent-master-3
12968-ent-17
12968-ent-16
12968-ent-15
12968-ent-14
12968-ent-13
EOF

export PG_TEST_EXTRA=big_values

for branch in $(cat ~/${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  {
    echo "branch: ${branch}"
    date
  } | tee -a ~/asan.log
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout ${branch}

  test -d build && rm -rf build

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"

  CC='/usr/bin/gcc-15' \
  CFLAGS="-std=gnu17 -O0 -Wall" \
  CPPFLAGS="-Og \
        -fsanitize=address \
        -fsanitize=undefined \
        -fno-sanitize-recover=all \
        -fno-sanitize=nonnull-attribute \
        -fstack-protector" \
  LDFLAGS="-fsanitize=address -fsanitize=undefined -static-libasan"  \
    ./configure \
      --enable-debug \
      --enable-tap-tests --enable-cassert \
      --quiet \
      --prefix=$(pwd)/build
      
  make -sj$(nproc)
  make -sj$(nproc) -C contrib/pageinspect
  
  {
    echo "build"
    date
  } | tee -a ~/asan.log
  
  export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0
  make -s -k -C contrib/pageinspect  check;
  
  {
    echo "contrib/pageinspect  check"
    date
  } | tee -a ~/asan.log

done
```



```text
# not ok 293   + partition_by_reference                      4 ms
# (test process exited with exit code 2)
# parallel group (2 tests):  oidjoins event_trigger

sudo coredumpctl list | grep 2025-11-10

coredumpctl gdb 42641
bt

Enable debuginfod for this session? (y or [n]) y
Debuginfod has been enabled.
To make this setting permanent, add 'set debuginfod enabled on' to .gdbinit.
[Thread debugging using libthread_db enabled]
Using host libthread_db library "/lib64/libthread_db.so.1".
Core was generated by `/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/42a18590e80c411c6698c7ef8dee53953786008e/ref-sched-last/Code/tmp_install/home/jomikk/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build/42a18590e80c411c6698c7ef8dee53953786008e/ref-sched-last/Code/../Server/bin/postgres '' '' '' '' '' '' '''.
Program terminated with signal SIGSEGV, Segmentation fault.
#0  0x0000000000c23bf4 in WriteCrashQueries (fd=86) at crash_queries.c:265
265             crash_write1(queryDesc->sourceText);
(gdb) bt
...
```



### Combinator


```bash
pgpro-git; go-git; 

BRANCHES=.br12968

cat > ~/${BRANCHES} << EOF
12968-ent-master-3
12968-ent-17
12968-ent-16
12968-ent-15
12968-ent-14
12968-ent-13
EOF

git clean -dfxq
git reset --hard
git checkout 12968-ent-master-3

test -d build && rm -rf build

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og"  ./configure \
  --enable-debug \
  --enable-tap-tests \
  --quiet \
  --prefix=$(pwd)/build

  echo -e "\033[92m configure ok \033[0m"
  
rm /tmp/combinator/*;

export PG_TEST_EXTRA=big_values

for i in $(seq 10); do
  echo "iteration ${i}";
  date; 
  
   
  export ASAN_OPTIONS=detect_stack_use_after_return=0:detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0 
  
  make -sj$(nproc)
  make -sj$(nproc) -C contrib/pageinspect
  
  echo -e "\033[92m build ok \033[0m"
 
#  EXTRA_REGRESS_OPTS="--launcher=/home/jomikk/Downloads/combinator.py" \
#  make -s -k -C contrib/pageinspect check &> ~/check1.log;
#  
  EXTRA_REGRESS_OPTS="--launcher=/home/jomikk/Downloads/combinator.py" \
  make -s -k check &> ~/check2.log;
  
  sleep 2;
  
  echo -e "\033[92m contrib/pageinspect check ok \033[0m"
  
#    if coredumpctl --no-pager --since=2025-11-10; then
#      echo "FAIL";
#      break;
#    fi;
done;
```


```bash
# интервал отбора за время указанное в интервале 18 21 это в часах: 18, 19, 20, 21 
coredumpctl --no-pager --since=2025-11-10 | grep -E "$(seq -s ':|' 18 22):"
```




# https://git.postgrespro.ru/qa/utils


```bash
# Build

export QA_UTILS=~/Development/Repo/git.postgrespro.ru/qa/utils/

cd ${QA_UTILS}

#cat > extra.conf << EOF
#fsync = off
#client_min_messages = log
#log_min_messages = notice
#log_min_error_statement = log
#log_connections = on
#log_disconnections = on
#log_line_prefix = '%m|%u|%d|%c|'
#log_statement = 'all'
#log_autovacuum_min_duration = 0
#EOF

pgpro-git; go-git; 

BRANCHES=~/.br12968

cat > ${BRANCHES} << EOF
12968-ent-17
12968-ent-16
12968-ent-15
12968-ent-14
12968-ent-13
EOF

LOGFILE=${QA_UTILS}/combinator.log

for branch in $(cat ${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  {
    echo "branch: ${branch}"
    date
  } | tee -a ${LOGFILE}
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout ${branch}

  test -d build && rm -rf build

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  
  export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0
  
  # make: *** [src/Makefile.global:465: temp-install] Error 1; make: Target 'check' not remade because of errors.
  # export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1

  CC='/usr/bin/gcc-15' \
  CFLAGS="-std=gnu17 -O0 -Wall" \
  CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=nonnull-attribute -fstack-protector" \
  LDFLAGS="-fsanitize=address -fsanitize=undefined -static-libasan" \
    ./configure \
      --enable-debug \
      --enable-tap-tests --enable-cassert \
      --quiet \
      --prefix=$(pwd)/build
      
  make -sj$(nproc)
  make -sj$(nproc) -C contrib/pageinspect
  
  {
    echo "configure+build"
    date
  } | tee -a ${LOGFILE}
  
  make -s -k check
  
  {
    echo "check"
    date
  } | tee -a ${LOGFILE}
  
  make -s -k -C contrib/pageinspect  check;
  
  {
    echo "contrib/pageinspect  check"
    date
  } | tee -a ${LOGFILE}

  LABEL=$(echo ${branch})
    
    for i in $(seq 10); do
      IDATE=$(date +"%Y%m%d_%H%M%S_%3N")
           
      echo -e "\033[31mIteration ${i}\033[0m";
      echo "date: ${IDATE}"
    
      COMB_DIR=${QA_UTILS}/${LABEL}/comb_${IDATE}
      mkdir -p ${COMB_DIR}
      mkdir -p ${COMB_DIR}/log
      
#      # Makefile.global
#      NO_TEMP_INSTALL=1 \
#      TEMP_CONFIG=${QA_UTILS}/extra.conf \
#      EXTRA_REGRESS_OPTS="--launcher=${QA_UTILS}/combinator.py"
#      # combinator.py
#      COMBINATOR_HISTORY_DIR=${QA_UTILS}/${LABEL}/comb_${IDATE}
             
      NO_TEMP_INSTALL=1 \
      TEMP_CONFIG=${QA_UTILS}/extra.conf \
      EXTRA_REGRESS_OPTS="--launcher=${QA_UTILS}/combinator.py" \
      COMBINATOR_HISTORY_DIR=${COMB_DIR} \
      make check > ${QA_UTILS}/check_${IDATE}.log 2>&1;
      
      echo "combinator + make check"
    
      NO_TEMP_INSTALL=1 \
      TEMP_CONFIG=${QA_UTILS}/extra.conf \
      EXTRA_REGRESS_OPTS="--launcher=${QA_UTILS}/combinator.py" \
      COMBINATOR_HISTORY_DIR=${COMB_DIR} \
      make -C contrib/pageinspect check > ${QA_UTILS}/check_${IDATE}_e.log 2>&1;
      
      echo "combinator + contrib/rum check"
        
      cp -f src/test/regress/log/* ${COMB_DIR}/log/
      
      sleep 3;
    
#      if coredumpctl --no-pager --since=2025-11-11 | grep -E "$(seq -s ':|' 9 23):" || grep '\(: runtime error:\|AddressSanitizer\)' -r src/test/regress/log/; 
#      then
#        echo "FAIL"; break;
#      fi;
    done;
done
```



```bash
pgpro-git; go-git; 

export QA_UTILS=~/Development/Repo/git.postgrespro.ru/qa/utils/

chmod a+x ${QA_UTILS}/combinator.py

for i in $(seq 100); do
  echo -e "\033[31mIteration ${i}\033[0m";
  date;
  
  IDATE=$(date +"%Y%m%dT%H%M%SF%3N")
  
  if test -d /tmp/combinator/; then
    cp -f /tmp/combinator/* ${QA_UTILS}/${IDATE}/
    rm -f /tmp/combinator/*;
  fi 
  
  NO_TEMP_INSTALL=1 \
  TEMP_CONFIG=${QA_UTILS}/extra.conf \
  EXTRA_REGRESS_OPTS="--launcher=${QA_UTILS}/combinator.py" \
  make check > ${QA_UTILS}/check_${IDATE}.log 2>&1;

  NO_TEMP_INSTALL=1 \
  TEMP_CONFIG=${QA_UTILS}/extra.conf \
  EXTRA_REGRESS_OPTS="--launcher=${QA_UTILS}/combinator.py" \
  make -C contrib/pageinspect check > ${QA_UTILS}/check_e_${IDATE}.log 2>&1;
    
  sleep 3;

  if coredumpctl --no-pager --since=2025-11-11 | grep -E "$(seq -s ':|' 9 23):" || grep '\(: runtime error:\|AddressSanitizer\)' -r src/test/regress/log/; 
  then
    echo "FAIL"; break;
  fi;
  
  if coredumpctl --no-pager --since=2025-11-11 | grep -E "$(seq -s ':|' 9 23):" || grep '\(: runtime error:\|AddressSanitizer\)' -r contrib/pageinspect/log/; 
  then
    echo "FAIL"; break;
  fi;
done;
```


```bash
sudo find / -type d -name "combinator"
```

```bash
BRANCHES=~/.br12968

cat > ${BRANCHES} << EOF
12968-ent-master-3
EOF

cat ${BRANCHES}

for branch in $(cat ${BRANCHES}); do
  echo ${branch}
  LABEL=$(echo ${branch} | sed -n 's/origin\///p')
  echo ${branch}
  echo ${LABEL}
   echo "sss"
done;

```











