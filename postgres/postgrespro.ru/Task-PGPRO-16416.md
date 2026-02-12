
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

### Task

```bash
# Собираем БД на std на котором XID is 32bit, проверяем версию и останавливаем БД.
# ----------------------------------------------------------------------------------------------------------------------
# ----------------------------------------------------------------------------------------------------------------------
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16416/
export patch=./../patch/log-16416-2.patch

export pgpro=ent-18
export upstream=origin/PGPRO-16416-ent-18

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
    echo -e "\033[92mRepo : $(git remote -v) \033[0m"
    echo -e "\033[92mCommit : $(git rev-parse HEAD) \033[0m"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    git apply --check ${patch} \
        && (git apply ${patch} && echo -e "\033[32m[Ok] git apply patch:\033[0m${patch}") \
        || echo -e "\033[31m[No] git apply patch:\033[0m${patch}"
    mkdir -p build
    cd build && (
      echo "configure ..." 
      # # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
        --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
        --quiet --prefix=$(pwd)/install

      # # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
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
      
        echo "Check options - postgresql.conf; $(date)"
        sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${CONF}
        sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${CONF}
        sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${CONF}
        sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${CONF}
        # io_method : 'worker' 'sync' 'io_uring'
        sed -i "s/^#\?io_method = .*$/io_method = sync/" ${CONF}
        # sed -i "s/^#\?io_max_concurrency = .*$/io_max_concurrency = 4/" ${CONF}
        # sed -i "s/^#\?autovacuum = .*$/autovacuum = off/" ${CONF}
        # sed -i "s/^#\?autovacuum_worker_slots = .*$/autovacuum_worker_slots = 1/" ${CONF}
        # sed -i "s/^#\?autovacuum_naptime = .*$/autovacuum_naptime = 10000min/" ${CONF}
  
        sed -n '/^log_min_messages/{=;p}' ${CONF}
        sed -n '/^log_min_error_statement/{=;p}' ${CONF}
        sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
        sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
        sed -n '/io_method/{=;p}' ${CONF}
        sed -n '/io_max_concurrency/{=;p}' ${CONF}
        sed -n '/autovacuum/{=;p}' ${CONF}
        sed -n '/autovacuum_worker_slots/{=;p}' ${CONF}
        sed -n '/autovacuum_naptime/{=;p}' ${CONF}
      
        ./bin/pg_ctl start -D ./data -l ${LOG}
        ./bin/psql --pset=pager=off -d 'postgres' \
                                    -c "select pg_backend_pid(), version();"
        # Не останавливаем для проведения installcheck
        # ./bin/pg_ctl stop -D ./data
      )
      cd ..
      # Сделает все тесты которые по сути директории в src/test 
      # make -s -C src/test installcheck

      valgrind make -s -C src/test/recovery installcheck PROVE_TESTS=t/018_page_repair.pl
      valgrind make -s -C src/test/recovery installcheck PROVE_TESTS=t/018_page_repair_failure.pl
  
    )
  )
)

ss -xlp | grep .s.PGSQL.
cd -
```


```bash
export task=~/task/16416/
export pgpro=ent-18

cat > ${task}/${pgpro}/build/install/test-1.sql << EOF

select version();

-- Создаем таблицу и наполняем данными
CREATE TABLE critical_data (
    id SERIAL PRIMARY KEY,
    data TEXT NOT NULL,
    created_at TIMESTAMP DEFAULT NOW()
);

INSERT INTO critical_data (data)
SELECT md5(random()::text) FROM generate_series(1, 100000);

-- Для симуляции повреждения страниц, запоминаем путь к файлу таблицы
SELECT pg_relation_filepath('critical_data');
EOF

cd ${task}/${pgpro}/build/install/ && 
(
  # Check options - postgresql.conf
  export LOG=./data/postgresql.logfile
  export CONF=./data/postgresql.conf
  
  # io_method : 'worker' 'sync' 'io_uring'
  sed -i "s/^#\?io_method = .*$/io_method = sync/" ${CONF}
  
  ./bin/pg_ctl $(test -f ./data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./data -l ${LOG}
  ./bin/psql --pset=pager=off -d 'postgres' -f 'test-1.sql'
  ./bin/pg_ctl stop -D ./data 
)
cd -
```

