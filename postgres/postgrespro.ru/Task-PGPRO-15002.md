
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

```bash
# Исправить компилятор в кэше
sudo rm /usr/lib64/ccache/gcc
sudo ln -s /usr/bin/gcc /usr/lib64/ccache/gcc
gcc --version
# gcc (GCC) 15.2.1 20260123 (Red Hat 15.2.1-7)
# Copyright (C) 2025 Free Software Foundation, Inc.
# This is free software; see the source for copying conditions.  There is NO
# warranty; not even for MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE
```


### Pro

postgres_fdw — PostgreS Foreign Data Wrapper. 
Расширение PostgreSQL для доступа к таблицам в другой базе PostgreSQL как к локальным.

```bash
# Build
# ---------------------------------------------------------
: '
 Многострочный комментарий в bash.
 Bash не выполняет код внутри кавычек после оператора пустышки - получается комментарий.
 : — это встроенная команда-пустышка (аналог true), после неё - аргументы, которые не выполняются.
 : выполняет пустую операцию, а '...' передаёт всё как один строковый аргумент.
 Важно: перед первым апострофом и после второго нужен пробел.
 Символ обратного апострофа (grave accent / backtick или «бэктик») выглядит как апостроф (наклонен влево). 
'
{
  export repo=~/task/15002/ent-master;
  
  # Вариант, когда директория сборки отделена от директории депозитария.
  # export build=${repo}/build;
  # Вариант, когда сборка применима и для применения .ci c Valgrind
  export build=${repo};
  
  export install=${build}/install;
  export data=${install}/data;
  
  # export branch=origin/15002-ent-master-rebase;
  export branch=origin/ent-16;
  # export branch=1217af32ad3e02620d3b7685f729f645b8cb031a;
  
  export patch=~/task/patch/15002-v0.patch;  
  export port=54321;
  
  export home=$(pwd);
  mkdir -p ${repo};
}

cd ${repo} && (
  echo "repo : $(pwd)"
  
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && \
    (kill -9 ${pid} && echo "kill pid [${pid}] by socket .s.PGSQL.${port}")
    
  (ls -A . 1>/dev/null 2>&1) && \
    (test -z "$(ls -A . )" && (git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git . ))
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${branch}
  git --no-pager log -n 5 --date=iso --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
    
  git apply --check --allow-empty ${patch} && (git apply --allow-empty ${patch} && echo "git apply ${patch}") || exit 0
  
  mkdir -p ${build}
)
  
cd ${build} && (
  echo "build : $(pwd)"
  echo "configure ..."
  # CC='/usr/bin/gcc-15' 
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND" ${repo}/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
    --prefix=${install} --with-pgport=${port} \
    --quiet

  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) -C src/test/modules/injection_points install
  make -sj$(nproc) -C contrib/postgres_fdw install

  # make -sj$(nproc) -C contrib/postgres_fdw check
  
  mkdir -p ${install}
)

cd ${install} && (
  echo "install : $(pwd)"
  test -d ${data} || ./bin/initdb -D ${data} -k
      
  log=${data}/postgresql.log
  conf=${data}/postgresql.conf
      
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}
     
  sed -n '/^log_min_messages/{=;p}' ${conf}
  sed -n '/^log_min_error_statement/{=;p}' ${conf}
                  
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version();"
  # Не останавливаем для проведения installcheck
  # ./bin/pg_ctl stop -D ${data}
  
  ./bin/psql --pset=pager=off -d postgres -c "\dt"
)
  
cd ${build} && (
  echo "build : $(pwd)"
  
  # Примеры тестов для запуска после сборки.
  
#  echo "installcheck : contrib/postgres_fdw ... "  
#  make -sj$(nproc) -C contrib/postgres_fdw installcheck

#  echo "installcheck : src/test/regress ... "
#  make -sj$(nproc) -C src/test/regress installcheck
 
#  echo "installcheck : src/test/recovery ... "
#  make -sj$(nproc) -C src/test/recovery installcheck
  
   # Получаем выполнение тестов в несколько потоков, выводы об успехе делают микс.
#  echo "installcheck : src/test/* ... "
#  make -sj$(nproc) -C src/test/ installcheck
  
  # Получаем выполнение тестов в один потоко
#  echo "installcheck : src/test/* ... "
#  make -s -C src/test/ installcheck

  # Тесты под Valgrind
#  PYTHONMALLOC=malloc .ci/run_install_check --valgrind contrib/postgres_fdw
#  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress
#  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery
#
#  grep VALGRINDERROR ci_base/postmaster.log

)

cd ${home}
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```





