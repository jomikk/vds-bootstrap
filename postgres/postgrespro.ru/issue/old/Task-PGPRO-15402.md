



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
dolphin --new-window ~/pg/ &
```


```bash
# Link 

cd ~/pg
# <Launch from repo git.postgrespro.ru/pgpro-dev/postgrespro>

BRANCHES=~/.br15402
PATCH=${PATCHES}/tasks/pgpro-15402/reproduce.patch

# На origin/ent-master - востпроизведение ошибки будет через применение патча
cat > ${BRANCHES} << EOF
origin/ent-master
EOF

cat > ${BRANCHES} << EOF
origin/ent-13.22-PGPRO-15402
origin/ent-14.19.1-PGPRO-15402
origin/ent-15.14-PGPRO-15402
origin/ent-16.10-PGPRO-15402
origin/ent-17.6-PGPRO-15402
origin/ent-master-PGPRO-15402
EOF

for branch in $(cat ${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout ${branch} || return 1;

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
      --enable-debug \
      --enable-tap-tests \
      --quiet \
      --prefix=$(pwd)/build
  echo '[Ok] configure'  

  make -sj$(nproc) 
  echo '[Ok] build'
  
    
  echo 'make -sj$(nproc) install -> '; make -sj$(nproc) install
  echo 'make -sj$(nproc) -C contrib/postgres_fdw install -> '; make -sj$(nproc) -C contrib/postgres_fdw install

  test "origin/ent-master" == "${branch}" \
    && git apply --check ${PATCH} \
	  && (git apply ${PATCH} && echo "[Ok] git apply patch") || (echo "[No] git apply patch")

  make -s -C contrib/postgres_fdw check
  
  # make -sj$(nproc) check
  # echo '[Ok] check'

#  make -s -C src/bin/pg_upgrade check PG_TEST_NOCLEAN=1 PG_TEST_EXTRA=t/006_offset
  
done
```




### 2.1 Запуск Valgrind используя CI скрипты

Не делаем make install прежде тестов CI с Valgrind, в случае, когда необходимо прлучить артефакты
от запущенного кластера ПГ, необходимо после их получения, перед началом тестов CI - удалить установленный ПГ.

```bash
cd ~/pg
# <Launch from repo git.postgrespro.ru/pgpro-dev/postgrespro>

BRANCHES=~/.br15402
PATCH=${PATCHES}/tasks/pgpro-15402/reproduce.patch

# На origin/ent-master - востпроизведение ошибки будет через применение патча
cat > ${BRANCHES} << EOF
origin/ent-master
EOF

cat > ${BRANCHES} << EOF
origin/ent-13.22-PGPRO-15402
origin/ent-14.19.1-PGPRO-15402
origin/ent-15.14-PGPRO-15402
origin/ent-16.10-PGPRO-15402
origin/ent-17.6-PGPRO-15402
origin/ent-master-PGPRO-15402
EOF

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
  git checkout ${branch}

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og"  ./configure \
    --enable-debug \
    --enable-tap-tests \
    --quiet \
    --prefix=$(pwd)/build
  
  echo 'make -sj$(nproc) install -> '; make -sj$(nproc) install
  echo 'make -sj$(nproc) -C contrib/postgres_fdw install -> '; make -sj$(nproc) -C contrib/postgres_fdw install

  {
    echo "build"
    date
  } | tee -a ~/valgrind.log

  PYTHONMALLOC=malloc .ci/run_install_check --valgrind contrib/postgres_fdw

  {
    echo "ci_base/postmaster.log: $(date)"
    grep VALGRINDERROR ci_base/postmaster.log
  } | tee -a ~/valgrind.log

done
```


```bash
pgpro-git; go-git; 
grep VALGRINDERROR ci_base/postmaster.log
```

### 3. Запуск с санитайзерами GCC


```bash
# На собранном /usr/bin/gcc недостает библиотек,, либо ссылок на библиотеки, собираем на /usr/bin/gcc-15

cd ~/pg
# <Launch from repo git.postgrespro.ru/pgpro-dev/postgrespro>

BRANCHES=~/.br15402

# На origin/ent-master - востпроизведение ошибки будет через применение патча
cat > ${BRANCHES} << EOF
origin/ent-master
EOF

cat > ${BRANCHES} << EOF
origin/ent-13.22-PGPRO-15402
origin/ent-14.19.1-PGPRO-15402
origin/ent-15.14-PGPRO-15402
origin/ent-16.10-PGPRO-15402
origin/ent-17.6-PGPRO-15402
origin/ent-master-PGPRO-15402
EOF


LOGFILE=~/combinator11599.log

export QA_UTILS=~/Development/Repo/git.postgrespro.ru/qa/utils/

chmod a+x ${QA_UTILS}/combinator.py
    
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

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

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

      
  echo 'make -sj$(nproc) install -> '; make -sj$(nproc)
  echo 'make -sj$(nproc) -C contrib/postgres_fdw install -> '; make -sj$(nproc) -C contrib/postgres_fdw
 
  {
    echo "build"
    date
  } | tee -a ${LOGFILE}

  make -s -k -C contrib/postgres_fdw  check;
  
  {
    echo "contrib/postgres_fdw  check"
    date
  } | tee -a ${LOGFILE}
  
  LABEL=$(echo ${branch} | sed -n 's/origin\///p')
    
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
             
#      NO_TEMP_INSTALL=1 \
#      TEMP_CONFIG=${QA_UTILS}/extra.conf \
#      EXTRA_REGRESS_OPTS="--launcher=${QA_UTILS}/combinator.py" \
#      COMBINATOR_HISTORY_DIR=${COMB_DIR} \
#      make check > ${QA_UTILS}/check_${IDATE}.log 2>&1;
#      
#      echo "combinator + make check"
    
      NO_TEMP_INSTALL=1 \
      TEMP_CONFIG=${QA_UTILS}/extra.conf \
      EXTRA_REGRESS_OPTS="--launcher=${QA_UTILS}/combinator.py" \
      COMBINATOR_HISTORY_DIR=${COMB_DIR} \
      make -C contrib/postgres_fdw check > ${QA_UTILS}/check_${IDATE}_e.log 2>&1;
      
      echo "combinator + contrib/postgres_fdw check"
        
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
coredumpctl list | grep 2025-10-10

coredumpctl gdb 42641
bt
```

