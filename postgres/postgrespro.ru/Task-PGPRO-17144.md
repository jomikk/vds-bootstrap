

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
export task=~/task/17144/
export pg=ent-14

cd ${task}${pg}/build/install && (
        export LOG=./data/postgresql.logfile
        export CONF=./data/postgresql.conf
        
        sed -i "s/^#\?shared_buffers = .*$/shared_buffers = 128kB/" ${CONF} 
        sed -i "s/^#\?huge_pages = .*$/huge_pages = off/" ${CONF} 
        sed -i "s/^#\?work_mem = .*$/work_mem = 1MB/" ${CONF} 
        sed -i "s/^#\?maintenance_work_mem = .*$/maintenance_work_mem = 16MB/" ${CONF} 
        sed -i "s/^#\?temp_buffers = .*$/temp_buffers = 1MB/" ${CONF} 
        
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


```sql
-- to ~/task/17144/upload/test.sql 

do
$$
declare
  s int;
  i int;
begin
  for i IN 1..5 loop
    select fl_id into s 
      from sds.fnc_tech_person_service_attributes_index( 
               '[
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 8, "history_line": 8011},
             {"person_fl_id": 12, "history_line": 12011},
             {"person_fl_id": 12, "history_line": 12011},
             {"person_fl_id": 12, "history_line": 12011},
             {"person_fl_id": 12, "history_line": 12011},
             {"person_fl_id": 12, "history_line": 12011},
             {"person_fl_id": 12, "history_line": 12011},
             {"person_fl_id": 12, "history_line": 12011},
             {"person_fl_id": 12, "history_line": 12011},
             {"person_fl_id": 12, "history_line": 12011},
             {"person_fl_id": 33, "history_line": 13011}
           ]' );

    RAISE NOTICE 's = %s', s;
    PERFORM pg_sleep(2);
  end loop;
end
$$;

```


```bash
export task=~/task/17144
export pg=ent-14

cd ${task}/${pg}/build/install && (
  while true; do
    ./bin/psql --pset=pager=off -d 'postgres' -f ${task}/upload/test.sql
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