### Valgrind

```bash
# Build
# ---------------------------------------------------------
{
  export repo=~/task/15002/ent-master;
  export build=${repo};
  export install=${build}/install;
  export data=${install}/data;
  
  export branch=origin/15002-ent-master-rebase;
  
  export patch=~/task/patches/15002-v0.patch;  
  export port=5432;
  
  export home=$(pwd);
  mkdir -p ${repo};
}
 
cd ${repo} && (
  echo "repo : $(pwd)"
  
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && \
    (kill -9 ${pid} && echo "kill pid [${pid}] by socket .s.PGSQL.${port}")
    
  (ls -A . 1>/dev/null 2>&1) && \
    (test -z "$(ls -A . )" && (git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git . ))
  
  # git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${branch}
  git --no-pager log -n 5 --date=iso --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
    
  git apply --check --allow-empty ${patch} && (git apply --allow-empty ${patch} && echo "git apply ${patch}") || exit 0
  
  mkdir -p ${build}
)
  
cd ${build} && (
  echo "configure ..."
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND" ${repo}/configure \
    --enable-debug --enable-tap-tests --enable-cassert \
    --prefix=${install} --with-pgport=${port} \
    --quiet
  
  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) -C contrib/postgres_fdw install

  PYTHONMALLOC=malloc .ci/run_install_check --valgrind contrib/postgres_fdw
  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/regress
  PYTHONMALLOC=malloc .ci/run_install_check --valgrind src/test/recovery

  grep VALGRINDERROR ci_base/postmaster.log
  
  mkdir -p ${install}
)

cd ${install} && (
  test -d ${data} || ./bin/initdb -D ${data} -k
      
  log=${data}/postgresql.log
  conf=${data}/postgresql.conf
      
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}
     
  sed -n '/^log_min_messages/{=;p}' ${conf}
  sed -n '/^log_min_error_statement/{=;p}' ${conf}
                  
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version();"
  # Не останавливаем для проведения installcheck
  # ./bin/pg_ctl stop -D ${data}
)
  
cd ${build} && (
  make -sj$(nproc) -C contrib/postgres_fdw installcheck
  make -sj$(nproc) -C src/test/regress installcheck
  make -sj$(nproc) -C src/test/recovery installcheck
)

cd ${home}
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```






```bash
# Check
export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    echo "sleep 10s ... "
    sleep 10
    test -n "$(coredumpctl --no-pager --since="2 minutes ago" 2>/dev/null)" && exit 0;
    test -f ~/stop1 && exit 0;
  done   
)
cd -
rm ~/stop1
coredumpctl --no-pager --since="2 minutes ago"
```

```bash
# Restart
export repo=~/task/17384/ent-master

cd ${repo}/build/install/ && (
  export log=./data/postgresql.log
  ./bin/pg_ctl restart -D ./data -l ${log}
)
cd -
ss -xlp | grep .s.PGSQL.
```

```bash
# Stop
export repo=~/task/17384/ent-master

cd ${repo}/build/install/ && (./bin/pg_ctl stop -D ./data)
cd -
```




### Base test.

```bash
dolphin --new-window ~/pg/ &
```


