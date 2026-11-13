

https://localrepo.l.postgrespro.ru/cert/iso/


```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/17144
mkdir -p ${task} ${task}/patch/ ${task}/tmp/

test -d ${task}/patch/ && (test -f ${task}/patch/empty.patch || touch ${task}/patch/empty.patch)

# export patch1=${task}/patch/empty.patch
# git diff > ~/task/17144/patch/t-1.patch
export patch1=${task}/patch/t-1.patch

export pg=ent-14
export up=origin/ent-14.19

#export pg=ent-master
#export up=origin/ent-master

# Vanilla for Ent
# export up=origin/master

cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.5432 | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.5432") || echo "[None] <pid> by socket .s.PGSQL.5432"

  test -d ${pg} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${pg}
  
  cd ${pg} && (
    # ! Need UDP for: git fetch 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${up}
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    # git --no-pager tag | grep 'REL_18'
    
    git apply --check --allow-empty ${patch1} && (
      git apply --allow-empty ${patch1} 
      echo -e "\033[32m[Ok] git apply patch1 :\033[0m ${patch1}" 
       
      mkdir -p build
      cd build && (
        echo "configure ..."
        #           --enable-svt5 \
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
        CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
          --enable-debug --enable-cassert --enable-svt5 \
          --quiet --prefix=$(pwd)/install
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
        # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
        #   --enable-debug --enable-tap-tests \
        #   --without-readline --without-zlib --without-icu \
        #   --quiet --prefix=$(pwd)/install
        
        echo "install ..."
        make -sj$(nproc) install-world-bin
        
        cd install && (
          ./bin/initdb -D ./data -k
     
          export LOG=./data/postgresql.logfile
          export CONF=./data/postgresql.conf
          
          # sed -i "s/^#\?unix_socket_directories = .*$/unix_socket_directories = '\/home\/jomikk\/task\/jmk-1\/tmp'/" ${CONF} 
          sed -i "s/^#\?shared_buffers = .*$/shared_buffers = 128kB/" ${CONF} 
          sed -i "s/^#\?huge_pages = .*$/huge_pages = off/" ${CONF} 
          sed -i "s/^#\?work_mem = .*$/work_mem = 1MB/" ${CONF} 
          sed -i "s/^#\?maintenance_work_mem = .*$/maintenance_work_mem = 16MB/" ${CONF} 
          sed -i "s/^#\?temp_buffers = .*$/temp_buffers = 1MB/" ${CONF} 
          sed -i "s/^#\?timezone_abbreviations = .*$/timezone_abbreviations = 'TestDefault'/" ${CONF} 
          
          # sed -n '/^unix_socket_directories/{=;p}' ${CONF}
          sed -n '/^shared_buffers/{=;p}' ${CONF}
          sed -n '/^huge_pages/{=;p}' ${CONF}
          sed -n '/^work_mem/{=;p}' ${CONF}
          sed -n '/^maintenance_work_mem/{=;p}' ${CONF}
          sed -n '/^temp_buffers/{=;p}' ${CONF}
          
          {
            echo "@OVERRIDE"
            echo "@INCLUDE Default"
            echo "# Далее идут специфичные для Австралии определения"
            echo "SAT     34200   # South Australian Standard Time"
            echo "SAT     44200   # South Australian Standard Time"
          } | tee ./share/postgresql/timezonesets/TestDefault
               
          ./bin/pg_ctl start -D ./data -l ${LOG}
          ./bin/psql --pset=pager=off \
                      -d 'postgres' \
                      -c "select pg_backend_pid(), version(); "
          # Не останавливаем для проведения installcheck
          # ./bin/pg_ctl stop -D ./data
        )
        # cd ..
        # make -s -C src/test/modules/test_autovacuum installcheck PROVE_TESTS=t/001_basic.pl PG_TEST_NOCLEAN=1 TAB_COUNT=1500 TEST_LOOP=10 || echo "-- [TAP ERR] --"
      ) 
    )
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```

