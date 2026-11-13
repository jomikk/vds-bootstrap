
Как продолжение по
https://jira.postgrespro.ru/browse/PGPRO-16263


src/backend/storage/buffer/block_repair.c:29
RepairCorruptedBlock can be executed in critical section.


### Sockets
```bash
ss -xlp | grep .s.PGSQL.
```
```bash
ps aux | grep bin/[p]ostgres
```
```bash
# Принудительное переключение (потеряет изменения!)
git checkout -f origin/16857-ent-18
```

```text
$ gcc --target-help
The following options are target specific:
  --param=x86-stlf-window-ninsns= Instructions number above which STFL stall penalty can be compensated.
  --param=x86-stv-max-visits=<1,1000000> The maximum number of use and def visits when discovering a STV chain before the discovery is aborted.
  -m128bit-long-double        sizeof(long double) is 16.
  -m16                        Generate 16bit i386 code.
  -m32                        Generate 32bit i386 code.
  -m3dnow                     Support 3DNow! built-in functions.

Проверьте поддержку -m32 вашим gcc-15:
bash
/usr/bin/gcc-15 -m32 --print-multi-lib

Убедитесь, что у вас установлены 32-битные библиотеки:
bash
# Для Ubuntu/Debian:
sudo apt-get install gcc-multilib libc6-dev-i386

# Для Fedora/RHEL:
sudo dnf install glibc-devel.i686 libgcc.i686 -y

Проверьте что файл X собран под 32х битную систему
$ file example.o
example.o: ELF 32-bit LSB relocatable, Intel 80386, version 1 (SYSV), not stripped

$ readelf -h example.o | grep "Class\|Machine"
  Class:                             ELF32
  Machine:                           Intel 80386

Проверить архитектуру ядра
bash
# Проверка режима ядра (до запуска linux32)
uname -m

# После запуска linux32
linux32 uname -m

Результаты:
- x86_64        - 64-битный режим
- i686, i386    - 32-битный режим  
```

```text
jomikk@fedora:~$ ssh -p 22065 test@tstfrm5.l.postgrespro.ru
The authenticity of host '[tstfrm5.l.postgrespro.ru]:22065 ([10.5.0.15]:22065)' can't be established.
ED25519 key fingerprint is SHA256:QHSZSqHCNdzwwjbEjKtIVSXMZd7RbuxIDqfoYSEgXkY.
This key is not known by any other names.
Are you sure you want to continue connecting (yes/no/[fingerprint])? yes
Warning: Permanently added '[tstfrm5.l.postgrespro.ru]:22065' (ED25519) to the list of known hosts.
test@tstfrm5.l.postgrespro.ru's password: 
Linux debian 6.1.0-42-686-pae #1 SMP PREEMPT_DYNAMIC Debian 6.1.159-1 (2025-12-30) i686

The programs included with the Debian GNU/Linux system are free software;
the exact distribution terms for each program are described in the
individual files in /usr/share/doc/*/copyright.

Debian GNU/Linux comes with ABSOLUTELY NO WARRANTY, to the extent
permitted by applicable law.
Last login: Tue Feb 10 04:18:03 2026 from 127.0.0.1
test@debian:~$ 
test@debian:~$ 
test@debian:~$ 
test@debian:~$ exit
logout
Connection to tstfrm5.l.postgrespro.ru closed.
jomikk@fedora:~$ 
jomikk@fedora:~$ sshpass -p 'TestPass1' ssh -p 22065 test@tstfrm5.l.postgrespro.ru
Linux debian 6.1.0-42-686-pae #1 SMP PREEMPT_DYNAMIC Debian 6.1.159-1 (2025-12-30) i686

The programs included with the Debian GNU/Linux system are free software;
the exact distribution terms for each program are described in the
individual files in /usr/share/doc/*/copyright.

Debian GNU/Linux comes with ABSOLUTELY NO WARRANTY, to the extent
permitted by applicable law.
Last login: Tue Feb 10 04:42:49 2026 from 127.0.0.1
test@debian:~$ 

```