```bash
export task=~/task/16416/
export pgpro=ent-18


cd ${task}/${pgpro}/build/install/ && 
(
  export fp=./data/base/5/16385
  test -f ${fp} \
    && (dd if=/dev/urandom of=${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted') \
    || echo 'the file is NOT corrupted'

)
cd -
``` 


```bash
export task=~/task/16416/
export pgpro=ent-18

cat > ${task}/${pgpro}/build/install/test-2.sql << EOF

select version();

-- 5. Пытаемся прочитать данные (должна быть ошибка)
SELECT * FROM critical_data WHERE id = 5;
EOF

cat > ${task}/${pgpro}/build/install/test-3.sql << EOF

CREATE EXTENSION IF NOT EXISTS pg_surgery;

-- Проверяем, установлено ли расширение в системе
SELECT * FROM pg_available_extensions WHERE name = 'pg_surgery';

-- Проверяем, создано ли в текущей БД
SELECT * FROM pg_extension WHERE extname = 'pg_surgery';

-- Пытаемся восстановить
SELECT pg_repair_page('critical_data'::regclass, 1);

SELECT * FROM critical_data WHERE id = 5;
EOF


cd ${task}/${pgpro}/build/install/ && 
(
  # Check options - postgresql.conf
  export LOG=./data/postgresql.logfile
  export CONF=./data/postgresql.conf
  
  ./bin/pg_ctl $(test -f ./data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./data -l ${LOG}
  ./bin/psql --pset=pager=off -d 'postgres' -f 'test-2.sql'
  ./bin/psql --pset=pager=off -d 'postgres' -f 'test-3.sql'
  ./bin/pg_ctl stop -D ./data 
  
  coredumpctl list | grep 2026-02-11
)
cd -
```

```bash
# Если патч был наложен, то всегда можем посмотреть как отрабатывает БД на измененном коде.
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16416/
export pgpro=ent-18

cd ${task}/${pgpro}/build/ && 
(
  
  tokens=(
    'walsender.c:356:InitWalSender'
    'walsender.c:392:InitWalSender'
    'walsender.c:2802:ProcessStandbyRepairBlockMessage'
    'walsender.c:2915:WalSndLoop'
    'walsender.c:2961:WalSndLoop'
    'walsender.c:4178:WalSndIsRepairingReplicaRun'
    'walsender.c:4874:WalSndReleaseRepairBlock'
    'walsender.c:4877:WalSndReleaseRepairBlock'
    'block_repair.c:36:RepairCorruptedBlock'
    'block_repair.c:53:RepairCorruptedBlock'
    'block_repair.c:69:RepairCorruptedBlock'
    'bufmgr.c:1669:ProcessReadBuffersResult'
    'bufmgr.c:3148:MarkBufferDirtyIoLocked'
    'bufmgr.c:7520:ProcessPageRepair'
    'bufmgr.c:7674:buffer_readv_complete_one'
    'VALGRINDERROR'
  );
    
  logs=(
    'install/data/postgresql.logfile'
    'src/test/recovery/tmp_check/log/018_page_repair_failure_master.log'
    'src/test/recovery/tmp_check/log/018_page_repair_failure_standby.log'
  );
    
    
  for log in "${logs[@]}"; do
    echo "log : ${log}"
    for token in "${tokens[@]}"; do grep ${token} ${log} | echo "${token} = $(wc -l)"; done   
  done
)
cd -
```






#### VALGRIND

