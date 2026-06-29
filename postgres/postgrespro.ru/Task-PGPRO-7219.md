
## Common link.

[Подключение и работа с фермами](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249666465)

[Известные проблемы, мешающие прохождению тестов и регламент работы с ними](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=273856445)

[Ведение тестовой документации (Test Management)](https://confluence.postgrespro.ru/pages/viewpage.action?pageId=249683715)

## Task - PGPRO-7219

Снять ограничение 2^53 на максимальный размер 64-битного GUC:

[Jira](https://jira.postgrespro.ru/browse/PGPRO-7219)



```bash
source ${notes}/bash/func-pg.sh
killall postgres

{
  # User options by issue : 18463
  export repo=~/task/7219/ent;
  export branch=origin/7219-ent-16-test;
  declare -A gucs=()
}

env-pg ${repo}
git-pg ${branch} ${notes}/patch/task/7219-v-test1.patch
ins-m32-pg

echo "install : ${install}"
init-pg
start-pg

# for val in $(seq 10 15); do
#   set-guc "sighup:autovacuum_vacuum_threshold:${val}" 1 && echo "Ok : ${val}" || echo "Err : ${val}"
# done;

cd ${build} && (
  echo "build : $(pwd)"
  # Ok
  make -s -C src/test/regress installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
  # coredumpctl
  make -s -C src/test/gucs installcheck PG_TEST_EXTRA=gucs PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
  # coredumpctl
  # make -s -C src/test/gucs check PG_TEST_EXTRA=gucs PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
)

cd ${home}
# ps aux | grep [p]ostgres:

# grep VALGRINDERROR $l2
coredumpctl --no-pager --since="2 minutes ago"
```

```text
# +++ regress install-check in src/test/regress +++
# using postmaster on Unix socket, default port

--snip--

1..243
# All 243 tests passed.
# +++ tap install-check in src/test/gucs +++
t/001_test_set_gucs.pl .. 26/? Bailout called.  Further testing stopped:  pg_ctl start failed
t/001_test_set_gucs.pl .. Dubious, test returned 255 (wstat 65280, 0xff00)
All 27 subtests passed 

Test run interrupted!

Test Summary Report
-------------------
t/001_test_set_gucs.pl (Wstat: 65280 (exited 255) Tests: 27 Failed: 0)
  Non-zero exit status: 255
  Parse errors: No plan found in TAP output
Files=1, Tests=27,  6 wallclock secs ( 0.02 usr  0.00 sys +  0.84 cusr  0.30 csys =  1.16 CPU)
Result: FAIL



```

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/7219

export pg=ent-16
export up=origin/7219-REL_16-test

mkdir -p ${task} ${task}/patch/ ${task}/tmp/
test -d ${task}/patch/ && (test -f ${task}/patch/empty.patch || touch ${task}/patch/empty.patch)

export patch=${task}/patch/empty.patch

# git diff > ~/task/17144/patch/test.patch
# export patch=${task}/patch/test.patch

export port=5433

cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}") || echo "[None] <pid> by socket .s.PGSQL.${port}"

  test -d ${pg} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${pg}
  
  cd ${pg} && (
    # ! Need UDP for: git fetch 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${up} && echo -e "[Ok] git checkout -f ${up}"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} 
      echo -e "\033[32m[Ok] git apply patch :\033[0m ${patch}" 
       
      mkdir -p build
      cd build && (
        echo "configure ..."
        #           --enable-svt5 \
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
        CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
          --enable-debug --enable-tap-tests --enable-cassert \
          --prefix=$(pwd)/install --with-pgport=${port} \
          --quiet
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
        # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
        #   --enable-debug --enable-tap-tests --enable-cassert \
        #   --without-readline --without-zlib --without-icu \
        #   --quiet --prefix=$(pwd)/install
        
        echo "install ..."
        make -sj$(nproc) install-world-bin
        
        cd install && (
          ./bin/initdb -D ./data -k
     
          export LOG=./data/postgresql.logfile
          export CONF=./data/postgresql.conf
          
              
          ./bin/pg_ctl start -D ./data -l ${LOG}
          ./bin/psql --pset=pager=off \
                      -d 'postgres' \
                      -c "select pg_backend_pid(), version();"
          # Не останавливаем для проведения installcheck
          # ./bin/pg_ctl stop -D ./data
        )
        cd ..
        # make -s -C src/test/modules/test_autovacuum installcheck PROVE_TESTS=t/001_basic.pl PG_TEST_NOCLEAN=1 TAB_COUNT=1500 TEST_LOOP=10 || echo "-- [TAP ERR] --"
        make -s -C src/test/gucs check PG_TEST_EXTRA=gucs PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
      )
    )
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


## Tests

```bash
pgpro-git; go-git; copy-mk
  
up-node COMMIT=1 NODE=test-16-tap PORT=52005 PATCH=1 CONFIGURE_PARAMS='--enable-tap-tests'
do-node prefix stop delete all check install init start status 

echo '> jomik'
```

This check:
```c++
/*
* GUC check_hook for huge_page_size
  */
  bool
  check_huge_page_size(int64 *newval, void **extra, GucSource source)
  {
  if (*newval != 0)
  {
  GUC_check_errdetail("huge_page_size must be 0 on this platform.");
  return false;
  }
  return true;
  }


```


```text
Антон Мельников добавил(а) комментарий - 26 мар 2025 13:12
1) перенести изменения в существующую функцию parse_int64(), а отдельную функцию не делать.
2) одну из существующих GUC переменных, позволяющую указывать единицы измерения, сделать 64-битной и использовать ее для тестов.

huge_page_size — параметр, который определяет использование больших страниц памяти (Huge Pages) в различных системах, включая PostgreSQL
```




```text
Дарья Шанина добавил(а) комментарий - 25 мар 2025 14:37
Антон Мельников ,

отдельную ветку сдеала;
коммит теперь один, лишнее убрала;
тесты прошли.

Вопрос - какие тесты прошли?
Если встать на начало доработок на ветке 
и сделать - 
make all check contrib check-world
получаем провал на check-world

# +++ isolation check in src/test/modules/brin +++
# using temp instance on port 61704 with PID 190291
not ok 1     - summarization-and-inprogress-insertion       18 ms
# (test process exited with exit code 1)
1..1
# 1 of 1 tests failed.


```



```sql
-- Можно проверить что что-то из conf не может быть применено
select * from pg_file_settings where error is not null;
```

## Vanilla

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/7219

export pg=vanilla
export up=origin/master
export port=5435

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}") || echo "[None] <pid> by socket .s.PGSQL.${port}"

  test -d ${pg} || git clone git@github.com:postgres/postgres.git ${pg}
  
  cd ${pg} && (
    # ! Need UDP for: git fetch 
    git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${up}
    git remote -v | echo "repo : $(cat)"
    git rev-parse HEAD | echo "commit : $(cat)"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    git --no-pager tag | grep 'REL_18'
    
      mkdir -p build
      cd build && (
        echo "configure ..."
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
        CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
          --enable-debug --enable-tap-tests --enable-cassert \
          --quiet --prefix=$(pwd)/install
          --prefix=$(pwd)/install --with-pgport=${port} \
          --quiet
        # ----------------------------------------------------------------------------------------------------------------
        # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
        # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
        #   --enable-debug --enable-tap-tests \
        #   --without-readline --without-zlib --without-icu \
        #   --prefix=$(pwd)/install --with-pgport=${port} \
        #   --quiet
        
        echo "install ..."
        make -sj$(nproc) install-world-bin
        
        cd install && (
          ./bin/initdb -D ./data -k
   
          export log=./data/postgresql.logfile
          export conf=./data/postgresql.conf

          ./bin/pg_ctl start -D ./data -l ${log}
          ./bin/psql --pset=pager=off \
                     -d "postgres" \
                     -c "select pg_backend_pid(), version();"
        # Не останавливаем для проведения installcheck
        # ./bin/pg_ctl stop -D ./data
        )
      ) 
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep 2026-02-19
```

## Ent

```bash
# Собираем БД 
# ----------------------------------------------------------------------------------------------------------------------
export task=~/task/7219

export pg=ent-16
export up=origin/7219-REL_16-test
export port=5433

#export pg=ent-master
#export up=origin/ent-master
#export port=5434

mkdir -p ${task}
cd ${task} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] \
    && (kill -9 $pid && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}") || echo "[None] <pid> by socket .s.PGSQL.${port}"

  test -d ${pg} || git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git ${pg}
  
  cd ${pg} && (
    # git fetch --all
    git clean -dfxq
    git reset --hard
    git checkout -f ${up} && echo -e "[Ok] git checkout -f ${up}"
    git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso
    
    mkdir -p build
    cd build && (
      echo "configure ... "
      # ----------------------------------------------------------------------------------------------------------------
      # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
      CC='/usr/bin/gcc-15' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
        --enable-debug --enable-tap-tests --enable-cassert \
        --prefix=$(pwd)/install --with-pgport=${port} \
        --quiet
      # ----------------------------------------------------------------------------------------------------------------
      # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)   
      # CC='/usr/bin/gcc-15 -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
      #   --enable-debug --enable-tap-tests --enable-cassert \
      #   --without-readline --without-zlib --without-icu \
      #   --prefix=$(pwd)/install --with-pgport=${port} \
      #   --quiet
      
      echo "install ... "
      make -sj$(nproc) install-world-bin
      
      cd install && (
        ./bin/initdb -D ./data -k
   
        export log=./data/postgresql.logfile
        export conf=./data/postgresql.conf

        ./bin/pg_ctl start -D ./data -l ${log}
        ./bin/psql --pset=pager=off \
                    -d "postgres" \
                    -c "select pg_backend_pid(), version();"
        # Не останавливаем для проведения installcheck
        # ./bin/pg_ctl stop -D ./data
      )
      cd ..
      echo "check ... "
      make -s -C src/test/gucs check PG_TEST_EXTRA=gucs PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
      echo "installcheck .. "
      make -s -C src/test/gucs check PG_TEST_EXTRA=gucs PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    )
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


```sql
-- https://postgrespro.ru/docs/postgrespro/18/view-pg-file-settings
     
-- Посмотреть контекст и категорию gucs
    
-- https://postgrespro.ru/docs/enterprise/18/runtime-config?lang=en
-- https://postgrespro.ru/docs/enterprise/18/runtime-config?lang=ru
select context, category, count(*),
       (select string_agg(t.name,',')
        from pg_settings t
        where (t.context, t.category) = (tt.context, tt.category)
          and t.name in ('huge_page_size', 'autovacuum_vacuum_threshold', 'work_mem'))
from pg_settings tt
group by context, category
order by context, category;

-- https://postgrespro.ru/docs/enterprise/18/runtime-config-preset
select * from pg_settings where context='internal';

-- https://postgrespro.ru/docs/enterprise/18/runtime-config-developer
select * from pg_settings where context='backend';
```


```bash
export pg=ent-16 test=p1

declare -A gucs=(
    [u1]="user:work_mem:16MB"
    [u2]="user:maintenance_work_mem:8MB"
    [p1]="postmaster:huge_page_size:4MB"
    [p2]="postmaster:min_dynamic_shared_memory:160MB"
    [s1]="sighup:log_rotation_size:160MB"
    [s2]="sighup:autovacuum_vacuum_threshold:5"
)

cd ~/task/7219/${pg}/build/install/ && (
  echo "pwd : $(pwd)"
  
  if [[ -n "${gucs[$test]}" ]]; then
    IFS=':' read -r context guc value <<< "${gucs[$test]}"
    export context guc value
  else
    echo "Unknown test : $test"
    exit 1
  fi
  
  export log=./data/postgresql.logfile
  export conf=./data/postgresql.conf

  export stmt="
               select 'current_setting' as method, '${guc}' as name, current_setting('${guc}') as value;
               select 'pg_file_settings' as method, name, setting as value, applied, error  
                 from pg_file_settings where name = '${guc}';
             "
             
  get-guc() {
    sed -n "/^#\?${guc}/{=;p}" ${conf}
    echo
    ./bin/psql --pset=pager=off -d "postgres" -c "${stmt}"
  }
       
  echo "Get guc (by ${conf}):"
  get-guc
 
  echo "Try set guc :"
  sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}  
  # Для gucs из контекста (pg_file_settings.context) postmaster, 
  # не проходит проверка применимости значения, совпадает с ванильным поведением,
  # при установке того же значения проверка проходит успешно.
  get-guc
             
  echo "Restart ... "
  ./bin/pg_ctl restart -D ./data -l ${log}
  
  echo; echo "Check guc :"
  get-guc
)
cd -
```

```text
Иван Михайловский (26.03.2026 10:24):
Антон привет. можно вопрос по гукам?!
Есть такое представление https://postgrespro.ru/docs/enterprise/18/view-pg-file-settings
но почему то гуки из контекста "постмастер" при проверке говорит на них - не применимо, на любые значения, это совпадает с ванильным поведением но странно
```
Get guc (by ./data/postgresql.conf):
134
#huge_page_size = 0                     # zero for system default

method      |      name      | value
-----------------+----------------+-------
current_setting | huge_page_size | 0
(1 row)

method | name | value | applied | error
--------+------+-------+---------+-------
(0 rows)

Try set guc :
134
huge_page_size = 4MB

method      |      name      | value
-----------------+----------------+-------
current_setting | huge_page_size | 0
(1 row)

method      |      name      | value | applied |            error             
------------------+----------------+-------+---------+------------------------------
pg_file_settings | huge_page_size | 4MB   | f       | setting could not be applied
(1 row)

Restart ...
waiting for server to shut down.... done
server stopped
waiting for server to start.... done
server started

Check guc :
134
huge_page_size = 4MB

method      |      name      | value
-----------------+----------------+-------
current_setting | huge_page_size | 4MB
(1 row)

method      |      name      | value | applied | error
------------------+----------------+-------+---------+-------
pg_file_settings | huge_page_size | 4MB   | t       |
(1 row)


Иван Михайловский (26.03.2026 10:26):
для контекста юзер и др, представление работает корректно pg_file_settings, стоит это посмотреть или в сообщество написат, но может это правильное поведение не пойму пока. может тебе известна проблема?!

Антон Мельников (26.03.2026 12:54):
Привет!
А как ты ставил huge_page_size = 4MB ? В файле прописал или SQL командой?

и

Каким SQL запросом ты вот это получил:
      method      |      name      | value | applied |            error             
------------------+----------------+-------+---------+------------------------------
pg_file_settings | huge_page_size | 4MB   | f       | setting could not be applied
(1 row)
?

Иван Михайловский (26.03.2026 12:54):
в файле

Иван Михайловский (26.03.2026 12:55):
вот мой скрипт
bash
export pg=ent-16 test=p1


declare -A gucs=(
    [u1]="user:work_mem:16MB"
    [u2]="user:maintenance_work_mem:8MB"
    [p1]="postmaster:huge_page_size:4MB"
    [p2]="postmaster:min_dynamic_shared_memory:160MB"
    [s1]="sighup:log_rotation_size:160MB"
    [s2]="sighup:autovacuum_vacuum_threshold:5"
)


cd ~/task/7219/${pg}/build/install/ && (
  echo "pwd : $(pwd)"
  
  if [[ -n "${gucs[$test]}" ]]; then
    IFS=':' read -r context guc value <<< "${gucs[$test]}"
    export context guc value
  else
    echo "Unknown test : $test"
    exit 1
  fi
  
  export log=./data/postgresql.logfile
  export conf=./data/postgresql.conf


  export stmt="
               select 'current_setting' as method, '${guc}' as name, current_setting('${guc}') as value;
               select 'pg_file_settings' as method, name, setting as value, applied, error  
                 from pg_file_settings where name = '${guc}';
             "
             
  get-guc() {
    sed -n "/^#\?${guc}/{=;p}" ${conf}
    echo
    ./bin/psql --pset=pager=off -d "postgres" -c "${stmt}"
  }
       
  echo "Get guc (by ${conf}):"
  get-guc
 
  echo "Try set guc :"
  sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}  
  # Для gucs из контекста (pg_file_settings.context) postmaster, 
  # не проходит проверка применимости значения, совпадает с ванильным поведением,
  # при установке того же значения проверка проходит успешно.
  get-guc
             
  echo "Restart ... "
  ./bin/pg_ctl restart -D ./data -l ${log}
  
  echo; echo "Check guc :"
  get-guc
)
cd -