### pg_upgrade

```bash
# for VM
export task=~/task/16857/


#export pgpro=std-17
#export upstream=origin/std-17
#export pgpro=std-18
#export upstream=origin/std-18

#export pgpro=ent-17
#export upstream=origin/ent-17
#export pgpro=ent-18
#export upstream=origin/ent-18

#export pgpro=std-17
#export upstream=origin/std-17
#export pgpro=ent-18
#export upstream=origin/ent-18

export pgpro=std-18
export upstream=origin/std-18
#export pgpro=ent-18
#export upstream=origin/ent-18

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.5432") || echo "[None] <pid> by socket .s.PGSQL.5432"
      
  test -d ${pgpro} || git clone https://git.postgrespro.ru/pgpro-dev/postgrespro.git ${pgpro}
  
  cd ${pgpro} && ( 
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
      # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
      CC='/usr/bin/gcc' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure \
        --enable-debug --enable-tap-tests \
        --without-readline --without-zlib --without-icu \
        --quiet --prefix=$(pwd)/install
      echo "install-world-bin ..."
      make -sj$(nproc) install-world-bin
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
        ./bin/pg_ctl stop -D ./data
      )
    )
  )
)

ss -xlp | grep .s.PGSQL.
cd -
```


```bash
# Собираем БД на std на котором XID is 32bit, проверяем версию и останавливаем БД.
# ----------------------------------------------------------------------------------------------------------------------
# ----------------------------------------------------------------------------------------------------------------------
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/
export patch=./../patch/By17131.patch

#export pgpro=std-17
#export upstream=origin/std-17
#export pgpro=std-18
#export upstream=origin/std-18

#export pgpro=ent-17
#export upstream=origin/ent-17
export pgpro=ent-18
export upstream=origin/ent-18

#export pgpro=std-17
#export upstream=origin/std-17
#export pgpro=ent-18
#export upstream=origin/ent-18

#export pgpro=std-18
#export upstream=origin/std-18
#export pgpro=ent-18
#export upstream=origin/ent-18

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
      # CC='/usr/bin/gcc' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure \
      #   --enable-debug --enable-tap-tests \
      #   --quiet --prefix=$(pwd)/install
      
      # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
      CC='/usr/bin/gcc -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
        --enable-debug --enable-tap-tests \
        --without-readline --without-zlib --without-icu \
        --quiet --prefix=$(pwd)/install
        
      echo "install-world-bin ..."
      make -sj$(nproc) install-world-bin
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
# ----------------------------------------------------------------------------------------------------------------------
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/

#export old=std-17
#export new=std-18
# ok

export old=ent-17
export new=ent-18
# ok

#export old=std-17
#export new=ent-18
# old and new pg_controldata maximum TOAST chunk sizes are invalid or do not match Failure, exiting

#export old=std-18
#export new=ent-18
# old and new pg_controldata maximum TOAST chunk sizes are invalid or do not match Failure, exiting

cd ${task}/${new}/build/install/ && 
(
  ./bin/pg_upgrade \
     -D ./data -d ${task}/${old}/build/install/data \
     -B ./bin  -b ${task}/${old}/build/install/bin; result=$?
)
cd -
```
```
drwxr-xr-x 10 test test 4096 Feb 10 06:23 ent-18
drwxr-xr-x 10 test test 4096 Feb 10 06:19 std-18
test@debian:~$
test@debian:~$
test@debian:~$ export task=~/task/16857/
export old=std-18
export new=ent-18

cd ${task}/${new}/build/install/ &&
(
./bin/pg_upgrade \
-D ./data -d ${task}/${old}/build/install/data \
-B ./bin  -b ${task}/${old}/build/install/bin; result=$?
)
cd -
Performing Consistency Checks
-----------------------------
Checking cluster versions                                     ok
Checking cluster editions                                     ok

old and new pg_controldata maximum TOAST chunk sizes are invalid or do not match
Failure, exiting
/home/test
test@debian:~$
test@debian:~$

```