```bash
# Собираем под Valgrind: world-bin, injection_points. 
# Используем патч для логирования по тестированию и изменения тестов src/test/recovery PROVE_TESTS=t/018_page_*
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16416/
export patch=./../patch/log-16416-t8.patch

export pgpro=valg-ent-18
export upstream=origin/PGPRO-16416-ent-18
#export upstream=c4925682b2d601bf41abb0c0f05d6421c980477b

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
    echo -e "\033[92mRepo : $(git remote -v) \033[0m"
    echo -e "\033[92mCommit : $(git rev-parse HEAD) \033[0m"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    git apply --check ${patch} \
        && (git apply ${patch} && echo -e "\033[32m[Ok] git apply patch:\033[0m${patch}") \
        || echo -e "\033[31m[No] git apply patch:\033[0m${patch}"
    
      echo "configure ..." 
      # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./configure \
        --enable-debug --enable-tap-tests --enable-injection-points \
        --quiet --prefix=$(pwd)/install
      
      echo "install-world-bin ..."
      make -sj$(nproc) world-bin
      make -s -C src/test/modules/injection_points install

      # PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery PROVE_TESTS=t/018_page_repair.pl
      # PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery PROVE_TESTS=t/018_page_repair_failure.pl
      # PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress

      # echo "$(pwd)/ci_base/postmaster.log"
      # grep VALGRINDERROR ci_base/postmaster.log    
  )
)
ss -xlp | grep .s.PGSQL.
cd -
```

```bash
# Запускаем 018_page_* под Valgrind, после проверяем наличие токенов в логах.
# ----------------------------------------------------------------------------------------------------------------------
check_log(){
  tokens=(
    'walsender.c:356:InitWalSender'
    'walsender.c:392:InitWalSender'
    'walsender.c:2802:ProcessStandbyRepairBlockMessage'
    'walsender.c:2915:WalSndLoop'
    'walsender.c:2961:WalSndLoop'
    'walsender.c:4178:WalSndIsRepairingReplicaRun'
    'walsender.c:4874:WalSndReleaseRepairBlock'
    'walsender.c:4877:WalSndReleaseRepairBlock'
    'block_repair.c:36:RepairCorruptedBlock'
    'block_repair.c:53:RepairCorruptedBlock'
    'block_repair.c:69:RepairCorruptedBlock'
    'bufmgr.c:1669:ProcessReadBuffersResult'
    'bufmgr.c:3148:MarkBufferDirtyIoLocked'
    'bufmgr.c:7520:ProcessPageRepair'
    'bufmgr.c:7674:buffer_readv_complete_one'
    'Failed'
    'VALGRINDERROR'
  );
      
  for log in $@; do
    echo "log : ${log}"
    for token in "${tokens[@]}"; do echo "${token} = $(grep -c "${token}" "${log}")"; done   
  done   
}

export task=~/task/16416/
export pgpro=valg-ent-18

test -d '/tmp/postgrespro-ci.lock' && rm -rf '/tmp/postgrespro-ci.lock'

cd ${task}/${pgpro} && ( 
  counter=1
  while true; do 
    echo "$(date '+[%Y-%m-%d %H:%M:%S]') Test, item: ${counter}"
    
#    PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery PROVE_TESTS=t/018_page_repair.pl 2>&1 ; result=$?
#    test $result -eq 0 || break
#    
#    check_log 'ci_base/postmaster.log'
    
    PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery PROVE_TESTS=t/018_page_repair_failure.pl 2>&1 ; result=$?
    test $result -eq 0 || break
    
    check_log 'ci_base/postmaster.log' \
              'src/test/recovery/tmp_check/log/018_page_repair_failure_master.log'  \
              'src/test/recovery/tmp_check/log/018_page_repair_failure_standby.log'
    
    test $(grep -c VALGRINDERROR ci_base/postmaster.log) -eq 0 || break
    test -f ~/stop && break
    ((counter++))
  done
)
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep 2026-02-12
cd -
```