```bash
# Link 

cd ~/pg
# <Launch from repo git.postgrespro.ru/pgpro-dev/postgrespro>

BRANCHES=~/.br15002

cat > ${BRANCHES} << EOF
origin/15002-ent-master
EOF

for branch in $(cat ${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout ${branch} || return 1;

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O2 -Wall" ./configure \
      --enable-debug \
      --enable-tap-tests \
      --quiet \
      --prefix=$(pwd)/build
  echo '[Ok] configure'  

  make -sj$(nproc) 
  echo '[Ok] build'
  
    
  echo 'make -sj$(nproc) install -> '; make -sj$(nproc) install
  echo 'make -sj$(nproc) -C contrib/postgres_fdw install -> '; make -sj$(nproc) -C contrib/postgres_fdw install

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

BRANCHES=~/.br15002

cat > ${BRANCHES} << EOF
origin/15002-ent-master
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
cd ~/pg
grep VALGRINDERROR ci_base/postmaster.log
```

### 3. Запуск с санитайзерами GCC


```bash
# На собранном /usr/bin/gcc недостает библиотек,, либо ссылок на библиотеки, собираем на /usr/bin/gcc-15

cd ~/pg
# <Launch from repo git.postgrespro.ru/pgpro-dev/postgrespro>

BRANCHES=~/.br15002

cat > ${BRANCHES} << EOF
origin/15002-ent-master
EOF

LOGFILE=~/combinator15002.log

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
coredumpctl list | grep 2025-12-01

coredumpctl gdb 42641
bt
```


### Manager by Makefile


```bash
# move to *.md
cd ~/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru
```

```bash
make -s log BRANCH=origin/15002-ent-master
```

```bash
make -s configure \
  BRANCH=origin/15002-ent-master \
  CFLAGS="-std=gnu17 -O0 -Wall" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests' \
  PREFIX=~/pgpro-install

```


```bash
make -s do-all
```

```bash
make -s do-check EXT=contrib/postgres_fdw 
```



```bash
make -s delete checkout-a96a3a20f6227359b4b7420fc5227a57e16822fc configure \
  CFLAGS="-std=gnu17 -O0 -Wall" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests' \
  PREFIX=~/pgpro-install
```



```bash
make -s do-install
make -s do-install EXT=contrib/postgres_fdw 
```


```bash
make -s initdb start psql stop COMMAND="select version();"
```


```bash
make -s start psql stop COMMAND="select version();"
```

```bash
make -s start
```

```bash

cat > .pgsql << EOF
select version();
create database remote;
create database test;
EOF

make -s psql-f 
```


```bash
make -s delete configure \
  BRANCH=origin/15002-ent-master \
  CFLAGS="-std=gnu17 -O0 -Wall" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests' \
  PREFIX=~/pgpro-install

make -s do-install
make -s do-install EXT=contrib/postgres_fdw

make -s initdb start psql stop COMMAND="select version();"

make -s start

ss -xlp | grep .s.PGSQL.
```


```bash

cat > .pgsql << EOF

DROP SERVER IF EXISTS loopback;

DROP EXTENSION IF EXISTS postgres_fdw;

CREATE EXTENSION postgres_fdw;

CREATE SERVER loopback  FOREIGN DATA WRAPPER postgres_fdw
       OPTIONS (host 'localhost', dbname 'postgres', port '5432');
       
--CREATE USER MAPPING FOR postgres SERVER loopback OPTIONS (user 'jomikk');

--create table accounts (accountid text , balance numeric not null) PARTITION BY HASH(accountid);
--create table accounts_1_local (accountid text , balance numeric not null);
--create table accounts_2_local (accountid text , balance numeric not null);

--create foreign table accounts_1 partition of accounts
--  for values with (modulus 2, remainder 0)
--  server loopback options (table_name 'accounts_1_local');

--create foreign table accounts_2 partition of accounts
--  for values with (modulus 2, remainder 1)
 -- server loopback options (table_name 'accounts_2_local');

 --insert into accounts values ('checking', 600), ('savings', 600);

-- (crash) ---
-- update accounts a1 set balance = 1 from accounts_2 a2 where a1.accountid > a2.accountid;
EOF

make -s psql-f 
```