### Task


```bash
# Собираем БД на std на котором XID is 32bit, проверяем версию и останавливаем БД.
# ----------------------------------------------------------------------------------------------------------------------
# ----------------------------------------------------------------------------------------------------------------------
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/

#export pgpro=std-17
#export upstream=origin/std-17
#export pgpro=std-18
#export upstream=origin/std-18

#export pgpro=ent-17
#export upstream=origin/ent-17
#export pgpro=ent-18
#export upstream=origin/ent-18

#export pgpro=std-17
#export upstream=origin/std-17
#export pgpro=ent-18
#export upstream=origin/ent-18

#export pgpro=std-18
#export upstream=origin/std-18
export pgpro=ent-18
export upstream=origin/ent-18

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
    mkdir -p build
    cd build && (
      echo "configure ..." 
      # 
#      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure \
#        --enable-debug --enable-tap-tests \
#        --quiet --prefix=$(pwd)/install     
      # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
      CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
        --enable-debug --enable-tap-tests \
        --without-readline --without-zlib --without-icu \
        --quiet --prefix=$(pwd)/install
      echo "install-world-bin ..."
      make -sj$(nproc) install-world-bin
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
        # sed -i "s/^#\?io_method = .*$/io_method = io_uring/" ${CONF}
        sed -i "s/^#\?io_max_concurrency = .*$/io_max_concurrency = 4/" ${CONF}
        sed -i "s/^#\?autovacuum = .*$/autovacuum = off/" ${CONF}
        sed -i "s/^#\?autovacuum_worker_slots = .*$/autovacuum_worker_slots = 1/" ${CONF}
        sed -i "s/^#\?autovacuum_naptime = .*$/autovacuum_naptime = 10000min/" ${CONF}
  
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
        ./bin/pg_ctl stop -D ./data
      )
      cd ..
      # Сделает все тесты которые по сути директории в src/test 
      # make -s -C src/test installcheck
  
    )
  )
)

ss -xlp | grep .s.PGSQL.
cd -
```


```bash
# Собираем БД на ent на котором XID is 64bit, проверяем версию и останавливаем БД.
# ----------------------------------------------------------------------------------------------------------------------
# ----------------------------------------------------------------------------------------------------------------------
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/
export pgpro=ent
export upstream=origin/16857-ent-18
export patch=./../patch//log-16857-3.patch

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
      # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./../configure --enable-debug --enable-tap-tests \
        --quiet --prefix=$(pwd)/install     
      # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
#      CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
#        --enable-debug --enable-tap-tests \
#        --without-readline --without-zlib --without-icu \
#        --quiet --prefix=$(pwd)/install
      echo "install-world-bin ..."
      make -sj$(nproc) install-world-bin
      cd install2 && (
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
        # sed -i "s/^#\?io_method = .*$/io_method = io_uring/" ${CONF}
        sed -i "s/^#\?io_max_concurrency = .*$/io_max_concurrency = 4/" ${CONF}
  
        sed -n '/^log_min_messages/{=;p}' ${CONF}
        sed -n '/^log_min_error_statement/{=;p}' ${CONF}
        sed -n '/^log_min_duration_statement/{=;p}' ${CONF}
        sed -n '/^log_min_duration_sample/{=;p}' ${CONF}
        sed -n '/io_method/{=;p}' ${CONF}
        sed -n '/io_max_concurrency/{=;p}' ${CONF}
      
#        ./bin/pg_ctl start -D ./data -l ${LOG}
#        ./bin/psql --pset=pager=off -d 'postgres' \
#                                    -c "select pg_backend_pid(), version();"
#        ./bin/pg_ctl stop -D ./data
      )
    )
  )
)

ss -xlp | grep .s.PGSQL.
cd -
```