```bash
# Если патч был наложен, то всегда можем посмотреть как отрабатывает БД на измененном коде.
# ----------------------------------------------------------------------------------------------------------------------
check_log(){
  tokens=(
    'walsender.c:356:InitWalSender'
    'walsender.c:392:InitWalSender'
    'walsender.c:2802:ProcessStandbyRepairBlockMessage'
    'walsender.c:2915:WalSndLoop'
    'walsender.c:2961:WalSndLoop'
    'walsender.c:4178:WalSndIsRepairingReplicaRun'
    'walsender.c:4874:WalSndReleaseRepairBlock'
    'walsender.c:4877:WalSndReleaseRepairBlock'
    'block_repair.c:36:RepairCorruptedBlock'
    'block_repair.c:53:RepairCorruptedBlock'
    'block_repair.c:69:RepairCorruptedBlock'
    'bufmgr.c:1669:ProcessReadBuffersResult'
    'bufmgr.c:3148:MarkBufferDirtyIoLocked'
    'bufmgr.c:7520:ProcessPageRepair'
    'bufmgr.c:7674:buffer_readv_complete_one'
    'Failed'
    'VALGRINDERROR'
  );
      
  for log in $@; do
    echo "log : ${log}"
    for token in "${tokens[@]}"; do echo "${token} = $(grep -c "${token}" "${log}")"; done   
  done   
}


export task=~/task/16416/
export pgpro=valg-ent-18

cd ${task}/${pgpro}/ && 
(
  check_log 'ci_base/postmaster.log' \
            'src/test/recovery/tmp_check/log/018_page_repair_failure_master.log' \
            'src/test/recovery/tmp_check/log/018_page_repair_failure_standby.log'
)
cd -
```


```bash
# Собираем БД для Конвертация восстановленной страницы.
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16416/
export patch=./../patch/log-16857-5.patch

export pgpro=ent-master
export upstream=origin/16857-ent-master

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
    echo -e "\033[92mRepo : $(git remote -v) \033[0m"
    echo -e "\033[92mCommit : $(git rev-parse HEAD) \033[0m"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    git apply --check ${patch} \
        && (git apply ${patch} && echo -e "\033[32m[Ok] git apply patch:\033[0m${patch}") \
        || echo -e "\033[31m[No] git apply patch:\033[0m${patch}"
    
      echo "configure ..." 
      # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./configure \
        --enable-debug --enable-tap-tests --enable-injection-points \
        --quiet --prefix=$(pwd)/install
      
      echo "install-world-bin ..."
      make -sj$(nproc) world-bin
      make -s -C src/test/modules/injection_points install

      PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery PROVE_TESTS=t/018_page_repair.pl
      # PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery PROVE_TESTS=t/018_page_repair_failure.pl
      # PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress

      # echo "$(pwd)/ci_base/postmaster.log"
      # grep VALGRINDERROR ci_base/postmaster.log    
  )
)
ss -xlp | grep .s.PGSQL.
cd -
```
```bash
# Собираем БД для Конвертация восстановленной страницы.
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16416/
export patch=./../patch/log-16857-5.patch

export pgpro=ent-master
export upstream=origin/16857-ent-master

mkdir -p ${task}
cd ${task} && (

  cd ${pgpro} && ( 

      PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery PROVE_TESTS=t/018_page_repair.pl
      # PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery PROVE_TESTS=t/018_page_repair_failure.pl
      # PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress

      # echo "$(pwd)/ci_base/postmaster.log"
      # grep VALGRINDERROR ci_base/postmaster.log    
  )
)
ss -xlp | grep .s.PGSQL.
cd -
```


```bash
# Собираем БД для Конвертация восстановленной страницы.
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16416/
export patch=./../patch/log-16857-5.patch

export pgpro=ent-master
export upstream=origin/16857-ent-master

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
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    git apply --check ${patch} \
        && (git apply ${patch} && echo -e "\033[32m[Ok] git apply patch:\033[0m${patch}") \
        || echo -e "\033[31m[No] git apply patch:\033[0m${patch}"
    mkdir -p build
    cd build && (
      echo "configure ..." 
      
      # # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
      CC='/usr/bin/gcc' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure \
        --enable-debug --enable-tap-tests \
        --quiet --prefix=$(pwd)/install
      
      # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
      # CC='/usr/bin/gcc -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
      #   --enable-debug --enable-tap-tests \
      #   --without-readline --without-zlib --without-icu \
      #   --quiet --prefix=$(pwd)/install
        
      echo "install-world-bin ..."
      make -sj$(nproc) install-world-bin
      make -s -C src/test/modules/injection_points install
      cd install && (
        echo "pwd : $(pwd)"
        # ./bin/initdb -D ./data -k --no-locale
        ./bin/initdb -D ./data -k
        ./bin/pg_ctl start -D ./data -l ./data/postgresql.logfile
        ./bin/psql --pset=pager=off -d 'postgres' \
                                    -c "select pg_backend_pid(), version();"
        ./bin/pg_ctl stop -D ./data
      )
    )
  )
)
cd -
```