```bash

cat > .pgsql << EOF

ALTER TABLE accounts DROP PARTITION accounts_1;
ALTER TABLE accounts DROP PARTITION accounts_2;
       
drop table IF EXISTS accounts_1_local;
drop table IF EXISTS accounts_2_local;
drop table IF EXISTS accounts;

CREATE USER MAPPING FOR jomikk SERVER loopback OPTIONS (user 'jomikk');

create table accounts (accountid text , balance numeric not null) PARTITION BY HASH(accountid);
create table accounts_1_local (accountid text , balance numeric not null);
create table accounts_2_local (accountid text , balance numeric not null);


create foreign table accounts_1 partition of accounts
   for values with (modulus 2, remainder 0)
server loopback options (table_name 'accounts_1_local');

create foreign table accounts_2 partition of accounts
   for values with (modulus 2, remainder 1)
server loopback options (table_name 'accounts_2_local');

insert into accounts values ('checking', 600), ('savings', 600);

-- (crash) ---
update accounts a1 set balance = 1 from accounts_2 a2 where a1.accountid > a2.accountid;
EOF

make -s psql-f 
```




```bash
coredumpctl list | grep 2025-12-02

coredumpctl gdb 42641
bt
```




```bash

cat > .pgsql << EOF
CREATE TABLE measurement (
    city_id         int not null,
    logdate         date not null,
    peaktemp        int,
    unitsales       int
) PARTITION BY RANGE (logdate);

CREATE TABLE measurement_y2006m02 PARTITION OF measurement
    FOR VALUES FROM ('2006-02-01') TO ('2006-03-01');

CREATE TABLE measurement_y2006m03 PARTITION OF measurement
    FOR VALUES FROM ('2006-03-01') TO ('2006-04-01');

CREATE TABLE measurement_y2006m04 PARTITION OF measurement
    FOR VALUES FROM ('2006-04-01') TO ('2006-05-01');

insert into measurement values (1,'2006-02-01',1,1);
insert into measurement values (2,'2006-03-01',1,1);
insert into measurement values (3,'2006-04-01',1,1);

select ctid, * from measurement;
EOF

make -s psql-f DB='remote'
```


```bash

cat > .pgsql << EOF
create extension postgres_fdw;

create server fdw_oltp_n1 foreign data wrapper postgres_fdw options (host 'localhost', port '5432', dbname 'remote');

CREATE USER MAPPING FOR PUBLIC SERVER fdw_oltp_n1 OPTIONS (password 'postgres');


create foreign table measurement_fdw
    (
        city_id int options (column_name 'city_id') not null,
        logdate date options (column_name 'logdate') not null,
        peaktemp text options (column_name 'peaktemp'),
        unitsales integer options (column_name 'unitsales')
        )
    server fdw_oltp_n1
    options (schema_name 'public', table_name 'measurement');

 

        delete from measurement_fdw
        using (
           select t1.city_id sub_city_id
           from measurement_fdw t1
           where t1.city_id=1
           limit 10000
        ) sub
        where measurement_fdw.city_id = sub.sub_city_id
        returning city_id, logdate, peaktemp, unitsales;
EOF

make -s psql-f DB='test'
```





```bash

cat > .pgsql << EOF
select * from measurement_fdw;
EOF

make -s psql-f  DB='test'

cat > .pgsql << EOF
select * from measurement;
EOF

make -s psql-f  DB='remote'

```



### Problem of Makefile.global

#### Version - 1

```bash
make -s reset configure \
  BRANCH=origin/ent-13.22-PGPRO-15402 \
  CFLAGS="-std=gnu17 -O0 -Wall" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests' \
  PREFIX=~/pgpro-install-2
```

```text
$ pwd
/home/jomikk/pgpro
$ make -sj$(nproc) all
```
> Result - Ok.
---