```bash
# Портим тупл на странице, путь к файлу таблицы из: select pg_relation_filepath('target_table'); 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/

cd ${task}/std/build/install && (

  # Указываем путь к файлу таблицы
  export fp=./data/base/5/16384
  export lp_off=6576
  export lp_len=51

  # seek=$((8192 + ${lp_off}))  -- 8192 * page_number + offset
  test -f ${fp} && (dd if=/dev/urandom of=${fp} bs=1 count=${lp_len} conv=notrunc seek=$((8192 + ${lp_off})) && echo 'the file is corrupted') || echo 'the file is NOT corrupted'
)

cd -
``` 

```bash
# pg_upgrade. 
# ----------------------------------------------------------------------------------------------------------------------
# ----------------------------------------------------------------------------------------------------------------------
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/
export old=std
export new=ent

cd ${task}/${new}/build/install/ && 
(
  ./bin/pg_upgrade \
     -D ./data -d ${task}/${old}/build/install/data \
     -B ./bin  -b ${task}/${old}/build/install/bin; result=$?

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
                                -c "select pg_backend_pid(), version(); select * from target_table where id < 20;"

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

```terminaloutput

[Ok] pg_upgrade
waiting for server to start.... done
server started
convert_heap = 0
convert_page = 0
compute_xid_min_max = 0
HeapTupleSafeGetUpdateXid = 0
repack_heap_tuples = 0
buffer_readv_complete = 1
buffer_readv_report = 0
shared_buffer_readv_complete_local = 0
MultiXactIdSafeGetUpdateXid = 0
 pg_backend_pid |       current_timestamp       |                                                   version                                                   
----------------+-------------------------------+-------------------------------------------------------------------------------------------------------------
         129609 | 2026-02-06 12:37:20.332967+03 | PostgreSQL 18.1 on x86_64-pc-linux-gnu, compiled by gcc-15 (GCC) 15.2.1 20250808 (Red Hat 15.2.1-1), 64-bit
(1 row)

 id |               data               |         created_at         
----+----------------------------------+----------------------------
  5 | 39c33ff73bbc7693ec28eb815b226448 | 2026-02-06 12:32:47.315782
(1 row)

 count  
--------
 100000
(1 row)

convert_heap = 935
convert_page = 938
compute_xid_min_max = 100000
HeapTupleSafeGetUpdateXid = 0
repack_heap_tuples = 935
buffer_readv_complete = 178
buffer_readv_report = 0
shared_buffer_readv_complete_local = 0
MultiXactIdSafeGetUpdateXid = 0
waiting for server to shut down.... done
server stopped
```

```sql
-- /*
--  * information stored in t_infomask:
--  */
-- #define HEAP_HASNULL			    0x0001	/* has null attribute(s) */
-- #define HEAP_HASVARWIDTH	    	0x0002	/* has variable-width attribute(s) */
-- #define HEAP_HASEXTERNAL		    0x0004	/* has external stored attribute(s) */
-- #define HEAP_HASOID_OLD			0x0008	/* has an object-id field */
-- #define HEAP_XMAX_KEYSHR_LOCK	0x0010	/* xmax is a key-shared locker */
-- #define HEAP_COMBOCID			0x0020	/* t_cid is a combo CID */
-- #define HEAP_XMAX_EXCL_LOCK		0x0040	/* xmax is exclusive locker */
-- #define HEAP_XMAX_LOCK_ONLY		0x0080	/* xmax, if valid, is only a locker */
-- 
-- /* xmax is a shared locker */
-- #define HEAP_XMAX_SHR_LOCK	    (HEAP_XMAX_EXCL_LOCK | HEAP_XMAX_KEYSHR_LOCK)
-- 
-- #define HEAP_LOCK_MASK	(HEAP_XMAX_SHR_LOCK | HEAP_XMAX_EXCL_LOCK | \
-- 						 HEAP_XMAX_KEYSHR_LOCK)
-- #define HEAP_XMIN_COMMITTED		0x0100	/* t_xmin committed */
-- #define HEAP_XMIN_INVALID		0x0200	/* t_xmin invalid/aborted */
-- #define HEAP_XMIN_FROZEN		    (HEAP_XMIN_COMMITTED|HEAP_XMIN_INVALID)
-- #define HEAP_XMAX_COMMITTED		0x0400	/* t_xmax committed */
-- #define HEAP_XMAX_INVALID		0x0800	/* t_xmax invalid/aborted */
-- #define HEAP_XMAX_IS_MULTI		0x1000	/* t_xmax is a MultiXactId */
-- #define HEAP_UPDATED			    0x2000	/* this is UPDATEd version of row */
-- #define HEAP_MOVED_OFF			0x4000	/* moved to another place by pre-9.0
-- 									    	 * VACUUM FULL; kept for binary
-- 									    	 * upgrade support */
-- #define HEAP_MOVED_IN			0x8000	/* moved from another place by pre-9.0
-- 									    	 * VACUUM FULL; kept for binary
-- 										     * upgrade support */
-- #define HEAP_MOVED (HEAP_MOVED_OFF | HEAP_MOVED_IN)
-- 
-- #define HEAP_XACT_MASK			0xFFF0	/* visibility-related bits */