```bash
# pg_upgrade. 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16416/
export old=valg-ent-18
export new=ent-master
#16416/ent-master/src/test/recovery/tmp_check/t_018_page_repair_master_data/pgdata/
#16416/ent-master/ci_install/bin/
cd ${task}/${new}/ci_install/ && 
(
  export new_data=src/test/recovery/tmp_check/t_018_page_repair_master_data/pgdata
  export old_data=src/test/recovery/tmp_check/t_018_page_repair_failure_master_data/pgdata
  export old_bin=ci_install/bin
  ./bin/pg_upgrade \
     -D ${task}/${new}/${new_data} -d ${task}/${old}/${old_data} \
     -B ./bin                      -b ${task}/${old}/${old_bin}; result=$?

  test $result -eq 0 && 
  (
    echo '[Ok] pg_upgrade'
  
    export LOG=./data/postgresql.logfile
  
    ./bin/pg_ctl $(test -f ./data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./data -l ${LOG}
    sleep 3
  
    grep 'convert_heap' ${LOG} | echo "convert_heap = $(wc -l)"
    grep 'convert_page' ${LOG} | echo "convert_page = $(wc -l)"
    grep '387:compute_xid_min_max' ${LOG} | echo "387:compute_xid_min_max = $(wc -l)"
    grep '392:compute_xid_min_max' ${LOG} | echo "392:compute_xid_min_max = $(wc -l)"
    grep '397:compute_xid_min_max' ${LOG} | echo "397:compute_xid_min_max = $(wc -l)"
    grep '404:compute_xid_min_max' ${LOG} | echo "404:compute_xid_min_max = $(wc -l)"
    grep '408:compute_xid_min_max' ${LOG} | echo "408:compute_xid_min_max = $(wc -l)"
    grep '412:compute_xid_min_max' ${LOG} | echo "412:compute_xid_min_max = $(wc -l)"
    grep 'HeapTupleSafeGetUpdateXid' ${LOG} | echo "HeapTupleSafeGetUpdateXid = $(wc -l)"
    grep 'repack_heap_tuples' ${LOG} | echo "repack_heap_tuples = $(wc -l)"
    grep 'buffer_readv_complete' ${LOG} | echo "buffer_readv_complete = $(wc -l)"
    grep 'buffer_readv_report' ${LOG} | echo "buffer_readv_report = $(wc -l)"
    grep 'shared_buffer_readv_complete_local' ${LOG} | echo "shared_buffer_readv_complete_local = $(wc -l)"
    grep 'MultiXactIdSafeGetUpdateXid' ${LOG} | echo "MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep '1528:MultiXactIdSafeGetUpdateXid' ${LOG} | echo "1528:MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep '1537:MultiXactIdSafeGetUpdateXid' ${LOG} | echo "1537:MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep '1606:MultiXactIdSafeGetUpdateXid' ${LOG} | echo "1606:MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep '1622:MultiXactIdSafeGetUpdateXid' ${LOG} | echo "1622:MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep '1676:MultiXactIdSafeGetUpdateXid' ${LOG} | echo "1676:MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep '1747:MultiXactIdSafeGetUpdateXid' ${LOG} | echo "1747:MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep ':MultiXactIdSafeGetUpdateXid' ${LOG}
    
    # ./bin/psql --pset=pager=off -d 'postgres' -f ${task}/check.sql  
    # ./bin/psql --pset=pager=off -d 'postgres' -f ${task}/query.sql  
    ./bin/psql --pset=pager=off -d 'postgres' \
                                -c "select pg_backend_pid(), version(); select * from test where id < 2000;"

    grep 'convert_heap' ${LOG} | echo "convert_heap = $(wc -l)"
    grep 'convert_page' ${LOG} | echo "convert_page = $(wc -l)"
    grep '387:compute_xid_min_max' ${LOG} | echo "387:compute_xid_min_max = $(wc -l)"
    grep '392:compute_xid_min_max' ${LOG} | echo "392:compute_xid_min_max = $(wc -l)"
    grep '397:compute_xid_min_max' ${LOG} | echo "397:compute_xid_min_max = $(wc -l)"
    grep '404:compute_xid_min_max' ${LOG} | echo "404:compute_xid_min_max = $(wc -l)"
    grep '408:compute_xid_min_max' ${LOG} | echo "408:compute_xid_min_max = $(wc -l)"
    grep '412:compute_xid_min_max' ${LOG} | echo "412:compute_xid_min_max = $(wc -l)"
    grep 'HeapTupleSafeGetUpdateXid' ${LOG} | echo "HeapTupleSafeGetUpdateXid = $(wc -l)"
    grep 'repack_heap_tuples' ${LOG} | echo "repack_heap_tuples = $(wc -l)"
    grep 'buffer_readv_complete' ${LOG} | echo "buffer_readv_complete = $(wc -l)"
    grep 'buffer_readv_report' ${LOG} | echo "buffer_readv_report = $(wc -l)"
    grep 'shared_buffer_readv_complete_local' ${LOG} | echo "shared_buffer_readv_complete_local = $(wc -l)"
    grep 'MultiXactIdSafeGetUpdateXid' ${LOG} | echo "MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep '1528:MultiXactIdSafeGetUpdateXid' ${LOG} | echo "1528:MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep '1537:MultiXactIdSafeGetUpdateXid' ${LOG} | echo "1537:MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep '1606:MultiXactIdSafeGetUpdateXid' ${LOG} | echo "1606:MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep '1622:MultiXactIdSafeGetUpdateXid' ${LOG} | echo "1622:MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep '1676:MultiXactIdSafeGetUpdateXid' ${LOG} | echo "1676:MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep '1747:MultiXactIdSafeGetUpdateXid' ${LOG} | echo "1747:MultiXactIdSafeGetUpdateXid = $(wc -l)"
    grep ':MultiXactIdSafeGetUpdateXid' ${LOG}
    
    # ./bin/pg_ctl stop -D ./data    
  
  ) || echo '[Err] pg_upgrade'
)
ss -xlp | grep .s.PGSQL.
cd -
```