Антон Мельников (26.03.2026 12:55):
Понятно. А потом делал SELECT pg_reload_conf();?

Антон Мельников (26.03.2026 12:57):
Вижу-вижу. Понятно

Антон Мельников (26.03.2026 13:22):
Нормальное поведение. 
Вот это:
postgres=# select 'pg_file_settings' as method, name, setting as value, applied, error from pg_file_settings where name = 'huge_page_size';
method            | name           | value | applied |error
------------------+----------------+-------+---------+------------------------------
 pg_file_settings | huge_page_size | 4MB   | f       | setting could not be applied
(1 row)
после того, как новое значение huge_page_size записано в postgresql.conf означает, 
что новое значение не может быть применено без перезагрузки сервера.
Можно убедиться, что применение нового значения запланировано и ожидается:
postgres=# SELECT name, setting, pending_restart FROM pg_settings WHERE name = 'huge_page_size';
name            | setting | pending_restart 
----------------+---------+-----------------
 huge_page_size | 0       | t
(1 row)

Антон Мельников (26.03.2026 13:28):
На первый взгляд есть некая логическая кривость в описании столбца applied

applied bool
True if the value can be applied successfully

Тут по смыслу получается, это относится только к применению без перезагрузки сервера.
Но упоминание об этом есть дальше по тексту:
If an individual setting cannot be applied (e.g., invalid value, or the setting cannot be changed after server start)