#### Version - 2

```bash
make -s reset configure \
  BRANCH=origin/ent-13.22-PGPRO-15402 \
  CFLAGS="-std=gnu17 -O0 -Wall" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests' \
  PREFIX=~/pgpro-install-2
```

```bash
make -s do-all
```
> Result - Ok.
---

#### Version - 3

```bash
make -s reset configure do-all \
  BRANCH=origin/ent-13.22-PGPRO-15402 \
  CFLAGS="-std=gnu17 -O0 -Wall" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests' \
  PREFIX=~/pgpro-install-2
```
> Result - Err.

```text
[Run] do-all
Goal Makefile by Repo - all
Location : /home/jomikk/pgpro/
Using GNU make found at /usr/bin/gmake
In file included from /usr/lib/gcc/x86_64-redhat-linux/15/include/nmmintrin.h:31,
                 from pg_crc32c_sse42.c:17:
/usr/lib/gcc/x86_64-redhat-linux/15/include/smmintrin.h: In function ‘pg_comp_crc32c_sse42’:
/usr/lib/gcc/x86_64-redhat-linux/15/include/smmintrin.h:841:1: error: inlining failed in call to ‘always_inline’ ‘_mm_crc32_u64’: target specific option mismatch
  841 | _mm_crc32_u64 (unsigned long long __C, unsigned long long __V)
      | ^~~~~~~~~~~~~
pg_crc32c_sse42.c:38:32: note: called from here
   38 |                 crc = (uint32) _mm_crc32_u64(crc, *((const uint64 *) p));
      |                                ^~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
/usr/lib/gcc/x86_64-redhat-linux/15/include/smmintrin.h:834:1: error: inlining failed in call to ‘always_inline’ ‘_mm_crc32_u32’: target specific option mismatch
  834 | _mm_crc32_u32 (unsigned int __C, unsigned int __V)
      | ^~~~~~~~~~~~~
pg_crc32c_sse42.c:45:23: note: called from here
   45 |                 crc = _mm_crc32_u32(crc, *((const unsigned int *) p));
      |                       ^~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
/usr/lib/gcc/x86_64-redhat-linux/15/include/smmintrin.h:822:1: error: inlining failed in call to ‘always_inline’ ‘_mm_crc32_u8’: target specific option mismatch
  822 | _mm_crc32_u8 (unsigned int __C, unsigned char __V)
      | ^~~~~~~~~~~~
pg_crc32c_sse42.c:64:23: note: called from here
   64 |                 crc = _mm_crc32_u8(crc, *p);
      |                       ^~~~~~~~~~~~~~~~~~~~~
gmake: *** [<builtin>: pg_crc32c_sse42.o] Error 1
gmake: *** [Makefile:42: all-port-recurse] Error 2
gmake: *** [GNUmakefile:11: all-src-recurse] Error 2
make: *** [Makefile:20: all] Error 2
[Err] do-all
make: *** [Makefile:161: do-all] Error 1
jomikk@fedora:postgrespro.ru$ pwd
/home/jomikk/Development/Repo/github.com/jomikk/notes-by/postgres/postgrespro.ru


```
---

```text
Add Makefile.global.in:
[\tab] echo $@" : Count: $(words $(MAKEFILE_LIST)), level: $(MAKELEVEL)"
```

#### Version - 4

```bash
make -s reset configure --debug=mk\
  BRANCH=origin/ent-13.22-PGPRO-15402 \
  CFLAGS="-std=gnu17 -O0 -Wall" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests' \
  PREFIX=~/pgpro-install-2
  
make -s do-all --debug=mk | tee ${PPG_NOTES}/-v-4.txt
```
> Result - Ok
---

#### Version - 5

```bash
make -s reset configure do-all --debug=mk \
  BRANCH=origin/ent-13.22-PGPRO-15402 \
  CFLAGS="-std=gnu17 -O0 -Wall -msse4.2" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests' \
  PREFIX=~/pgpro-install-2 | tee ${PPG_NOTES}/-v-5.txt
```
> Result - Ok
---