```text
необходимо удалит даректорию /tmp/postgrespro-ci.lock в случае сообщения
mkdir: cannot create directory ‘/tmp/postgrespro-ci.lock’: File exists
```


```sql
-- zero_damaged_pages (boolean) #
-- При выявлении повреждённого заголовка страницы Postgres Pro обычно сообщает об ошибке и прерывает текущую транзакцию. 
-- Если параметр zero_damaged_pages включён, вместо этого система выдаёт предупреждение, 
-- обнуляет повреждённую страницу в памяти и продолжает обработку. 
-- Это поведение разрушает данные, а именно все строки в повреждённой странице. 
-- Однако включив его, вы можете обойти ошибку и получить строки из неповреждённых страниц, которые могут находиться в таблице.
select * from pg_settings;

```

#### 1.Протестировать поведение системы в случае синхронного и асинхронного режима чтения файлов.


```text
# Изменим настройки в postgresql.conf для тестов

Конфигурация для синхронного режима (default):

synchronous_commit = on
fsync = on
full_page_writes = on
wal_sync_method = fsync  # или fdatasync

Конфигурация для асинхронного режима:

synchronous_commit = off
fsync = off  # ОПАСНО! Только для тестов!
full_page_writes = off

```











### Log

```c++
static void
ProcessStandbyRepairBlockMessage(void)
{
	const char *bufBlock,
			   *message;
	elog(LOG, "[src//backend//replication//walsender.c:2802:ProcessStandbyRepairBlockMessage]: %d", 0);
	if (pg_atomic_read_membarrier_u32(&WalSndCtl->block_repair_walsnd_pid) != MyProcPid
		|| !RprBlockState->need_repair)
	{
		ereport(WARNING,
				(errmsg("walsender doesn't expect a repair block from a walreceiver")));
		return;
	}

	elog(DEBUG1, "process repair block from the standby");
```

