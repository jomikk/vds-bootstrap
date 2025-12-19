

### На дисках NVMe SSD


```bash
cd ~/pgpro

git fetch --all
git clean -dfxq
git reset --hard
git checkout origin/15782-1c-master

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" \
  ./configure --enable-debug --enable-tap-tests --enable-pgpro-tune --quiet --prefix=$(pwd)/build

make -sj$(nproc) install-world-bin

./build/bin/initdb -D ./build/data -k --tune=1c --no-locale

echo "Check options - postgresql.conf" && \
sed -n '/effective_io_concurrency/{=;p}' ./build/data/postgresql.conf && \
sed -n '/random_page_cost/{=;p}' ./build/data/postgresql.conf && \
echo "- = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = -"

./build/bin/pg_ctl start -D ./build/data -l ./build/data/postgresql.logfile
  
cat > .pgsql << EOF
select version();
EOF

./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql  
  
./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile
cd -
```
```terminaloutput
Check options - postgresql.conf
201
#effective_io_concurrency = 16          # 1-1000; 0 disables issuing multiple simultaneous IO requests
202
#maintenance_io_concurrency = 16        # 1-1000; same as effective_io_concurrency
923
effective_io_concurrency = 500 #  for NVMe SSD
924
#effective_io_concurrency = 200 # for SATA SSD
925
#effective_io_concurrency = 1 # for HDD
437
#random_page_cost = 4.0                 # same scale as above
926
random_page_cost = '1.1' #  for NVMe SSD
927
#random_page_cost = 1.3  # for SATA SSD
928
#random_page_cost = 4.0  # for HDD

```


```bash
make -s tree-show

make -s tree-ls-pgdata
```


```bash
cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

make -s configure2 do-install-world config2 initdb-repeat start psql-f stop \
  BRANCH=origin/15782-1c-master \
    CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
    CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-pgpro-tune' \
      INITDB_PARAMS="--tune=1c"
```

```text
[Run] cluster-initdb
Goal Makefile by Cluster - initdb
The files belonging to this database system will be owned by user "jomikk".
This user must also own the server process.

The database cluster will be initialized with locale "en_US.UTF-8".
The default database encoding has accordingly been set to "UTF8".
The default text search configuration will be set to "english".

Data page checksums are enabled.

creating directory /home/jomikk/nodes/1/d ... ok
creating subdirectories ... ok
selecting dynamic shared memory implementation ... posix
selecting default "max_connections" ... 100
selecting default "autovacuum_worker_slots" ... 16
selecting default "shared_buffers" ... 128MB
selecting default time zone ... Europe/Moscow
creating configuration files ... ok
performing automatic tunning ... ok
running bootstrap script ... 2025-12-04 07:09:21.277 GMT [84162] LOG:  unrecognized configuration parameter "enable_sorted_merge_join" in file "/home/jomikk/nodes/1/d/postgresql.conf" line 903
2025-12-04 07:09:21.277 GMT [84162] FATAL:  configuration file "/home/jomikk/nodes/1/d/postgresql.conf" contains errors
child process exited with exit code 1
initdb: removing data directory "/home/jomikk/nodes/1/d"
[Err] cluster-initdb
```


#### Main test

```bash
BRANCHES=~/.15782

cat > ${BRANCHES} << EOF
origin/15782-1c-13
origin/15782-1c-14
origin/15782-1c-15
origin/15782-1c-16
origin/15782-1c-17
origin/15782-1c-18
origin/15782-1c-master
EOF

cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

for branch in $(cat ${BRANCHES}); do
  
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
  make -s tree-delete reset configure2 do-install-world initdb start psql-f \
    BRANCH=${branch} \
    CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
    CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-pgpro-tune' \
      INITDB_PARAMS="--tune=1c"
      
  make -s do-check do-installcheck
  make -s stop

  echo "Check options - postgresql.conf"
  sed -n '/effective_io_concurrency/{=;p}' $(make -s tree-ls-pgdata)/postgresql.conf
  sed -n '/random_page_cost/{=;p}' $(make -s tree-ls-pgdata)/postgresql.conf
  echo "- = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = -"
  echo
done;
```
> Ok, дождаться успешного влива и теста на 15782-1c-master


### На дисках SATA SSD

```bash
# Склонируем репозиторий ~/pgpro на созданный виртуальный sata ssd
# описание: postgrespro.ru/_qemu.md
cd ~/qemu-kvm/mnt/sata-hdd/

export HUB=git.postgrespro.ru
export PROJECT=pgpro-dev/postgrespro

git clone git@${HUB}:${PROJECT}.git pgpro
#cd ~/qemu-kvm/mnt/sata-hdd/ && git clone file://$(echo ~)/pgpro pgpro

cd -
```