select pg_relation_filepath('target_table');


create extension pageinspect;


select lp as tuple_number,
       t_infomask,
       '0x' || to_hex(t_infomask) as t_infomask_hex_prefixed,
       t_infomask::bit(16) as t_infomask_bits,
    t_infomask2,
       t_infomask::bit(16) as t_infomask_bits,
    t_infomask2::bit(16) as t_infomask2_bits,
    t_xmin as creating_xid,
       t_xmax as deleting_xid,
       t_ctid as current_ctid,
       tuple_data_split('target_table'::regclass, t_data, t_infomask, t_infomask2, t_bits, true)
from heap_page_items(get_raw_page('target_table', 0));


-- Найдем точное смещение кортежа
WITH page_info AS (
    SELECT
        lp,
        lp_off,          -- смещение кортежа от начала страницы
        lp_len,          -- длина кортежа
        t_data           -- данные кортежа (в hex)
    FROM heap_page_items(get_raw_page('target_table', 0))
    --WHERE lp = 15        -- номер кортежа из ctid
)
SELECT * FROM page_info;

-- =====================================================================================================================
-- step 1, session #1
begin;
select pg_backend_pid(), version();
drop table if exists target_table;
create table target_table (id int primary key, data text) with (autovacuum_enabled = false);

insert into target_table values (1, 'initial_value');
insert into target_table values (2, 'initial_value');
insert into target_table select seq.id, 'initial_value' from generate_series(3,10) as seq(id);


commit;


-- step 2, session #1
begin;

select * from target_table where id < 5 for update;

update target_table
set data = 'updated_by_session_1'
where id < 2;

begin autonomous;
update target_table
set data = 'updated_by_session_1_1'
where id = 1;
begin autonomous;
update target_table
set data = 'updated_by_session_1_2'
where id < 2;
begin autonomous;

update target_table
set data = 'updated_by_session_1_3'
where id < 3;
begin autonomous;
update target_table
set data = 'updated_by_session_1_4'
where id < 4;
begin autonomous;
update target_table
set data = 'updated_by_session_1_5'
where id < 5;



-- step 6, session #1
insert into target_table select seq.id, 'initial_value' from generate_series(11,15) as seq(id);

commit;


-- step 3, session #2
begin;
select pg_backend_pid(), version();
update target_table set data = 'updated_by_session_2' where id < 2;

begin autonomous;
update target_table
set data = 'updated_by_session_2_1'
where id = 1;
begin autonomous;
update target_table
set data = 'updated_by_session_2_2'
where id < 2;


-- step 7, session #2
commit;