```bash
# Если патч был наложен, то всегда можем посмотреть как отрабатывает БД на измененном коде.
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16416/
export pgpro=valg-ent-18

cd ${task}/${pgpro}/ && 
(
  export LOG=./ci_base/postmaster.log
  tokens=(
    'walsender.c:356:InitWalSender'
    'walsender.c:392:InitWalSender'
    'walsender.c:2802:ProcessStandbyRepairBlockMessage'
    'walsender.c:2915:WalSndLoop'
    'walsender.c:2961:WalSndLoop'
    'walsender.c:4178:WalSndIsRepairingReplicaRun'
    'walsender.c:4874:WalSndReleaseRepairBlock'
    'walsender.c:4877:WalSndReleaseRepairBlock'
    'block_repair.c:36:RepairCorruptedBlock'
    'block_repair.c:53:RepairCorruptedBlock'
    'block_repair.c:69:RepairCorruptedBlock'
    'bufmgr.c:1669:ProcessReadBuffersResult'
    'bufmgr.c:3148:MarkBufferDirtyIoLocked'
    'bufmgr.c:7520:ProcessPageRepair'
    'bufmgr.c:7674:buffer_readv_complete_one'
  )
  for token in "${tokens[@]}"; do grep ${token} ${LOG} | echo "${token} = $(wc -l)"; done    
)
cd -
```

```terminaloutput
$ grep -r 'elog(LOG, \"\[src'
src/backend/replication/walsender.c:    elog(LOG, "[src//backend//replication//walsender.c:356:InitWalSender]: %d", 0);
src/backend/replication/walsender.c:    elog(LOG, "[src//backend//replication//walsender.c:392:InitWalSender]: %d", 1);
src/backend/replication/walsender.c:    elog(LOG, "[src//backend//replication//walsender.c:2802:ProcessStandbyRepairBlockMessage]: %d", 0);
src/backend/replication/walsender.c:    elog(LOG, "[src//backend//replication//walsender.c:2915:WalSndLoop]: %d", 0);
src/backend/replication/walsender.c:    elog(LOG, "[src//backend//replication//walsender.c:2961:WalSndLoop]: %d", (int) RprBlockState->need_repair);
src/backend/replication/walsender.c:    elog(LOG, "[src//backend//replication//walsender.c:4178:WalSndIsRepairingReplicaRun]: %d", 0);
src/backend/replication/walsender.c:    elog(LOG, "[src//backend//replication//walsender.c:4874:WalSndReleaseRepairBlock]: %d", 0);
src/backend/replication/walsender.c:    elog(LOG, "[src//backend//replication//walsender.c:4877:WalSndReleaseRepairBlock]: %d", 1);
src/backend/storage/buffer/block_repair.c:      elog(LOG, "[src//backend//storage//buffer//block_repair.c:36:RepairCorruptedBlock]: %d", 0);
src/backend/storage/buffer/block_repair.c:      elog(LOG, "[src//backend//storage//buffer//block_repair.c:53:RepairCorruptedBlock]: %d", 1);
src/backend/storage/buffer/block_repair.c:      elog(LOG, "[src//backend//storage//buffer//block_repair.c:69:RepairCorruptedBlock]: %d", 2);
src/backend/storage/buffer/bufmgr.c:    elog(LOG, "[src//backend//storage//buffer//bufmgr.c:1669:ProcessReadBuffersResult]: %d", 0);
src/backend/storage/buffer/bufmgr.c:    elog(LOG, "[src//backend//storage//buffer//bufmgr.c:1675:ProcessReadBuffersResult]: %d", 1);
src/backend/storage/buffer/bufmgr.c:    elog(LOG, "[src//backend//storage//buffer//bufmgr.c:3148:MarkBufferDirtyIoLocked]: ID: %d", buffer);
src/backend/storage/buffer/bufmgr.c:    elog(LOG, "[src//backend//storage//buffer//bufmgr.c:7520:ProcessPageRepair]: %d", 0);
src/backend/storage/buffer/bufmgr.c:    elog(LOG, "[src//backend//storage//buffer//bufmgr.c:7675:buffer_readv_complete_one]: %d", 0);
```