```bash
cd ~/qemu-kvm/mnt/sata-hdd/

export HUB=git.postgrespro.ru
export PROJECT=pgpro-dev/postgrespro

git clone git@${HUB}:${PROJECT}.git pgpro
cd -

cd ~/qemu-kvm/mnt/sata-hdd/pgpro

#git fetch --all
#git clean -dfxq
#git reset --hard
git checkout origin/15782-1c-master

git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" \
  ./configure --enable-debug --enable-tap-tests --enable-pgpro-tune --quiet --prefix=$(pwd)/build

make -sj$(nproc) install-world-bin

./build/bin/initdb -D ./build/data -k --tune=1c --no-locale

echo "Check options - postgresql.conf" && \
sed -n '/effective_io_concurrency/{=;p}' ./build/data/postgresql.conf && \
sed -n '/random_page_cost/{=;p}' ./build/data/postgresql.conf && \
echo "- = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = -"

./build/bin/pg_ctl start -D ./build/data -l ./build/data/postgresql.logfile
  
cat > .pgsql << EOF
select version();
EOF

./build/bin/psql --pset=pager=off -d 'postgres' -f .pgsql  
  
./build/bin/pg_ctl stop -D ./build/data -l ./build/data/logfile
cd -
```
```terminaloutput
Check options - postgresql.conf
201
#effective_io_concurrency = 16          # 1-1000; 0 disables issuing multiple simultaneous IO requests
202
#maintenance_io_concurrency = 16        # 1-1000; same as effective_io_concurrency
923
effective_io_concurrency = 500 #  for NVMe SSD
924
#effective_io_concurrency = 200 # for SATA SSD
925
#effective_io_concurrency = 1 # for HDD
437
#random_page_cost = 4.0                 # same scale as above
926
random_page_cost = '1.1' #  for NVMe SSD
927
#random_page_cost = 1.3  # for SATA SSD
928
#random_page_cost = 4.0  # for HDD
- = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = - = -
```



```bash
cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

make -s tree-delete reset configure2 do-install-world config2 initdb start psql-f stop \
  BRANCH=origin/15782-1c-16 \
    CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
    CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-pgpro-tune' \
      INITDB_PARAMS="--tune=1c"
```






```bash
cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

make -s reset checkout-1df315818aeeb6a44c0ba891ad543837f43b6efd \
  configure-repeat do-install-world config2 \
  initdb-repeat start psql-f stop \
    CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
    CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-pgpro-tune' \
      INITDB_PARAMS="--tune=1c"
```
```text
ok
```


```bash
cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

make -s reset configure-repeat do-install-world config2 \
  BRANCH=origin/15782-1c-master \
    CC_='/usr/bin/gcc-15' CFLAGS_="-std=gnu17 -O0" \
  CONFIGURE_PARAMS='--enable-debug --enable-tap-tests --enable-pgpro-tune'
  
make -s do-install EXT=src/bin/pgpro_tune

```


```bash
cat > .pgsql << EOF
select version(); 
select * from pg_config;
EOF

#export PGPRO_TUNE=1c

make -s initdb-repeat start psql-f stop INITDB_PARAMS="--tune=default"
```


```bash
echo "EDITION : ${EDITION}"
echo "ENABLE_CRASH_INFO : ${ENABLE_CRASH_INFO}"
echo "ENABLE_NLS : ${ENABLE_NLS}"
echo "ENABLE_PGPRO_TUNE : ${ENABLE_PGPRO_TUNE}"
echo "MEMMB : ${MEMMB}"
echo "MVER : ${MVER}"
echo "NCPU : ${NCPU}"
echo "USE_BONJOUR : ${USE_BONJOUR}"
echo "USE_BSD_AUTH : ${USE_BSD_AUTH}"
echo "USE_ICU : ${USE_ICU}"
echo "USE_LDAP : ${USE_LDAP}"
echo "USE_LIBUNWIND : ${USE_LIBUNWIND}"
echo "USE_LIBXML : ${USE_LIBXML}"
echo "USE_LIBXSLT : ${USE_LIBXSLT}"
echo "USE_LLVM : ${USE_LLVM}"
echo "USE_LZ4 : ${USE_LZ4}"
echo "USE_OPENSSL : ${USE_OPENSSL}"
echo "USE_PAM : ${USE_PAM}"
echo "USE_SYSTEMD : ${USE_SYSTEMD}"
echo "USE_ZSTD : ${USE_ZSTD}"

```

./pgpro_tune --config-file=/home/jomikk/nodes/1/d/postgresql.conf -P/home/jomikk/nodes/1/c/share/postgresql/1c.tune --no-default