#### Version - 6

```bash
make -s reset configure do-all --debug=mk \
  BRANCH=origin/ent-13.22-PGPRO-15402 \
  CFLAGS="-std=gnu17 -O0 -Wall" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests' \
  PREFIX=~/pgpro-install-2 | tee ${PPG_NOTES}/-v-6.txt
```
> Result - Err
---

#### Version - 7

ППГ
1. Удаляем, все деревья сборки ПГ - ~/nodes/
2. Запускаем:

```bash
cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

make -s reset configure2 do-install config2 initdb start psql-f stop \
  BRANCH=origin/ent-13.22-PGPRO-15402 \
  CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
```

```terminaloutput
--snip--

[Run] cluster-config
CC = /usr/bin/gcc-15
CPPFLAGS = -D_GNU_SOURCE
CFLAGS = -Wall -Wmissing-prototypes -Wpointer-arith -Wdeclaration-after-statement -Werror=vla -Wendif-labels -Wmissing-format-attribute 
-Wimplicit-fallthrough=3 -Wcast-function-type -Wformat-security -fno-strict-aliasing -fwrapv -fexcess-precision=standard 
-Wno-deprecated-non-prototype -Wno-format-truncation -Wno-stringop-truncation -g 
-std=gnu17 -O0

--snip--

[Run] cluster-psql
Goal Makefile by Cluster - psql
                                                   version                                                    
--------------------------------------------------------------------------------------------------------------
 PostgreSQL 13.22 on x86_64-pc-linux-gnu, compiled by gcc-15 (GCC) 15.2.1 20250808 (Red Hat 15.2.1-1), 64-bit
(1 row)

--snip--

 CC                | /usr/bin/gcc-15
 CFLAGS            | -Wall -Wmissing-prototypes -Wpointer-arith -Wdeclaration-after-statement -Werror=vla -Wendif-labels 
 -Wmissing-format-attribute -Wimplicit-fallthrough=3 -Wcast-function-type -Wformat-security -fno-strict-aliasing -fwrapv 
 -fexcess-precision=standard -Wno-deprecated-non-prototype -Wno-format-truncation -Wno-stringop-truncation -g 
 -std=gnu17 -O0

```
Если поискать на дереве сборки - /home/jomikk/nodes/1/b - знчение /gcc-15 находим его повсюду.


3. Меняем значения CC_ CFLAGS_ удаляем дерево инсталяции, НЕ удаляя дерево инсталяции и запускаем:

```bash
cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

make -s reset delete-b configure2 do-install config2 delete-d initdb start psql-f stop \
  BRANCH=origin/ent-13.22-PGPRO-15402 \
  CC_='/usr/bin/gcc-14' CFLAGS_="-std=gnu17 -O1" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
```

Так ничего не меняется, т.е . пересобирает с прежними настройками новые не применяются, но если перед configure сделать clean
то все будет пересобрано заново

```bash
cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

make -s reset configure-repeat do-install config2 initdb-repeat start psql-f stop \
  BRANCH=origin/ent-13.22-PGPRO-15402 \
  CC_='/usr/bin/gcc-14' CFLAGS_="-std=gnu17 -O2" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests'
```

```bash
make -s  copy-clone
```



### Footer

```bash
ln -s ~/.config/JetBrains/CLion2025.2/scratches/folder-test ~/pgpro
```



-O0                     # Переменные не оптимизированы, можно менять в GDB
-ggdb3                  # Максимум инфы для GDB (включая макросы #define)
-fno-omit-frame-pointer # Полный backtrace без пропусков фреймов
-g3                     # Отладочная информация максимального уровня

CFLAGS="-O0 -ggdb3 -fno-omit-frame-pointer -g3
 -Wdiscarded-qualifiers -Wunused-value -Werror=maybe-uninitialized
 -Werror=format -Wreturn-type"




