Если бы это была наша документация, то я бы предложил сделать более четкие и однозначные формулировки. А для ванилы не знаю, стоит ли этим заморачиваться
```


```bash
export pb=~/task/7219/ent-16/build/

item=0
cd ${pb} && (
  while true; do
    item=$((item + 1))
    echo "date test: $(date +%Y-%m-%d), item : ${item}"
    # make -s -C src/test/gucs check PG_TEST_EXTRA=gucs PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    make -s -C src/test/gucs installcheck PG_TEST_EXTRA=gucs PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
    sleep 1
  done   
)
cd -
```



```sql
/*
pg_reload_conf () → boolean

Даёт всем процессам сервера Postgres Pro команду перезагрузить файлы конфигурации. 
(Для этого посылается сигнал SIGHUP главному процессу, который, в свой очередь, 
посылает SIGHUP всем своим дочерним процессам.) Вы можете прочитать представления 
pg_file_settings, pg_hba_file_rules и pg_ident_file_mappings, 
чтобы проверить файлы конфигурации на предмет возможных ошибок перед перезагрузкой.
*/
```


src/backend/utils/misc/guc-file.l:467
```c++
		if (scres > 0)
		{
			/* variable was updated, so log the change if appropriate */
			if (pre_value)
			{
				const char *post_value = GetConfigOption(item->name, true, false);

				if (!post_value)
					post_value = "";
				if (strcmp(pre_value, post_value) != 0)
					ereport(elevel,
							(errmsg("parameter \"%s\" changed to \"%s\"",
									item->name, item->value)));
			}
			item->applied = true;
		}
		else if (scres == 0)
		{
			error = true;
			item->errmsg = pstrdup("setting could not be applied");
			ConfFileWithError = item->filename;
		}
		else
		{
			/* no error, but variable's active value was not changed */
			item->applied = true;
		}