```bash
# Если патч был наложен, то всегда можем посмотреть как отрабатывает БД на измененном коде.
# ----------------------------------------------------------------------------------------------------------------------
# elog(LOG, "src/backend/utils/mmgr/aset.c:753:AllocSetAlloc: %d", 1);

export task=~/task/17144
export pg=ent-14

cd ${task}/${pg}/build/install && 
(
  export LOG=./data/postgresql.logfile
  tokens=(
    'tzparser.c:454:load_tzoffsets'
    'tzparser.c:482:load_tzoffsets'
    'datetime.c:4536:ConvertTimeZoneAbbrevs'
    'tzparser.c:287:ParseTzFile'
    'tzparser.c:320:ParseTzFile'
    'tzparser.c:428:ParseTzFile'
    'tzparser.c:193:addToArray'
    'tzparser.c:201:addToArray'
    'tzparser.c:228:addToArray'
  )
  for token in "${tokens[@]}"; do grep ${token} ${LOG} | echo "${token} = $(wc -l)"; done    
)
cd -
coredumpctl list | grep $(date +%Y-%m-%d)
```


#### Memory

```bash
ps ax -o pid,cmd | grep  "[p]ostgres"
```

```bash
ps ax -o pid,cmd | grep  "[p]ostgres: jomikk" | sed 's/^ *\([0-9]*\).*/\1/' | xargs -I {} sh -c 'echo "PID: {}"; cat /proc/{}/status | grep -E "VmRSS|VmSize|VmPeak"' | awk -v date=$(date +%s) '{print date","$1","$2","$3}' 
```


```text
# Минимальные настройки разделяемой памяти
shared_buffers = 128kB          # Абсолютный минимум PostgreSQL
huge_pages = off                # Отключаем huge pages

# Минимальные настройки рабочей памяти
work_mem = 1MB                  # Минимум для сортировок
maintenance_work_mem = 16MB     # Минимум для VACUUM и индексов
temp_buffers = 1MB              # Минимум для временных таблиц

# Отключаем неиспользуемые функции для экономии ресурсов
max_prepared_transactions = 0   # Отключаем prepared transactions [citation:1]
```

```bash
export task=~/task/17144
export pg=ent-14

cd ${task}/${pg}/build/install && (
        export LOG=./data/postgresql.logfile
        export CONF=./data/postgresql.conf
        
        sed -i "s/^#\?shared_buffers = .*$/shared_buffers = 128kB/" ${CONF} 
        sed -i "s/^#\?huge_pages = .*$/huge_pages = off/" ${CONF} 
        sed -i "s/^#\?work_mem = .*$/work_mem = 64kB/" ${CONF} 
        sed -i "s/^#\?maintenance_work_mem = .*$/maintenance_work_mem = 16MB/" ${CONF} 
        sed -i "s/^#\?temp_buffers = .*$/temp_buffers = 800kB/" ${CONF} 
        
        sed -n '/^shared_buffers/{=;p}' ${CONF}
        sed -n '/^huge_pages/{=;p}' ${CONF}
        sed -n '/^work_mem/{=;p}' ${CONF}
        sed -n '/^maintenance_work_mem/{=;p}' ${CONF}
        sed -n '/^temp_buffers/{=;p}' ${CONF}
        
        ./bin/pg_ctl start -D ./data -l ${LOG}
        # ./bin/pg_ctl stop -D ./data
)
cd -
```

```bash
export task=~/task/17144/
export pg=ent-14

cd ${task}${pg}/build/install && (
   ./bin/pg_ctl stop -D ./data
)
cd -
```


```bash
export task=~/task/17144/
export pg=ent-14

cd ${task}/${pg} && (
  git branch -r | grep '\/ent-14\.'
)
cd -
date -d @1722474516
```

```bash
export task=~/task/17144/
export pg=ent-14

cd ${task}/${pg} && (
  git --no-pager tag | grep 'ent-14.19'
)
cd -
```


```bash
export task=~/task/17144
export pg=ent-14

cd ${task}/${pg}/build/install && (
  while true; do
    echo "Test date : $(date)"
    ./bin/psql --pset=pager=off -d 'postgres' -f ${task}/upload/test4.sql
    sleep 1
  done   
)
cd -
```

```bash
export task=~/task/17144
export pg=ent-14

cd ${task}/${pg}/build/install && (
  while true; do
    echo "Test date : $(date)"
    ./bin/psql --pset=pager=off -d 'postgres' -f ${task}/upload/test3.sql
    sleep 1
  done   
)
cd -
```