-- step 4, session #3
begin;
select pg_backend_pid(), version();
select * from target_table where id = 1 for update;
update target_table set data = 'updated_by_session_3' where id = 1;


-- step 5, session #4
begin;
select pg_backend_pid(), version();
update target_table set data = 'updated_by_session_4' where id = 2;

```


```c++
	if (!(tuple->t_data->t_infomask & HEAP_XMAX_INVALID))
	{
		TransactionId xid;
		if (tuple->t_data->t_infomask & HEAP_XMAX_IS_MULTI)
		{
			MultiXactId mxid = HeapTupleGetRawXmax(tuple);

			/*
			 * Also take into account hidden update xid, which can be
			 * extracted by the vacuum.
			 */
			if (tuple->t_data->t_infomask & HEAP_XMAX_LOCK_ONLY)
				xid = InvalidTransactionId;
			else
			{
			   /* область интереса */
```


```sql
-- Создаем тестовую таблицу
drop table if exists target_table;
create table target_table (id int primary key, data text) with (autovacuum_enabled = false);

insert into target_table values (1, 'initial_value');

-- -- Включаем логирование для отладки
-- ALTER SYSTEM SET log_min_messages = 'DEBUG1';
-- ALTER SYSTEM SET log_statement = 'all';
-- SELECT pg_reload_conf();


-- Сессия 1: Первое обновление, которое будет висеть
-- (выполнить в первом окне psql)
begin;
update target_table set data = 'updated_by_session1' where id = 1;
-- НЕ КОММИТИТЬ!
-- Оставить это окно открытым


-- Сессия 2: Второе обновление той же строки
-- (выполнить во втором окне psql)
begin;
update target_table set data = 'updated_by_session2' where id = 1;
-- Будет ждать, так как первая сессия держит блокировку


-- Сессия 3: Третье обновление для создания MultiXact
-- (выполнить в третьем окне psql)
begin;
update target_table set data = 'updated_by_session3' where id = 1;
-- Также будет ждать


-- Вернуться в Сессию 1 и выполнить:
COMMIT;
-- Теперь Сессии 2 и 3 разблокируются и создадут MultiXact

```







```bash
# 2.  Запускаем все возможные installcheck в src/test, смотрим как отрабатывает БД на измененном коде. 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/
export pgpro=ent

cd ${task}/${pgpro}/build/ && 
(
  # ./install/bin/pg_ctl $(test -f ./data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./data -l ${LOG}
  # sleep 5
  
  # Сделает все тесты которые по сути директории в src/test 
  make -s -C src/test installcheck
  
  cd install && (
    
    export LOG=./data/postgresql.logfile

    grep 'convert_heap' ${LOG} | echo "convert_heap = $(wc -l)"
    grep 'convert_page' ${LOG} | echo "convert_page = $(wc -l)"
    grep 'compute_xid_min_max' ${LOG} | echo "compute_xid_min_max = $(wc -l)"
    grep 'HeapTupleSafeGetUpdateXid' ${LOG} | echo "HeapTupleSafeGetUpdateXid = $(wc -l)"
    grep 'repack_heap_tuples' ${LOG} | echo "repack_heap_tuples = $(wc -l)"
    grep 'buffer_readv_complete' ${LOG} | echo "buffer_readv_complete = $(wc -l)"
    grep 'buffer_readv_report' ${LOG} | echo "buffer_readv_report = $(wc -l)"
    grep 'shared_buffer_readv_complete_local' ${LOG} | echo "shared_buffer_readv_complete_local = $(wc -l)"
    grep 'MultiXactIdSafeGetUpdateXid' ${LOG} | echo "MultiXactIdSafeGetUpdateXid = $(wc -l)"
  )
)
ss -xlp | grep .s.PGSQL.
cd -
```



```bash
# 1.1.2 Создаем объекты БД для тестирования на std. 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/
export pgpro=std

cd ${task}/${pgpro}/build/install && (
  
  export LOG=./data/postgresql.logfile

  ./bin/pg_ctl $(test -f ./data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./data -l ${LOG}
  sleep 5
  # ./bin/psql --pset=pager=off -d 'postgres' -f ${task}/data_to_std.sql  
  ./bin/psql --pset=pager=off -d 'postgres' -f ${task}/northwind.sql  
  ./bin/pg_ctl stop -D ./data
)

cd -
```

```bash
# 1.1.2 Создаем объекты БД для тестирования на std. 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/
export pgpro=std

cd ${task}/${pgpro}/build/install && (
  
  export LOG=./data/postgresql.logfile

  #./bin/pg_ctl $(test -f ./data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./data -l ${LOG}
  # sleep 5
  # ./bin/psql --pset=pager=off -d 'postgres' -f ${task}/data_to_std.sql  
  # ./bin/psql --pset=pager=off -d 'postgres' -f ${task}/northwind.sql  
  ./bin/pg_ctl stop -D ./data
)

cd -
```

```bash
# 4 Создаем объекты БД для тестирования, далее будем портить страницу. 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/

cd ${task}/pgpro/build/install && (
  
  export LOG=./data/postgresql.logfile

  ./bin/pg_ctl $(test -f ./data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./data -l ${LOG}
  sleep 5
  ./bin/psql --pset=pager=off -d 'postgres' -f ${task}/step_1.sql  
  ./bin/pg_ctl stop -D ./data
)

cd -
```

```bash
# 5 Портим страницу, путь к файлу таблицы из: select pg_relation_filepath('critical_data'); 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/

# Указываем путь к файлу таблицы
export fp=./data/base/5/86371

cd ${task}/pgpro/build/install && (
  
  test -f ${fp} && (dd if=/dev/urandom of=${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted') || echo 'the file is NOT corrupted'
)

cd -
``` 


```bash
# 6 Попытка восстановить страницу. 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/

cd ${task}/pgpro/build/install && (
  
  export LOG=./data/postgresql.logfile

  ./bin/pg_ctl $(test -f ./data/postmaster.pid && echo 'restart' || echo 'start' ) -D ./data -l ${LOG}
  sleep 5
  ./bin/psql --pset=pager=off -d 'postgres' -f ${task}/step_2.sql  
  # ./bin/pg_ctl stop -D ./data
  
    export LOG=./data/postgresql.logfile

    grep 'convert_heap' ${LOG} | echo "convert_heap = $(wc -l)"
    grep 'convert_page' ${LOG} | echo "convert_page = $(wc -l)"
    grep 'could not convert block' ${LOG} | echo "could not convert block = $(wc -l)"
    grep 'compute_xid_min_max' ${LOG} | echo "compute_xid_min_max = $(wc -l)"
    grep 'HeapTupleSafeGetUpdateXid' ${LOG} | echo "HeapTupleSafeGetUpdateXid = $(wc -l)"
    grep 'repack_heap_tuples' ${LOG} | echo "repack_heap_tuples = $(wc -l)"
    grep 'buffer_readv_complete' ${LOG} | echo "buffer_readv_complete = $(wc -l)"
    grep 'buffer_readv_report' ${LOG} | echo "buffer_readv_report = $(wc -l)"
    grep 'shared_buffer_readv_complete_local' ${LOG} | echo "shared_buffer_readv_complete_local = $(wc -l)"
    grep 'MultiXactIdSafeGetUpdateXid' ${LOG} | echo "MultiXactIdSafeGetUpdateXid = $(wc -l)"
)

cd -
```















```bash
# Если патч был наложен, то всегда можем посмотреть как отрабатывает БД на измененном коде.
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/
export old=std
export new=ent

cd ${task}/${new}/build/install/ && 
(
  export LOG=./data/postgresql.logfile
      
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
)
cd -
```



```bash
# Шаблон структуры деревьев: source, build, install
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/
export upstream=origin/16857-ent-18
export patch=./../patch//log-16857.patch

mkdir -p ${task}
cd ${task} && (

  echo "task folder: $(pwd)"
  
  cd pgpro && ( 
  
    echo "tree source code: $(pwd)"
    
    cd build && (
      
      echo "tree build: $(pwd)"
      
      cd install && (
         echo "tree install: $(pwd)"
      )
    )
  )
)

cd -
```




```bash
# 1.1.1 данные для std. 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/16857/
cd ${task}

cat > data_to_std.sql << EOF

select pg_backend_pid(), current_timestamp, version();

-- 1. создаем тестовую бд
-- create database page_repair_test;

--select * from pg_database;

-- 2. создаем таблицу и наполняем данными
create table critical_data (
                               id serial primary key,
                               data text not null,
                               created_at timestamp default now()
);

insert into critical_data (data)
select md5(random()::text) from generate_series(1, 100000);

-- 3. симулируем повреждение страниц
-- запоминаем путь к файлу таблицы
select pg_relation_filepath('critical_data');

EOF

ls -la
cd -
```


### PGPRO

```bash
# Скрипт подготовки кода и БД под upstream для IDE.
# ----------------------------------------------------------------------------------------------------------------------
export task=~
export upstream=origin/16857-ent-18
#export patch=./../patch/log.patch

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
    # git apply --check ${patch} \
    #     && (git apply ${patch} && echo -e "\033[32m[Ok] git apply patch:\033[0m${patch}") \
    #     || echo -e "\033[31m[No] git apply patch:\033[0m${patch}"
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


## Elog

Базовые спецификаторы:
Спец-р	Тип	                            Пример вывода
%s	    Строка (char*)	                "Hello" → Hello
%c  	Один символ (char)	            'A' → A
%d / %i	Целое число (int)	            42 → 42
%u	    Беззнаковое целое	            42 → 42
%f	    Вещественное (float/double)	    3.14159 → 3.141590
%e / %E	Вещественное в эксп. форме	    1000.0 → 1.000000e+03
%g / %G	Кратчайшее представление	    3.14 → 3.14, 0.0001 → 1e-04
%x / %X	Шестнадцатеричное (нижн/верхн)	255 → ff / FF
%o	    Восьмеричное	                64 → 100
%p	    Указатель (адрес)	            &var → 0x7ffd...
%%	    Символ процента	                %% → %

```c++
elog(LOG, "shmctl(%d, %d, 0) failed: %m", (int) shmid, IPC_RMID);
elog(LOG, "[src//backend//storage//buffer//heap_convert.c:155:convert_page]: pg_class.relkind = %c", rd_rel->relkind);
elog(LOG, "[src//backend//storage//buffer//heap_convert.c:260:convert_heap]: pg_class.relkind = %c", rd_rel->relkind);
elog(LOG, "[src//backend//storage//buffer//heap_convert.c:387:compute_xid_min_max]: %d", 0);
elog(LOG, "[src//backend//storage//buffer//heap_convert.c:428:HeapTupleSafeGetUpdateXid]: %d", 0);
elog(LOG, "[src//backend//storage//buffer//heap_convert.c:521:repack_heap_tuples]: %d", 0);
elog(LOG, "[src//backend//storage//buffer//bufmgr.c:7765:buffer_readv_complete]: is_temp = %d", is_temp);
elog(LOG, "[src//backend//storage//buffer//bufmgr.c:7892:buffer_readv_report]: convfail_count = %u", convfail_count);
elog(LOG, "[src//backend//storage//buffer//bufmgr.c:8013:shared_buffer_readv_complete_local]: convfail_count = %u", convfail_count);
elog(LOG, "[src//backend//access//heap//heapam.c:9010:HeapTupleSafeGetUpdateXid]: %d", 0);
elog(LOG, "[src//backend//access//heap//heapam.c:9017:return MultiXactIdSafeGetUpdateXid]: %d", 0);
```