```


src/backend/utils/misc/guc.c:9035
```c++
/*
 * Sets option `name' to given value.
 *
 * The value should be a string, which will be parsed and converted to
 * the appropriate data type.  The context and source parameters indicate
 * in which context this function is being called, so that it can apply the
 * access restrictions properly.
 *
 * If value is NULL, set the option to its default value (normally the
 * reset_val, but if source == PGC_S_DEFAULT we instead use the boot_val).
 *
 * action indicates whether to set the value globally in the session, locally
 * to the current top transaction, or just for the duration of a function call.
 *
 * If changeVal is false then don't really set the option but do all
 * the checks to see if it would work.
 *
 * elevel should normally be passed as zero, allowing this function to make
 * its standard choice of ereport level.  However some callers need to be
 * able to override that choice; they should pass the ereport level to use.
 *
 * is_reload should be true only when called from read_nondefault_variables()
 * or RestoreGUCState(), where we are trying to load some other process's
 * GUC settings into a new process.
 *
 * Return value:
 *	+1: the value is valid and was successfully applied.
 *	0:	the name or value is invalid, or it's invalid to try to set
 *		this GUC now; but elevel was less than ERROR (see below).
 *	-1: no error detected, but the value was not applied, either
 *		because changeVal is false or there is some overriding setting.
 *
 * If there is an error (non-existing option, invalid value, etc) then an
 * ereport(ERROR) is thrown *unless* this is called for a source for which
 * we don't want an ERROR (currently, those are defaults, the config file,
 * and per-database or per-user settings, as well as callers who specify
 * a less-than-ERROR elevel).  In those cases we write a suitable error
 * message via ereport() and return 0.
 *
 * See also SetConfigOption for an external interface.
 */
int
set_config_option(const char *name, const char *value,
				  GucContext context, GucSource source,
				  GucAction action, bool changeVal, int elevel,
				  bool is_reload)
```