```bash
export task=~/task/17144
export pg=ent-14

cd ${task}/${pg}/build/install && (
  while true; do
    ./bin/psql --pset=pager=off -d 'postgres' -f ${task}/upload/test2.sql
    echo "date test: $(date)"
    sleep 1
  done   
)
cd -
```


```bash
export tz=~/task/17144/upload/tzleaktest.conf

# Генерируем файл с 1000 переопределений
> ${tz}
for i in {1..1000}; do
    echo "ZONE$i $((i * 3600))" >> ${tz}
    echo "ZONE$i $((i * 3600 + 3600))" >> ${tz}
done
```



```text
Ошибка could not find block containing chunk в PostgreSQL напрямую указывает на проблему с управлением памятью или повреждением данных. 
«Чанк» (chunk) в этом контексте — это блок памяти, который был выделен внутренним механизмом PostgreSQL (аллокатором AllocSet). 
Сообщение означает, что подсистема пыталась освободить (pfree) или иным образом обратиться к области памяти, 
которая не была ей выделена ранее, либо ссылается на уже освобождённый блок .

```



```text
-- ========================================================
e7701-db0501


crash_1722474516_pid20282.log
-- --------------------------------------------------------
Program received signal: 6 (SIGABRT)
Signal  unix time stamp: 1722474516 (UTC Thu Aug  1 04:08:36 AM MSK 2024)
program_invocation_name: postgres: walwriter 
# uname -a
Linux e5201-db0501 5.10.198-std-def-alt0.c9f.2 #1 SMP Mon Oct 23 13:06:07 UTC 2023 x86_64 GNU/Linux
Postgres Pro (enterprise certified) 14.11.2 on x86_64-alt-linux-gnu, compiled by x86_64-alt-linux-gcc (GCC) 8.4.1 20200305 (ALT p9 8.4.1-alt0.p9.1), 64-bit
Err: # TopMemoryContext
TopMemoryContext: 8192 total in 1 blocks; 2840 free (0 chunks); 5352 used
  Wal Writer: 8192 total in 1 blocks; 7928 free (0 chunks); 264 used
  WAL record construction: 49768 total in 2 blocks; 6360 free (0 chunks); 43408 used
  PrivateRefCount: 8192 total in 1 blocks; 2616 free (0 chunks); 5576 used
  MdSmgr: 8192 total in 1 blocks; 7928 free (0 chunks); 264 used
  LOCALLOCK hash: 8192 total in 1 blocks; 552 free (0 chunks); 7640 used
  Custom Scan Methods: 16384 total in 2 blocks; 6656 free (3 chunks); 9728 used
  Timezones: 104120 total in 2 blocks; 2616 free (0 chunks); 101504 used
  Dispatcher: 8192 total in 1 blocks; 7928 free (0 chunks); 264 used
  ErrorContext: 8192 total in 1 blocks; 7928 free (5 chunks); 264 used
Grand total: 227616 bytes in 13 blocks; 53352 free (8 chunks); 174264 used
# Backtrace
5   postgres + 0x5920d0              0x0000005923a3  0x00007ffebb74b170  issue_xlog_fsync + 0x563
  XLogWrite  /usr/src/debug/postgrespro-enterprise-14.11.2/src/backend/access/transam/xlog.c:2751
6   postgres + 0x597fc0              0x000000598144  0x00007ffebb74b260  XLogBackgroundFlush + 0x184
  XLogBackgroundFlush  /usr/src/debug/postgrespro-enterprise-14.11.2/src/backend/access/transam/xlog.c:3335


crash_1770630931255962_pid2936898.log
-- --------------------------------------------------------
Program received signal: 11 (SIGSEGV)
Signal    UTC date time: 09.02.2026 09:55:31
program_invocation_name: postgres: sdsplus sdsplus 172.24.8.25(37770) SELECT
program_invocation_short_name: lus 172.24.8.25(37770) SELECT
Process start time: Mon Feb  9 12:28:36 2026
Linux e7701-db0501 5.10.83-std-def-alt0.c9f.2 #1 SMP Wed Dec 1 11:08:48 UTC 2021 x86_64 GNU/Linux
Postgres Pro (enterprise certified) 14.19.1 on x86_64-alt-linux-gnu, compiled by x86_64-alt-linux-gcc (GCC) 8.4.1 20200305 (ALT p9 8.4.1-alt0.p9.1), 64-bit
Err: SELECT * FROM sds.fnc_tech_person_service_attributes_index($1, $2, $3)
# Backtrace
3   postgres + 0x955ce0              0x000000955d27  0x00007ffd018544f0  load_tzoffsets + 0x5d7
  AllocSetAlloc  /usr/src/debug/postgrespro-enterprise-14.19.1/src/backend/utils/mmgr/aset.c:827
  AllocSetAlloc  /usr/src/debug/postgrespro-enterprise-14.19.1/src/backend/utils/mmgr/aset.c:744
4   postgres + 0x95b6b0              0x00000095b6dd  0x00007ffd01854530  palloc + 0x2d
  palloc  /usr/src/debug/postgrespro-enterprise-14.19.1/src/backend/utils/mmgr/mcxt.c:1084
5   postgres + 0x508740              0x00000050874b  0x00007ffd01854550  heap_copy_minimal_tuple + 0xb
  heap_copy_minimal_tuple  /usr/src/debug/postgrespro-enterprise-14.19.1/src/backend/access/common/heaptuple.c:1547

-- ========================================================
e5201-db0503


crash_1722474516_pid20282.log
-- --------------------------------------------------------
Program received signal: 6 (SIGABRT)
Signal  unix time stamp: 1722474516
program_invocation_name: postgres: walwriter
# uname -a
Linux e5201-db0501 5.10.198-std-def-alt0.c9f.2 #1 SMP Mon Oct 23 13:06:07 UTC 2023 x86_64 GNU/Linux
Postgres Pro (enterprise certified) 14.11.2 on x86_64-alt-linux-gnu, compiled by x86_64-alt-linux-gcc (GCC) 8.4.1 20200305 (ALT p9 8.4.1-alt0.p9.1), 64-bit
# Backtrace
5   postgres + 0x5920d0              0x0000005923a3  0x00007ffebb74b170  issue_xlog_fsync + 0x563
  XLogWrite  /usr/src/debug/postgrespro-enterprise-14.11.2/src/backend/access/transam/xlog.c:2751
6   postgres + 0x597fc0              0x000000598144  0x00007ffebb74b260  XLogBackgroundFlush + 0x184
  XLogBackgroundFlush  /usr/src/debug/postgrespro-enterprise-14.11.2/src/backend/access/transam/xlog.c:3335


crash_1767101347893968_pid234225.log
-- --------------------------------------------------------
Program received signal: 11 (SIGSEGV)
Signal    UTC date time: 30.12.2025 13:29:07
program_invocation_name: postgres: sdsplus sdsplus 172.18.8.48(59784) SELECT
program_invocation_short_name: lus 172.18.8.48(59784) SELECT
# uname -a
Linux e5201-db0503 5.10.198-std-def-alt0.c9f.2 #1 SMP Mon Oct 23 13:06:07 UTC 2023 x86_64 GNU/Linux
Postgres Pro (enterprise certified) 14.15.1 on x86_64-alt-linux-gnu, compiled by x86_64-alt-linux-gcc (GCC) 8.4.1 20200305 (ALT p9 8.4.1-alt0.p9.1), 64-bit
Err: # TopMemoryContext
TopMemoryContext: 1135960 total in 38 blocks; 310080 free (552 chunks); 825880 used
  pgstat TabStatusArray lookup hash table: 65536 total in 4 blocks; 24400 free (11 chunks); 41136 used
  TopTransactionContext: 8192 total in 1 blocks; 5624 free (3 chunks); 2568 used
    ExecutorState: 32768 total in 3 blocks; 11344 free (5 chunks); 21424 used
      ExprContext: 8192 total in 1 blocks; 7928 free (0 chunks); 264 used
    SPI Exec: 16777216 total in 12 blocks; 6928488 free (4 chunks); 9848728 used
# Backtrace    
3   postgres + 0x951f30              0x000000951f77  0x00007ffde98969d0  load_tzoffsets + 0x5d7
  AllocSetAlloc  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/utils/mmgr/aset.c:827
  AllocSetAlloc  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/utils/mmgr/aset.c:744
4   postgres + 0x957900              0x00000095792d  0x00007ffde9896a10  palloc + 0x2d
  palloc  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/utils/mmgr/mcxt.c:1084
5   postgres + 0x5070b0              0x0000005070bb  0x00007ffde9896a30  heap_copy_minimal_tuple + 0xb
  heap_copy_minimal_tuple  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/access/common/heaptuple.c:1547


crash_1768233338639049_pid2172592.log
-- --------------------------------------------------------
Program received signal: 11 (SIGSEGV)
Signal    UTC date time: 12.01.2026 15:55:38
program_invocation_name: postgres: sdsplus sdsplus 172.18.8.48(45342) SELECT
program_invocation_short_name: lus 172.18.8.48(45342) SELECT
# uname -a
Linux e5201-db0503 5.10.198-std-def-alt0.c9f.2 #1 SMP Mon Oct 23 13:06:07 UTC 2023 x86_64 GNU/Linux
Postgres Pro (enterprise certified) 14.15.1 on x86_64-alt-linux-gnu, compiled by x86_64-alt-linux-gcc (GCC) 8.4.1 20200305 (ALT p9 8.4.1-alt0.p9.1), 64-bit
Err: # TopMemoryContext
TopMemoryContext: 1108616 total in 36 blocks; 310080 free (552 chunks); 798536 used
  TopTransactionContext: 8192 total in 1 blocks; 7160 free (3 chunks); 1032 used
    ExecutorState: 32768 total in 3 blocks; 11344 free (5 chunks); 21424 used
      ExprContext: 8192 total in 1 blocks; 7928 free (0 chunks); 264 used
    SPI Exec: 16777216 total in 12 blocks; 6927496 free (4 chunks); 9849720 used
# Backtrace 
3   postgres + 0x951f30              0x000000951f77  0x00007fff97f4fb70  load_tzoffsets + 0x5d7
  AllocSetAlloc  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/utils/mmgr/aset.c:827
  AllocSetAlloc  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/utils/mmgr/aset.c:744
4   postgres + 0x957900              0x00000095792d  0x00007fff97f4fbb0  palloc + 0x2d
  palloc  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/utils/mmgr/mcxt.c:1084
5   postgres + 0x5070b0              0x0000005070bb  0x00007fff97f4fbd0  heap_copy_minimal_tuple + 0xb
  heap_copy_minimal_tuple  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/access/common/heaptuple.c:1547
  

crash_1770500262028945_pid18649.log
-- --------------------------------------------------------
Program received signal: 11 (SIGSEGV)
Signal    UTC date time: 07.02.2026 21:37:42
program_invocation_name: postgres: sdsplus sdsplus 172.18.8.48(34486) SELECT
program_invocation_short_name: lus 172.18.8.48(34486) SELECT
# uname -a
Linux e5201-db0503 5.10.198-std-def-alt0.c9f.2 #1 SMP Mon Oct 23 13:06:07 UTC 2023 x86_64 GNU/Linux
Postgres Pro (enterprise certified) 14.15.1 on x86_64-alt-linux-gnu, compiled by x86_64-alt-linux-gcc (GCC) 8.4.1 20200305 (ALT p9 8.4.1-alt0.p9.1), 64-bit
Err: # TopMemoryContext
TopMemoryContext: 1108616 total in 36 blocks; 399792 free (1148 chunks); 708824 used
  pgstat TabStatusArray lookup hash table: 16384 total in 2 blocks; 2320 free (3 chunks); 14064 used
  TopTransactionContext: 8192 total in 1 blocks; 5624 free (3 chunks); 2568 used
    ExecutorState: 32768 total in 3 blocks; 11344 free (5 chunks); 21424 used
      ExprContext: 8192 total in 1 blocks; 7928 free (0 chunks); 264 used
    SPI Exec: 8192 total in 1 blocks; 7784 free (0 chunks); 408 used
# Backtrace
3   postgres + 0x951f30              0x000000951f77  0x00007ffc9cebf8b0  load_tzoffsets + 0x5d7
  AllocSetAlloc  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/utils/mmgr/aset.c:827
  AllocSetAlloc  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/utils/mmgr/aset.c:744
4   postgres + 0x957900              0x00000095792d  0x00007ffc9cebf8f0  palloc + 0x2d
  palloc  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/utils/mmgr/mcxt.c:1084
5   postgres + 0x5070b0              0x0000005070bb  0x00007ffc9cebf910  heap_copy_minimal_tuple + 0xb
  heap_copy_minimal_tuple  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/access/common/heaptuple.c:1547


```


