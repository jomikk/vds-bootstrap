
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
cd ~/pg
# <Launch from repo git.postgrespro.ru/pgpro-dev/postgrespro>

BRANCHES=~/.br15901

cat > ${BRANCHES} << EOF
15901-ent-master
15901-ent-17
EOF
  
git fetch --all --prune
  
for branch in $(cat ${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  git --no-pager log origin/${branch} -n 5 --pretty=format:"%H%n   --> cd[%cd], ad[%ad]  %n   --> %an: %s%n" --date=iso 
done

```

#### Info

```text
Все изменения по задаче находятся в области действия функции
/* Insert an index tuple into a btree. */
static bool
gbtinsert(Relation idxRel, Datum *values, bool *isnull,
		  ItemPointer ht_ctid, Relation heapRel,
		  IndexUniqueCheck checkUnique,
		  bool indexUnchanged,
		  IndexInfo *indexInfo,
		  Oid heapoid)

точнее в _gbt_find_tuple 

	if (!_gbt_find_tuple(heapRel, idxRel, values, isnull, tag, checkingunique,
						 ht_ctid, heapoid))
	{
		/*
		 * UNIQUE_CHECK_NO: we can check unique in btinsert() for partition
		 * index only, for partitioned table index we checked unique above (in
		 * _gbt_find_tuple() function).
		 */
	    ...	 
	}

/*
 * Global btree handler function: return IndexAmRoutine with access method
 * parameters and callbacks.
 */
Datum
gbthandler(PG_FUNCTION_ARGS)
{
  ...
  amroutine->aminsert_ext = gbtinsert;
  ...
}
```


```bash
# Link 
cd ~/pg
BRANCHES=~/.br15901

cat > ${BRANCHES} << EOF
15901-ent-master
15901-ent-17
EOF

for branch in $(cat ${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
  git fetch --all
  # обновит список удаленных веток и удалит ссылки на ветки, которые уже были удалены на remote
  git fetch --prune
  git clean -dfxq
  git reset --hard
  git checkout origin/${branch};

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log origin/${branch} -n 5 --pretty=format:"%H%n   --> cd[%cd], ad[%ad]  %n   --> %an: %s%n" --date=iso
  echo '[Ok] log'
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
      --enable-debug \
      --enable-tap-tests \
      --quiet \
      --prefix=$(pwd)/build
  echo '[Ok] configure'  

  make -sj$(nproc)
  echo '[Ok] all'
  
  make -sj$(nproc) -C contrib/pgpro_gbtree
  echo '[Ok] contrib/pgpro_gbtree'

  make -sj$(nproc) check
  echo '[Ok] check'
  
  make -sj$(nproc) -C contrib/pgpro_gbtree check;
  echo '[Ok] contrib/pgpro_gbtree check'

done
```

#### regress/parallel_schedule

```bash
# Link 
cd ~/pg
BRANCHES=~/.br15901

cat > ${BRANCHES} << EOF
15901-ent-master
15901-ent-17
EOF

for branch in $(cat ${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
  git fetch --all
  # обновит список удаленных веток и удалит ссылки на ветки, которые уже были удалены на remote
  git fetch --prune
  git clean -dfxq
  git reset --hard
  git checkout origin/${branch};

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log origin/${branch} -n 5 --pretty=format:"%H%n   --> cd[%cd], ad[%ad]  %n   --> %an: %s%n" --date=iso
  echo '[Ok] log'
  
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
      --enable-debug \
      --enable-tap-tests \
      --quiet \
      --prefix=$(pwd)/build
  echo '[Ok] configure' 
   
#  git apply --check ~/qa/patches/add_contrib_test && (git apply ~/qa/patches/add_contrib_test && echo '[Ok] git apply') || echo '[Skep] git apply'
  
  make -sj$(nproc)
  echo '[Ok] all'
  
  make -sj$(nproc) -C contrib/pgpro_gbtree
  echo '[Ok] contrib/pgpro_gbtree'
  
#cat >> src/test/regress/parallel_schedule  << EOF
# 
## ----------
## contrib/pgpro_gbtree
## ----------
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: select_into select_distinct select_distinct_on select_implicit select_having subselect union case join aggregates transactions random portals arrays btree_index hash_index update delete namespace prepared_xacts
#test: select_into select_distinct select_distinct_on select_implicit select_having subselect union case join aggregates transactions random portals arrays btree_index hash_index update delete namespace prepared_xacts
#test: select_into select_distinct select_distinct_on select_implicit select_having subselect union case join aggregates transactions random portals arrays btree_index hash_index update delete namespace prepared_xacts
#test: select_into select_distinct select_distinct_on select_implicit select_having subselect union case join aggregates transactions random portals arrays btree_index hash_index update delete namespace prepared_xacts
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: select_into select_distinct select_distinct_on select_implicit select_having subselect union case join aggregates transactions random portals arrays btree_index hash_index update delete namespace prepared_xacts
#test: select_into select_distinct select_distinct_on select_implicit select_having subselect union case join aggregates transactions random portals arrays btree_index hash_index update delete namespace prepared_xacts
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#EOF

#  make -sj$(nproc) check
#  echo '[Ok] check'
  
  make -sj$(nproc) -C contrib/pgpro_gbtree check;
  echo '[Ok] contrib/pgpro_gbtree check'

done
```


$ sudo coredumpctl list | grep 2025-10-17

on 2025-10-13 09:15:01 MSK  25629 1000 1000 SIGSEGV present  /build/42a18590e80c411c6698c7ef8dee53953786008e/ref-sched-last/Server/bin/postgres     100.5M

$ coredumpctl gdb 25629
(gdb) bt



#### 2 regress/parallel_schedule

```bash
# Link 
cd ~/pg
BRANCHES=~/.br15901

# regress tests include by btree from src/test/regress/sql
files_btree=(
vacuum
select_parallel
rowtypes
object_address
insert_conflict
inet
event_trigger
create_table
create_am
amutils
alter_table
alter_generic
aggregates
macaddr
)  
      
cat > ${BRANCHES} << EOF
15901-ent-master
15901-ent-17
EOF

for branch in $(cat ${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  
  git fetch --all
  # обновит список удаленных веток и удалит ссылки на ветки, которые уже были удалены на remote
  git fetch --prune
  git clean -dfxq
  git reset --hard
  git checkout origin/${branch};

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log origin/${branch} -n 5 --pretty=format:"%H%n   --> cd[%cd], ad[%ad]  %n   --> %an: %s%n" --date=iso
  echo '[Ok] log'
  
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" ./configure \
      --enable-debug \
      --enable-tap-tests \
      --quiet \
      --prefix=$(pwd)/build
  echo '[Ok] configure'  

  make -sj$(nproc)
  echo '[Ok] all'
  
  make -sj$(nproc) -C contrib/pgpro_gbtree
  echo '[Ok] contrib/pgpro_gbtree'


cat >> src/test/regress/parallel_schedule  << EOF
 
# ----------
# contrib/pgpro_gbtree
# ----------
EOF

  for i in $(seq 10);
  do
    random_files=$(shuf -n 20 -e "${files_btree[@]}")
    echo "test: "${random_files} >> src/test/regress/parallel_schedule
  done

  make -sj$(nproc) check
  echo '[Ok] check'
  
  make -sj$(nproc) -C contrib/pgpro_gbtree check;
  echo '[Ok] contrib/pgpro_gbtree check'

  # git apply --check ${PATCH} || return 1;
#  PG_TEST_NOCLEAN=1 PG_TEST_EXTRA=t/006_offset make -s -C src/bin/pg_upgrade check
#  
#   contrib/pgpro_gbtree/pgpro_gbtree.c 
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



```bash
# src/test/regress/sql
files_btree=(
vacuum
select_parallel
rowtypes
object_address
insert_conflict
inet
event_trigger
create_table
create_am
amutils
alter_table
alter_generic
aggregates
macaddr
)

# Выбрать 20 случайных файлов (с повторениями, так как файлов меньше)
random_files=$(shuf -n 20 -e "${files_btree[@]}")
echo $random_files

  for i in $(seq 10);
  do
    random_files=$(shuf -n 20 -e "${files_btree[@]}")
    echo "test: "${random_files} >> ~/test123
  done

cat ~/test123

```

### 2.1 Запуск Valgrind используя CI скрипты

Не делаем make install прежде тестов CI с Valgrind, в случае, когда необходимо прлучить артефакты
от запущенного кластера ПГ, необходимо после их получения, перед началом тестов CI - удалить установленный ПГ.



```bash
# Link 
cd ~/pg
BRANCHES=~/.br15901

cat > ${BRANCHES} << EOF
15901-ent-master
15901-ent-17
EOF

date | tee -a ~/valgrind.log

for branch in $(cat ${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  {
    echo "branch: ${branch}"
    date
  } | tee -a ~/valgrind.log
  
  git fetch --all
  # обновит список удаленных веток и удалит ссылки на ветки, которые уже были удалены на remote
  git fetch --prune
  git clean -dfxq
  git reset --hard
  git checkout origin/${branch};

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log origin/${branch} -n 5 --pretty=format:"%H%n   --> cd[%cd], ad[%ad]  %n   --> %an: %s%n" --date=iso
  echo '[Ok] log'
  
  CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./configure \
      --enable-debug \
      --enable-tap-tests \
      --quiet \
      --prefix=$(pwd)/build
  echo '[Ok] configure'  

  make -sj$(nproc)
  echo '[Ok] all'
  
  make -sj$(nproc) -C contrib/pgpro_gbtree
  echo '[Ok] contrib/pgpro_gbtree'

  {
    echo "build"
    date
  } | tee -a ~/valgrind.log

#cat >> src/test/regress/parallel_schedule  << EOF
# 
## ----------
## contrib/pgpro_gbtree
## ----------
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: select_into select_distinct select_distinct_on select_implicit select_having subselect union case join aggregates transactions random portals arrays btree_index hash_index update delete namespace prepared_xacts
#test: select_into select_distinct select_distinct_on select_implicit select_having subselect union case join aggregates transactions random portals arrays btree_index hash_index update delete namespace prepared_xacts
#test: select_into select_distinct select_distinct_on select_implicit select_having subselect union case join aggregates transactions random portals arrays btree_index hash_index update delete namespace prepared_xacts
#test: select_into select_distinct select_distinct_on select_implicit select_having subselect union case join aggregates transactions random portals arrays btree_index hash_index update delete namespace prepared_xacts
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: select_into select_distinct select_distinct_on select_implicit select_having subselect union case join aggregates transactions random portals arrays btree_index hash_index update delete namespace prepared_xacts
#test: select_into select_distinct select_distinct_on select_implicit select_having subselect union case join aggregates transactions random portals arrays btree_index hash_index update delete namespace prepared_xacts
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#test: btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index btree_index
#EOF

#  make -sj$(nproc) check
#  echo '[Ok] check'
#  
#  make -sj$(nproc) -C contrib/pgpro_gbtree check;
#  echo '[Ok] contrib/pgpro_gbtree check'

#  PYTHONMALLOC=malloc .ci/run_install_check --valgrind 
#  echo '[Ok] check'

  PYTHONMALLOC=malloc .ci/run_install_check --valgrind contrib/pgpro_gbtree
  echo '[Ok] contrib/pgpro_gbtree check'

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
# Clone to postgrespro-sanitize

cd ~/Development/Repo/git.postgrespro.ru
rm -rf pgpro-dev/postgrespro-sanitize
git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ./pgpro-dev/postgrespro-sanitize
cd pgpro-dev/postgrespro-sanitize
```


```bash
# На собранном /usr/bin/gcc недостает библиотек,, либо ссылок на библиотеки, собираем на /usr/bin/gcc-15
cd ~/pg

BRANCHES=~/.br15901
LOGFILE=~/combinator15901.log

export QA_UTILS=~/Development/Repo/git.postgrespro.ru/qa/utils/

chmod a+x ${QA_UTILS}/combinator.py
    
cat > ${BRANCHES} << EOF
origin/15901-ent-master
origin/15901-ent-17
EOF

for branch in $(cat ${BRANCHES}); do
  echo; echo -e "\n\n\033[35m branch: ${branch} \033[0m"
  {
    echo "branch: ${branch}"
    date
  } | tee -a ${LOGFILE}
  
  git fetch --all --prune
  git clean -dfxq
  git reset --hard
  git checkout ${branch};

  test -d build && rm -rf build

  echo -e "\033[92m commit: $(git rev-parse HEAD) \033[0m"
  git --no-pager log ${branch} -n 5 --pretty=format:"%H%n   --> cd[%cd], ad[%ad]  %n   --> %an: %s%n" --date=iso
  echo '[Ok] log'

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
  echo '[Ok] all'
  
  make -sj$(nproc) -C contrib/pgpro_gbtree
  echo '[Ok] contrib/pgpro_gbtree'

  
  {
    echo "build"
    date
  } | tee -a ${LOGFILE}

  make -s -k -C contrib/pgpro_gbtree  check;
  
  {
    echo "contrib/pgpro_gbtree  check"
    date
  } | tee -a ${LOGFILE}
  
  LABEL=$(echo ${branch} | sed -n 's/origin\///p')
    
    for i in $(seq 100); do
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
      make -C contrib/pgpro_gbtree check > ${QA_UTILS}/check_${IDATE}_e.log 2>&1;
      
      echo "combinator + contrib/pgpro_gbtree check"
        
#      cp -f src/test/regress/log/* ${COMB_DIR}/log/
      
      sleep 3;
    
#      if coredumpctl --no-pager --since=2025-11-11 | grep -E "$(seq -s ':|' 9 23):" || grep '\(: runtime error:\|AddressSanitizer\)' -r src/test/regress/log/; 
#      then
#        echo "FAIL"; break;
#      fi;
    done;
done
```






```bash
cd ~/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build

cat > 15901.sql << EOF
select version();
select pg_backend_pid();

-- ============================================================================
create extension if not exists pgpro_gbtree;
select * from pg_extension where extname = 'pgpro_gbtree';

-- ============================================================================
drop table if exists configure;
create table configure
(
    id int primary key default 1,
    cnt int default 0
    constraint configure_check check ( id = 1 )

);
insert into configure(cnt) values (200);
update configure set cnt = 50000 where id = 1;
select * from configure;

-- ============================================================================
drop table if exists dat;

create table dat(pid bigint , n int primary key) partition by range(n);

create table part_1_dat partition of dat for values from (-1000) TO (0);
create table part_2_dat partition of dat for values from (0) TO (1000);
create table part_3_dat partition of dat for values from (1000) TO (10000);
create table part_4_dat partition of dat for values from (10000) TO (1000000);
create table part_5_dat partition of dat for values from (1000000) TO (100000000);
create table part_6_dat partition of dat for values from (100000000) TO (2000000000);

CREATE INDEX gbt_dat ON dat USING gbtree (pid);
-- ============================================================================

drop table if exists stat;
create table stat(id serial, pid bigint, tp timestamp, label text);
select * from stat;

-- ============================================================================

set search_path = postgres,public;


  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[1]]'); 
  select '[[1]]' as step, current_timestamp;

insert into dat(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[2]]'); 
  select '[[2]]' as step, current_timestamp;

insert into dat(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[3]]'); 
  select '[[3]]' as step, current_timestamp;

insert into dat(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'Exit'); 
  select 'Exit' as step, current_timestamp;


EOF

./debug-install/bin/psql --pset=pager=off -d 'postgres' -f 15901.sql

```



```bash
cd ~/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build

cat > 15901.sql << EOF
select version();
select pg_backend_pid();

-- ============================================================================
create extension if not exists pgpro_gbtree;
select * from pg_extension where extname = 'pgpro_gbtree';

-- ============================================================================
drop table if exists configure;
create table configure
(
    id int primary key default 1,
    cnt int default 0
    constraint configure_check check ( id = 1 )

);
insert into configure(cnt) values (200);
update configure set cnt = 50000 where id = 1;
select * from configure;

-- ============================================================================
drop table if exists dat;

create table dat(pid bigint , n int primary key) partition by range(n);

create table part_1_dat partition of dat for values from (-1000) TO (0);
create table part_2_dat partition of dat for values from (0) TO (1000);
create table part_3_dat partition of dat for values from (1000) TO (10000);
create table part_4_dat partition of dat for values from (10000) TO (1000000);
create table part_5_dat partition of dat for values from (1000000) TO (100000000);
create table part_6_dat partition of dat for values from (100000000) TO (2000000000);

CREATE INDEX gbt_dat ON dat USING gbtree (pid);
-- ============================================================================

drop table if exists stat;
create table stat(id serial, pid bigint, tp timestamp, label text);
select * from stat;

-- ============================================================================

set search_path = postgres,public;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[1]]'); 
  select '[[1]]' as step, current_timestamp;
commit;

begin transaction isolation level read uncommitted;

insert into dat(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[2]]'); 
  select '[[2]]' as step, current_timestamp;
commit;

begin transaction isolation level read committed;

insert into dat(pid, n)
select pid, n
from generate_series((select cnt from configure)+1,(select 2*cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[3]]'); 
  select '[[3]]' as step, current_timestamp;
commit;

begin transaction isolation level repeatable read ;

insert into dat(pid, n)
select pid, n
from generate_series((select 2*cnt from configure)+1,(select 4*cnt from configure)) as n, pg_backend_pid() pid;

commit;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'Exit'); 
  select 'Exit' as step, current_timestamp;
commit;

EOF

./debug-install/bin/psql --pset=pager=off -d 'postgres' -f 15901.sql

```




```bash
cd ~/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build

cat > 15901.sql << EOF
select version();
select pg_backend_pid();

-- ============================================================================
create extension if not exists pgpro_gbtree;
select * from pg_extension where extname = 'pgpro_gbtree';

-- ============================================================================
drop table if exists configure;
create table configure
(
    id int primary key default 1,
    cnt int default 0
    constraint configure_check check ( id = 1 )

);
insert into configure(cnt) values (200);
update configure set cnt = 50000 where id = 1;
select * from configure;

-- ============================================================================
drop table if exists dat;

create table dat(pid bigint , n int primary key) partition by range(n);

create table part_1_dat partition of dat for values from (-1000) TO (0);
create table part_2_dat partition of dat for values from (0) TO (1000);
create table part_3_dat partition of dat for values from (1000) TO (10000);
create table part_4_dat partition of dat for values from (10000) TO (1000000);
create table part_5_dat partition of dat for values from (1000000) TO (100000000);
create table part_6_dat partition of dat for values from (100000000) TO (2000000000);

CREATE INDEX gbt_dat ON dat USING gbtree (pid);
-- ============================================================================

drop table if exists stat;
create table stat(id serial, pid bigint, tp timestamp, label text);
select * from stat;

-- ============================================================================

EOF

./debug-install/bin/psql --pset=pager=off -d 'postgres' -f 15901.sql

```


```bash
cd ~/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build

cat > 15901.sql << EOF
select version();
select pg_backend_pid();

set search_path = postgres,public;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[1]]'); 
  select '[[1]]' as step, current_timestamp;
commit;

begin transaction isolation level read uncommitted;

insert into dat(pid, n)
select pid, n
from generate_series(1,(select cnt from configure)) as n, pg_backend_pid() pid;
rollback;
commit;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[2]]'); 
  select '[[2]]' as step, current_timestamp;
commit;

begin transaction isolation level read committed;

insert into dat(pid, n)
select pid, n
from generate_series((select cnt from configure)+1,(select 2*cnt from configure)) as n, pg_backend_pid() pid;
rollback;
commit;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'[[3]]'); 
  select '[[3]]' as step, current_timestamp;
commit;

begin transaction isolation level repeatable read ;

insert into dat(pid, n)
select pid, n
from generate_series((select 2*cnt from configure)+1,(select 4*cnt from configure)) as n, pg_backend_pid() pid;
rollback;
commit;

begin; 
  insert into stat(pid,tp,label) values (pg_backend_pid(), current_timestamp(3),'Exit'); 
  select 'Exit' as step, current_timestamp;
commit;

EOF

./debug-install/bin/psql --pset=pager=off -d 'postgres' -f 15901.sql

```



```bash
cd ~/Development/Repo/git.postgrespro.ru/pgpro-dev/postgrespro/build

cat > 15901.sql << EOF
select version();
select pg_backend_pid();

select * from pg_extension where extname = 'pgpro_gbtree';

select * from configure;

select * from stat;

select count(1) from dat limit 100;

SELECT * FROM pg_backend_memory_contexts 
WHERE name LIKE '%gb%' OR name LIKE '%scan%';

-- Детальная информация о контекстах памяти
SELECT 
    name,
    pg_size_pretty(sum(used_bytes)) as used,
    pg_size_pretty(sum(total_bytes)) as total,
    count(*) as contexts
FROM pg_backend_memory_contexts 
GROUP BY name 
ORDER BY sum(used_bytes) DESC;

-- Мониторинг памяти процесса PostgreSQL
SELECT 
    pid,
    usename,
    application_name,
    backend_start,
    state
FROM pg_stat_activity 
WHERE datname = current_database();
-- ============================================================================
EOF

./debug-install/bin/psql --pset=pager=off -d 'postgres' -f 15901.sql

```




