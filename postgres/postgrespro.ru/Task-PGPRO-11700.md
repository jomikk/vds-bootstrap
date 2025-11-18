

### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ss -tulpn | grep :14886
```

### Guid
```bash
cat /proc/sys/kernel/random/uuid
```




### Base test.


```bash
# Link 

cd ~/pg
# <Launch from repo git.postgrespro.ru/pgpro-dev/postgrespro>

BRANCHES=~/.br11700
PATCH=~/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru/patches/tasks/pgpro-13400/t_002_pg_upgrade.patch

cat > ${BRANCHES} << EOF
11700-ent-master-2
11700-ent-17
11700-ent-16
11700-ent-15
11700-ent-14
11700-ent-13
EOF

cat > ${BRANCHES} << EOF
11700-ent-15
EOF

for branch in $(cat ${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout ${branch} || return 1;

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
      --enable-debug \
      --enable-tap-tests \
      --quiet \
      --prefix=$(pwd)/build
  echo '[Ok] configure'  

  make -sj$(nproc) 
  echo '[Ok] build'

#  make -sj$(nproc) check
#  echo '[Ok] check'
  
  # git apply --check ${PATCH} || return 1;
  PG_TEST_NOCLEAN=1 PG_TEST_EXTRA=t/006_offset make -s -C src/bin/pg_upgrade check
  
#  
#  make -sj$(nproc) install 
#  echo '[Ok] install'
#  
#  ./build/bin/initdb -D ./build/data -k --no-locale
#
#  ./build/bin/pg_ctl start -D ./build/data -l ./build/data/logfile
#  echo '[Ok] start'
#  
#  ss -xlp | grep .s.PGSQL.
#   
#  make -sj$(nproc) installcheck
#  echo '[Ok] installcheck'
#  
#  ./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile
#  echo '[Ok] stop'
#  
#  ss -xlp | grep .s.PGSQL.
  
done
```

### 2. Запуск под Valgrind (только стандартные regress тесты)



```bash
# Link

cd ~/pg

BRANCHES=~/.br11700

cat > ${BRANCHES} << EOF
11700-ent-master-2
11700-ent-17
11700-ent-16
11700-ent-15
11700-ent-14
11700-ent-13
EOF

#cat > ${BRANCHES} << EOF
#11700-ent-master-2
#EOF

date | tee -a ~/valgrind.log

for branch in $(cat ${BRANCHES}); do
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
 
  {
    echo "build"
    date
  } | tee -a ~/valgrind.log

  PYTHONMALLOC=malloc .ci/run_install_check --valgrind -C src/bin/pg_upgrade
  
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

BRANCHES=~/.br11700
LOGFILE=~/combinator11700.log

export QA_UTILS=~/Development/Repo/git.postgrespro.ru/qa/utils/

chmod a+x ${QA_UTILS}/combinator.py

cd ~/pg

cat > ${BRANCHES} << EOF
11700-ent-master-2
11700-ent-17
11700-ent-16
11700-ent-15
11700-ent-14
11700-ent-13
EOF


export PG_TEST_EXTRA=big_values

for branch in $(cat ${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  {
    echo "branch: ${branch}"
    date
  } | tee -a ${LOGFILE}
  
  git clean -dfxq
  git reset --hard
  git checkout -f -B build ${branch}

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"

  export ASAN_OPTIONS=detect_leaks=0:abort_on_error=1:disable_coredump=0:strict_string_checks=1:check_initialization_order=1:strict_init_order=1:detect_odr_violation=0:detect_stack_use_after_return=0
   
  CC='/usr/bin/gcc-15' \
  CFLAGS="-std=gnu17 -O0 -Wall" \
  CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=nonnull-attribute -fstack-protector" \
  LDFLAGS="-fsanitize=address -fsanitize=undefined -static-libasan"  \
    ./configure \
      --enable-debug \
      --enable-tap-tests --enable-cassert \
      --quiet \
      --prefix=$(pwd)/build
     
  {
    echo "configure"
    date
  } | tee -a ${LOGFILE}

      
  make -sj$(nproc)
#  make -sj$(nproc) -C contrib/rum
  
  {
    echo "build"
    date
  } | tee -a ${LOGFILE}

#  make -s -k -C contrib/rum  check;
  
#  {
#    echo "contrib/rum  check"
#    date
#  } | tee -a ${LOGFILE}
  
  LABEL=$(echo ${branch}) # | sed -n 's/origin\///p')
    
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
      PG_TEST_NOCLEAN=1 PG_TEST_EXTRA=t/006_offset make -s -C src/bin/pg_upgrade check > ${QA_UTILS}/check_${IDATE}.log 2>&1;
      
      echo "combinator + make check"
    
#      NO_TEMP_INSTALL=1 \
#      TEMP_CONFIG=${QA_UTILS}/extra.conf \
#      EXTRA_REGRESS_OPTS="--launcher=${QA_UTILS}/combinator.py" \
#      COMBINATOR_HISTORY_DIR=${COMB_DIR} \
#      make -C contrib/rum check > ${QA_UTILS}/check_${IDATE}_e.log 2>&1;
#      
#      echo "combinator + contrib/rum check"
        
      cp -f src/test/regress/log/* ${COMB_DIR}/log/
      
      sleep 3;
    
#      if coredumpctl --no-pager --since=2025-11-11 | grep -E "$(seq -s ':|' 9 23):" || grep '\(: runtime error:\|AddressSanitizer\)' -r src/test/regress/log/; 
#      then
#        echo "FAIL"; break;
#      fi;
    done;
done
```

