## VM

[devci01](https://devci01.l.postgrespro.ru/#v1:0:18:4:10::::9::)

Можно делать из шаблонов путем копирования, Login/Pass (часто packer/packer) в примечании,

Hardware -> Network Device -> unticket Firewall

[task](https://jira.postgrespro.ru/browse/SPPT-10268)

user,pass:test,123456

alt-sp-8.4-01-server-20211221-x86_64.iso




apt-get update -y

apt-get install -y git tmux
apt-get install -y gcc-x86_64-linux-gnu 

https://localrepo.l.postgrespro.ru/cert/iso/PostgresProEntCert-14.15.1.iso   

sudo apt install x11-xserver-utils -y


09.03.2026 06:35:58
25.02.2026 19:38:27
07.02.2026 21:37:42
12.01.2026 15:55:38
30.12.2025 13:29:07


Анализ от Павла Сафонова. 
Вывод: изучайте линукс, иногда стоит отступиться раньше.
```text

1) Вероятно, что выключен ASLR либо в ОС (для всех процессов), либо только для postgres. 
Иначе бинарь postgres работать на x64 машине не будет. Т.е. администраторы (или при сборке postgres) 
отключили ASLR, чтобы postgres хоть как-то заработал.

Отключение ASLR - это снижение безопасности.

Это произошло, вероятно, из-за некорректной компиляции postgres.

Обратил внимание на пути к исходникам, которые указывают на debug-сборку. Возможно,
именно по этой причине отключен ASLR для postgres (это следует уточнить):
/usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/executor/nodeWindowAgg.c:936

Содержимое файла 
PGPRO-17144/evm-218627/pgpro-sysrep-e5201-db0503-2026-02-26-023927
...
# Content of /proc/self/maps
00400000-0048a000 r--p 00000000 41:04 1007140136                         /opt/pgpro/ent-14/bin/postgres
0048a000-00982000 r-xp 0008a000 41:04 1007140136                         /opt/pgpro/ent-14/bin/postgres
00982000-00c2b000 r--p 00582000 41:04 1007140136                         /opt/pgpro/ent-14/bin/postgres
00c2b000-00c2c000 r--p 0082a000 41:04 1007140136                         /opt/pgpro/ent-14/bin/postgres
00c2c000-00c41000 rw-p 0082b000 41:04 1007140136                         /opt/pgpro/ent-14/bin/postgres
...

postgres прогружен в памяти по адресу 00400000.
Согласно результатам дизассемблирования postgres, базовый адрес модуля postgres 00400000.
Т.е. ASLR применён не был.

2)
Функция указывает на проблему со сборкой.

.text:0000000000956C80                               ; void __fastcall MemoryContextStatsInternal(MemoryContext context, int level, bool print, int max_children, MemoryContextCounters *totals, bool print_to_stderr)
.text:0000000000956C80                               MemoryContextStatsInternal proc near    ; CODE XREF: MemoryContextStatsInternal+9A↓p
.text:0000000000956C80                                                                       ; MemoryContextStatsInternal+17F↓p ...
.text:0000000000956C80
.text:0000000000956C80                               print           = byte ptr -71h
.text:0000000000956C80                               var_70          = dword ptr -70h
.text:0000000000956C80                               level           = dword ptr -6Ch
.text:0000000000956C80                               local_totals    = MemoryContextCounters ptr -68h
.text:0000000000956C80                               var_40          = qword ptr -40h
.text:0000000000956C80
.text:0000000000956C80                               context = rdi                           ; MemoryContext
.text:0000000000956C80                               level_0 = rsi                           ; int
.text:0000000000956C80                               print_0 = rdx                           ; bool
.text:0000000000956C80                               max_children = rcx                      ; int
.text:0000000000956C80                               totals = r8                             ; MemoryContextCounters *
.text:0000000000956C80                               print_to_stderr = r9                    ; bool
.text:0000000000956C80                               ; __unwind {
.text:0000000000956C80 41 57                                         push    r15
.text:0000000000956C82 44 89 C8                                      mov     eax, r9d
.text:0000000000956C85 41 56                                         push    r14
.text:0000000000956C87 49 89 FE                                      mov     r14, context
.text:0000000000956C8A 41 55                                         push    r13
.text:0000000000956C8C 41 89 D5                                      mov     r13d, edx
.text:0000000000956C8F 41 54                                         push    r12
.text:0000000000956C91 44 0F B6 E0                                   movzx   r12d, al
.text:0000000000956C95 55                                            push    rbp
.text:0000000000956C96 4C 89 C5                                      mov     rbp, totals
.text:0000000000956C99 45 89 E0                                      mov     r8d, r12d
.text:0000000000956C9C                               totals = rbp                            ; MemoryContextCounters *
.text:0000000000956C9C 53                                            push    rbx
.text:0000000000956C9D 89 CB                                         mov     ebx, ecx
.text:0000000000956C9F 48 83 EC 48                                   sub     rsp, 48h
.text:0000000000956CA3 89 74 24 0C                                   mov     [rsp+78h+level], esi
.text:0000000000956CA7 BE 90 6E 95 00                                mov     esi, offset MemoryContextStatsPrint    // усечение указателя
.text:0000000000956CAC 44 89 4C 24 08                                mov     [rsp+78h+var_70], r9d
.text:0000000000956CB1 4C 8B 4F 10                                   mov     print_to_stderr, [context+10h]
.text:0000000000956CB5 88 54 24 07                                   mov     [rsp+78h+print], dl
.text:0000000000956CB9 64 48 8B 0C 25 28 00 00 00                    mov     max_children, fs:28h
.text:0000000000956CC2 48 89 4C 24 38                                mov     [rsp+78h+var_40], max_children
.text:0000000000956CC7 31 C9                                         xor     ecx, ecx


Усечение 64-битного указателя до 32-ух бит.
mov     esi, offset MemoryContextStatsPrint
- отключение ASLR и сдвиг базы 00400000 (по-умолчанию база модуля postgres = 0) позволяет запускать приложение с подобным приведением указателя.
Старшие 32-бита регистра rsi в таком случае = 0, а младшие содержат 32-битный адрес MemoryContextStatsPrint

Сдвиг базы с 0 на 00400000, предположительно, необходим в таком случае, для избежания пересечения с зарезервированнаыми ОС адресами.

Факт приведения 64-битных указателей к 32-битным int-ам указывает на особенности используемого для сборки компилятора, который по-умолчанию (когда отсуствует явное приведение типа указателя) приводит указатели к 32-битному int. Следствием этого является потенциальное наличие подобных приведений в других местах модуля.

В исходных кодах это следующая конструкция:
static void
MemoryContextStatsInternal(MemoryContext context, int level,
						   bool print, int max_children,
						   MemoryContextCounters *totals,
						   bool print_to_stderr)
{
	MemoryContextCounters local_totals;
	MemoryContext child;
	int			ichild;

	AssertArg(MemoryContextIsValid(context));

	/* Examine the context itself */
	context->methods->stats(context,
							print ? MemoryContextStatsPrint : NULL,
							(void *) &level,
							totals, print_to_stderr);    // неверное приведение указателя


Сколько ещё подобных мест в Postgres сказать затруднительно.

3) Точка падения

Информация из crash_info:
3   postgres + 0x951f30              0x000000951f77  0x00007fff05a672c0  load_tzoffsets + 0x5d7
  AllocSetAlloc  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/utils/mmgr/aset.c:827
  AllocSetAlloc  /usr/src/debug/postgrespro-enterprise-14.15.1/src/backend/utils/mmgr/aset.c:744

...
RAX = 0000000000001f09 // регистр в точке падения
RBX = 00000000034dd0f0
RCX = 0000000000000003
RDX = 00000000034dd108
RBP = 00000000034dd0f0
RSP = 00007fff05a672c0
RSI = 000000000000001a
RDI = 00000000034dd0f0

R8  = 0000000000000006
R9  = 00007fff05a66d27
R10 = 00000000ffffffff
R11 = 0000000000000001
R12 = 00000000037b2ef0
R13 = 00000000037b2c78
R14 = 0000000000000000
R15 = 00000000037b2a50

RIP = 0000000000951f77

EFL = 0000000000010206
ZF = 0  PF = 1  AF = 0
OF = 0  SF = 0  DF = 0
CF = 0  TF = 0  IF = 1

ERR = 0000000000000004
CR2 = 0000000000001f11  // mov     rcx, [rax+8]    ; RIP точка падения (первоначальная)
...
  

.text:0000000000951F30                               ; void *__fastcall AllocSetAlloc(MemoryContext context, Size size)
.text:0000000000951F30                               AllocSetAlloc   proc near               ; CODE XREF: AllocSetRealloc+DB↓p
.text:0000000000951F30                                                                       ; DATA XREF: .rodata:AllocSetMethods↓o
.text:0000000000951F30                               size = rsi                              ; Size
.text:0000000000951F30                               set = rdi                               ; AllocSet
.text:0000000000951F30                               ; __unwind {
.text:0000000000951F30 41 57                                         push    r15
.text:0000000000951F32 41 56                                         push    r14
.text:0000000000951F34 41 55                                         push    r13
.text:0000000000951F36 41 54                                         push    r12
.text:0000000000951F38 55                                            push    rbp
.text:0000000000951F39 48 89 FD                                      mov     rbp, set
.text:0000000000951F3C 53                                            push    rbx
.text:0000000000951F3D 48 83 EC 08                                   sub     rsp, 8
.text:0000000000951F41 48 39 B7 C8 00 00 00                          cmp     [set+0C8h], size
.text:0000000000951F48 0F 82 C2 01 00 00                             jb      loc_952110
.text:0000000000951F4E 31 C9                                         xor     ecx, ecx
.text:0000000000951F50 48 83 FE 08                                   cmp     size, 8
.text:0000000000951F54 76 10                                         jbe     short loc_951F66
.text:0000000000951F56 83 EE 01                                      sub     esi, 1
.text:0000000000951F59 B9 1D 00 00 00                                mov     ecx, 1Dh
.text:0000000000951F5E 0F BD F6                                      bsr     esi, esi
.text:0000000000951F61 83 F6 1F                                      xor     esi, 1Fh
.text:0000000000951F64 29 F1                                         sub     ecx, esi
.text:0000000000951F66
.text:0000000000951F66                               loc_951F66:                             ; CODE XREF: AllocSetAlloc+24↑j
.text:0000000000951F66 48 63 C1                                      movsxd  rax, ecx
.text:0000000000951F69 48 8D 54 C5 00                                lea     rdx, [rbp+rax*8+0]
.text:0000000000951F6E 48 8B 42 58                                   mov     rax, [rdx+58h]  ; причина - "битая" память по адресу [rdx + 0x58]
.text:0000000000951F72 48 85 C0                                      test    rax, rax
.text:0000000000951F75 74 29                                         jz      short loc_951FA0
.text:0000000000951F77 48 8B 48 08                                   mov     rcx, [rax+8]    ; RIP точка падения (первоначальная)
.text:0000000000951F77                                                                       ;
.text:0000000000951F77                                                                       ; RAX = 0000000000001f09, соответственно адрес RAX + 0x08 = 0000000000001f11 (CR2)
.text:0000000000951F7B 48 83 C0 10                                   add     rax, 10h
.text:0000000000951F7F 48 89 4A 58                                   mov     [rdx+58h], rcx
.text:0000000000951F83 48 89 68 F8                                   mov     [rax-8], rbp



	/*
	 * Request is small enough to be treated as a chunk.  Look in the
	 * corresponding free list to see if there is a free chunk we could reuse.
	 * If one is found, remove it from the free list, make it again a member
	 * of the alloc set and return its data address.
	 */
	fidx = AllocSetFreeIndex(size);
	chunk = set->freelist[fidx];   // chunk невалидный
	if (chunk != NULL)
	{
		Assert(chunk->size >= size);

		set->freelist[fidx] = (AllocChunk) chunk->aset;

		chunk->aset = (void *) set;

```















