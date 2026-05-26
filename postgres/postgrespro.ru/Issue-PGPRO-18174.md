
## Build



```bash
# 
# ---------------------------------------------------------
{
  export test=on
  
  export repo=~/pgpro;
  # export branch=origin/18174-ent-18;
  export branch=origin/18174-ent-18;
  
  export patch=${notes}/patch/task/empty.patch

  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  export hba=${data}/pg_hba.conf;
  
  export port=5432;
  
  home=$(pwd);
  mkdir -p ${repo};
}

cd ${repo} && (
  echo "repo : $(pwd)"
  # Killing 
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (
    echo "Socket : $(ss -xlp | grep ${pid})"
    kill -9 ${pid} && echo "Kill -9 ${pid}"
  )
  # Clone
  hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
  (ls -A . 1>/dev/null 2>&1) && (
    test -z "$(ls -A . )" && ( 
      git clone ${hub1} . || git clone ${hub2} . 
    )
  )
  # Git
  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
#  git fetch --all
#  git clean -dfxq
#  git reset --hard
#  git checkout -f ${branch}
  git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
  test -f ${patch} && (
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} && echo "git apply ${patch}"
    ) || exit 0
  )
  mkdir -p ${build}
)
  
cd ${build} && (
  echo "build : $(pwd)"
  echo "gcc : $(gcc --version)"
  echo "configure ..."  
  echo "--relative-to : $(realpath --relative-to=$(pwd) ${repo})"
  # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
  CPPFLAGS="-DUSE_VALGRIND" \
  $(realpath --relative-to=$(pwd) ${repo})/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
    --prefix=${install} --with-pgport=${port} \
    --quiet

  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) install -C src/test/modules/injection_points 
)

cd ${install} && (
  echo "install : $(pwd)"
  ./bin/initdb -D ${data} -k
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version();
                  select current_setting('enable_part_by_ref');
                  select 'pg_file_settings' as method, name, setting as value, applied, error  
                    from pg_file_settings where name in ('work_mem','shared_buffers','enable_part_by_ref');
                  "   
)

cd ${build} && (
  echo "build : $(pwd)"
  # make -s -C src/test/regress installcheck
)

# Set GUC
# -----------------------------------------------------------------------
cd ${install}  && (
  exit 0;
  echo "install : $(pwd)"
  
  declare -A gucs=(
    [u1]="user:work_mem:16MB"
    [on]="superuser:enable_part_by_ref:on"
    [off]="superuser:enable_part_by_ref:off"
  )
  if [[ -n "${gucs[$test]}" ]]; then
    IFS=':' read -r context guc value <<< "${gucs[$test]}"
    export context guc value
  else
    echo "Unknown test : $test"
    # exit 1
  fi
  
  export stmt="
               select 'current_setting' as method, '${guc}' as name, current_setting('${guc}') as value;
               select 'pg_file_settings' as method, name, setting as value, applied, error  
                 from pg_file_settings where name = '${guc}';
              "
             
  get-guc() {
    echo "conf : "
    sed -n "/^#\?${guc}/{=;p}" ${conf}
    echo "stmt :"
    ./bin/psql --pset=pager=off -d "postgres" -c "${stmt}"
  }
  
  echo "Get guc (by ${conf}):"
  get-guc
 
  echo "Try set guc :"
  if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]] 
  then
    echo "${guc} = ${value}" >> ${conf}
  else
    sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf} 
  fi
  # Для gucs из контекста (pg_file_settings.context) postmaster, 
  # не проходит проверка применимости значения, совпадает с ванильным поведением,
  # при установке того же значения проверка проходит успешно.
  get-guc
             
  echo "Restart ... "
  ./bin/pg_ctl restart -D ./data -l ${log}
  
  echo; echo "Check guc :"
  get-guc
)
  
cd ${build} && (
  echo "build : $(pwd)"
  make -s -C src/test/regress installcheck
)
  
cd ${install} && (
  echo "install : $(pwd)"
  # ./bin/pg_ctl stop -D ${data}  
)

cd ${home}
ss -xlp | grep .s.PGSQL.
```


```bash
{
  export test=on
  
  export repo=~/pgpro;
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  
  home=$(pwd);
}

cd ${install}  && (
  echo "install : $(pwd)"
  
  echo "Restart ... "
  ./bin/pg_ctl restart -D ${data} -l ${log}

)
cd ${home}
```


## Hand test

```bash
# 
# ---------------------------------------------------------
{
  export test=on2
  
  # export repo=~/issue/18174/ent-master;
  # export branch=origin/18174-ent-18;
  # export patch=${notes}/patch/task/empty.patch
  
  export repo=~/issue/18154/ent;
  export branch=origin/18154-ent-master;
  export patch=${notes}/patch/task/18154-v-test-1.patch

  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  export port=5432;
  
  home=$(pwd);
  mkdir -p ${repo};
}

cd ${repo} && (
  echo "repo : $(pwd)"
  # Killing 
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (
    echo "Socket : $(ss -xlp | grep ${pid})"
    kill -9 ${pid} && echo "Kill -9 ${pid}"
  )
  # Clone
  hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
  (ls -A . 1>/dev/null 2>&1) && (
    test -z "$(ls -A . )" && ( 
      git clone ${hub1} . || git clone ${hub2} . 
    )
  )
  # Git
  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${branch}
  git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
  test -f ${patch} && (
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} && echo "git apply ${patch}"
    ) || exit 0
  )
  mkdir -p ${build}
)
  
cd ${build} && (
  echo "build : $(pwd)"
  echo "gcc : $(gcc --version)"
  echo "configure ..."  
  echo "realpath --relative-to=\$(pwd) \${repo} : $(realpath --relative-to=$(pwd) ${repo})"
  # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
  CPPFLAGS="-DUSE_VALGRIND" \
  $(realpath --relative-to=$(pwd) ${repo})/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
    --prefix=${install} --with-pgport=${port} \
    --quiet
#  CFLAGS="-std=gnu17 -O2 -DNDEBUG -fPIE -pie -Wall -Wno-discarded-qualifiers -Wno-attributes" \
#  $(realpath --relative-to=$(pwd) ${repo})/configure \
#    --disable-debug \
#    --prefix=${install} --with-pgport=${port} \
#    --quiet

  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) install -C src/test/modules/injection_points 
)

cd ${install} && (
  echo "install : $(pwd)"
  ./bin/initdb -D ${data} -k 2> initdb.log
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version();
                  select current_setting('enable_part_by_ref');
                  select 'pg_file_settings' as method, name, setting as value, applied, error  
                    from pg_file_settings where name in ('work_mem','shared_buffers','enable_part_by_ref');
                  "   
)

cd ${build} && (
  echo "build : $(pwd)"
  # make -s -C src/test/regress installcheck
)

# Set GUC
# -----------------------------------------------------------------------
cd ${install}  && (
  echo "install : $(pwd)"
  
  declare -A gucs=(
    [u1]="user:work_mem:16MB"
    [on1]="superuser:enable_part_by_ref:on"
    [off1]="superuser:enable_part_by_ref:off"
    [on2]="superuser:enable_btree_bulk_extension:on"
    [off2]="superuser:enable_btree_bulk_extension:off"
  )
  if [[ -n "${gucs[$test]}" ]]; then
    IFS=':' read -r context guc value <<< "${gucs[$test]}"
    export context guc value
  else
    echo "Unknown test : $test"
    # exit 1
  fi
  
  export stmt="
               select 'current_setting' as method, '${guc}' as name, current_setting('${guc}') as value;
               select 'pg_file_settings' as method, name, setting as value, applied, error  
                 from pg_file_settings where name = '${guc}';
              "
             
  get-guc() {
    echo "conf : "
    sed -n "/^#\?${guc}/{=;p}" ${conf}
    echo "stmt :"
    ./bin/psql --pset=pager=off -d "postgres" -c "${stmt}"
  }
  
  echo "Get guc (by ${conf}):"
  get-guc
 
  echo "Try set guc :"
  if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]] 
  then
    echo "${guc} = ${value}" >> ${conf}
  else
    sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf} 
  fi
  # Для gucs из контекста (pg_file_settings.context) postmaster, 
  # не проходит проверка применимости значения, совпадает с ванильным поведением,
  # при установке того же значения проверка проходит успешно.
  get-guc
             
  echo "Restart ... "
  ./bin/pg_ctl restart -D ./data -l ${log}
  
  echo; echo "Check guc :"
  get-guc
)
  
cd ${build} && (
  echo "build : $(pwd)"
  # make -s -C src/test/regress installcheck
)
  
cd ${install} && (
  echo "install : $(pwd)"
  # ./bin/pg_ctl stop -D ${data}  
)

cd ${home}
ss -xlp | grep .s.PGSQL.
```

```sql

select context, category, count(*),
       (select string_agg(t.name,',')
        from pg_settings t
        where (t.context, t.category) = (tt.context, tt.category)
          and t.name in ('huge_page_size', 'autovacuum_vacuum_threshold', 'work_mem', 'enable_part_by_ref'))
from pg_settings tt
group by context, category
order by category, context ;


select * from pg_settings where category = 'Preset Options';

```


```bash
{
  export test=on
  
  export repo=~/issue/18174/ent-master;
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  export hba=${data}/pg_hba.conf;
  
  export port=5432;
  
  home=$(pwd);
}

cd ${install}  && (
  echo "install : $(pwd)"
  
  declare -A gucs=(
    [u1]="user:work_mem:16MB"
    [on]="superuser:enable_part_by_ref:on"
    [off]="superuser:enable_part_by_ref:off"
  )
  if [[ -n "${gucs[$test]}" ]]; then
    IFS=':' read -r context guc value <<< "${gucs[$test]}"
    export context guc value
  else
    echo "Unknown test : $test"
    # exit 1
  fi
  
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
#  (
#    test "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == ""
#  ) && (
#    echo "${guc} = ${value}" >> ${conf}
#  ) || (
#    sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf} 
#  )
   
  if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]] 
  then
    echo "${guc} = ${value}" >> ${conf}
  else
    sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf} 
  fi
  # Для gucs из контекста (pg_file_settings.context) postmaster, 
  # не проходит проверка применимости значения, совпадает с ванильным поведением,
  # при установке того же значения проверка проходит успешно.
  get-guc
             
  echo "Restart ... "
  ./bin/pg_ctl restart -D ${data} -l ${log}
  
  echo; echo "Check guc :"
  get-guc
)
cd ${home}
```




```bash
{
  export test=on
  
  export repo=~/issue/18174/ent-master;
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  
  home=$(pwd);
}

cd ${install}  && (
  echo "install : $(pwd)"
  
  declare -A gucs=(
    [on]="superuser:enable_part_by_ref:on"
    [off]="superuser:enable_part_by_ref:off"
  )
  if [[ -n "${gucs[$test]}" ]]; then
    IFS=':' read -r context guc value <<< "${gucs[$test]}"
    export context guc value
  else
    echo "Unknown test : $test"
    exit 1
  fi
  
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
  if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]] 
  then
    echo "${guc} = ${value}" >> ${conf}
  else
    sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf} 
  fi
  get-guc
             
  echo "Restart ... "
  ./bin/pg_ctl restart -D ${data} -l ${log}
  
  echo; echo "Check guc :"
  get-guc
)
cd ${home}
```



```bash
{
  export test=on
  
  export repo=~/issue/18174/ent-master;
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  
  home=$(pwd);
}

cd ${install}  && (
  echo "install : $(pwd)"
  
  echo "Restart ... "
  ./bin/pg_ctl restart -D ${data} -l ${log}

)
cd ${home}
```






CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
CPPFLAGS="-DUSE_VALGRIND" \
../configure \
--enable-debug --enable-tap-tests --enable-cassert --enable-injection-points




```text
Важно! 
При проведении манипуляций через gdb, блокировать сигнал SIGUSR1 от postmaster, 
добавив `-ex "handle SIGUSR1 noprint nostop pass"` в цепочку действий.

Иначе будет Segfault из-за того, что -ex "действия" в GDB может быть прерван сигналом SIGUSR1 (ProcSignalBarrier от postmaster), 
в результате возникает неопределённое состояние. Последующий висячие указатели 
из shared memory -> SIGSEGV.

В PostgreSQL SIGUSR1 используется для ProcSignalBarrier — синхронизация между процессами, уведомления от других backend-процессов

```
```bash
(
  ppid=$(ps -o ppid= -p $(pgrep -f "[p]ostgres:") | sed -n 's/^[[:space:]]*//p' | sort -u)
  echo "$(ps -o pid,cmd -p ${ppid})"
  [[ -n "${ppid}" && "${ppid}" =~ ^[0-9]+$ ]] && (
    echo "gdb -p ${ppid} -batch -ex ... "
    gdb -p ${ppid} -batch -ex "print enable_part_by_ref"
  )
  for pid in $(ps -o pid= -p $(pgrep -f "[p]ostgres:") | sed -n 's/^[[:space:]]*//p'); do
    echo "$(ps -o pid,cmd -p ${pid})"
    [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (
      echo "gdb -p ${pid} -batch -ex ... "
      gdb -p ${pid} -batch \
          -ex "handle SIGUSR1 noprint nostop pass" \
          -ex "print enable_part_by_ref" \
          -ex "set enable_part_by_ref=1" \
          -ex 'detach'
    )
  done
)
```
Если собрать без отладочных символов gdb, то стратегия немного поменяется:
CFLAGS="-std=gnu17 -O2" ./configure --disable-debug

```text
(gdb) info variables enable_part_by_ref
All variables matching regular expression "enable_part_by_ref":

Non-debugging symbols:
0x0000000000e362f4  enable_part_by_ref
(gdb) x/b 0x0000000000e362f4
0xe362f4 <enable_part_by_ref>:  0
(gdb) set {char}0x0000000000e362f4=1
(gdb) x/b 0x0000000000e362f4
0xe362f4 <enable_part_by_ref>:  1


$ gdb -p 298154
(gdb) info inferior
  Num  Description       Connection           Executable        
* 1    process 298154    1 (native)           /home/jomikk/issue/18174/ent-master/build/install/bin/postgres 
(gdb) 
```

```text
Вывод:
Ничего не спасет от опытного взломщика с root доступом:
Символы не нужны - GDB работает с адресами
ASLR/PIE - только замедляют, не останавливают
Обфускация - увеличивает время, но не защищает

Что реально работает:
Аппаратная защита (HSM, TPM, Intel SGX)
Удаленная проверка (license server)
Юридическая защита (договоры, лицензии)
Мониторинг и логирование (обнаружение взлома)
```



```bash





# Action 2 (грязный хак - стек вызовов будет испорчен вторжением отладчика.)
# На action 2, ловим сегфолд, есть подозрение что файловый дескриптор меняет номер, утем это
export repo=~/task/17384/ent-master

cd ${repo}/build/ && (

  while true; do
    [[ "$( pgrep -f "background freezer" | wc -l)" == 1 ]] && (
      pid=$(pgrep -f "background freezer")
      [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
        fd=$(ls -l /proc/${pid}/fd/ | grep socket | sed -n 's/.* \([0-9]\+\) ->.*/\1/p')
        [[ -n "${fd}" && "${fd}" =~ ^[0-9]+$ ]] && (
          echo "$(date +"%Y-%m-%d, %H:%M:%S.%3N"), fd : ${fd}, pid : ${pid}" >> ~/17384.result
          exec 100<> /proc/${pid}/fd/${fd}
          gdb -p ${pid} -batch -ex "call (int)close((int)${fd})" -ex 'detach' \
          && echo "[Kill] Udp socket fd : ${fd} closed by pid : <${pid}>"
        ) || echo "[None] Udp socket"
      ) || echo "[None] Background freezer"
    ) || echo "[Many] Background freezer (is not one)"

    echo "sleep 10s ... "
    sleep 10
    
    # touch ~/stop2
    test -f ~/stop2 && exit 0;
  done   
)
cd -  
rm ~/stop2
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
```


(gdb) info proc mappings
Start Addr         End Addr           Size               Offset             Perms File
0x000055a870c9a000 0x000055a8712d0000 0x636000           0x0                r-xp  /home/jomikk/issue/18174/ent-master/build/install/bin/postgres
0x000055a8712d0000 0x000055a8716f6000 0x426000           0x636000           r--p  /home/jomikk/issue/18174/ent-master/build/install/bin/postgres
0x000055a8716f6000 0x000055a87171b000 0x25000            0xa5c000           r--p  /home/jomikk/issue/18174/ent-master/build/install/bin/postgres
0x000055a87171b000 0x000055a87173b000 0x20000            0xa81000           rw-p  /home/jomikk/issue/18174/ent-master/build/install/bin/postgres


# Поиск в исполняемом сегменте (rx)
(gdb) find 0x000055a870c9a000, 0x000055a8712d0000, "reference"

# Поиск в read-only данных (r--)
(gdb) find 0x000055a8712d0000, 0x000055a8716f6000, "reference"

# Поиск по всей памяти бинарника
(gdb) find 0x000055a870c9a000, 0x000055a87173b000, "reference"



# Вариант 1: Не нажимать Enter без команды
# Просто ждите приглашения (gdb)

# Вариант 2: Отключить повтор команд
(gdb) set repeat off

# Вариант 3: Всегда давать явную команду
(gdb) continue  # или другую команду





(gdb) break src/backend/access/nbtree/nbtpage.c:3171
Breakpoint 1 at 0x4b1476: file /home/jomikk/issue/18154/ent/build/../src/backend/access/nbtree/nbtpage.c, line 3171.
(gdb)

(gdb) break pg_backend_pid
Breakpoint 5 at 0xb62eea: file /home/jomikk/issue/18154/ent/build/../src/backend/utils/adt/pgstatfuncs.c, line 676.
(gdb) с



(gdb) c
Continuing.

Breakpoint 1, IndexAddBlocks (relation=0x7f9ed8fa4108)
at /home/jomikk/issue/18154/ent/build/../src/backend/access/nbtree/nbtpage.c:3171
3171            if (enable_btree_bulk_extension)
(gdb) print enable_btree_bulk_extension
$1 = true
(gdb) n
3173                    if (!RELATION_IS_LOCAL(relation))
(gdb) print relation
$2 = (Relation) 0x7f9ed8fa4108
(gdb)
$3 = (Relation) 0x7f9ed8fa4108
(gdb) print *relation
$4 = {rd_locator = {spcOid = 1663, dbOid = 5, relNumber = 16395}, rd_smgr = 0x952f218, rd_refcnt = 1, rd_backend = -1,
rd_islocaltemp = false, rd_isnailed = false, rd_isvalid = true, rd_indexvalid = false, rd_statvalid = false, rd_createSubid = 0,
rd_newRelfilelocatorSubid = 0, rd_firstRelfilelocatorSubid = 0, rd_droppedSubid = 0, rd_rel = 0x7f9ed8f9f958,
rd_att = 0x7f9ed8f93558, rd_id = 16395, rd_lockInfo = {lockRelId = {relId = 16395, dbId = 5}}, rd_rules = 0x0, rd_rulescxt = 0x0,
trigdesc = 0x0, rd_rsdesc = 0x0, rd_fkeylist = 0x0, rd_fkeyvalid = false, rd_partkey = 0x0, rd_partkeycxt = 0x0,
rd_partdesc = 0x0, rd_pdcxt = 0x0, rd_partdesc_nodetached = 0x0, rd_pddcxt = 0x0, rd_partdesc_nodetached_xmin = 0,
rd_partcheck = 0x0, rd_partcheckvalid = false, rd_partcheckcxt = 0x0, rd_indexlist = 0x0, rd_pkindex = 0,
rd_ispkdeferrable = false, rd_replidindex = 0, rd_statlist = 0x0, rd_attrsvalid = 0 '\000', rd_keyattr = 0x0, rd_pkattr = 0x0,
rd_idattr = 0x0, rd_hotblockingattr = 0x0, rd_summarizedattr = 0x0, rd_pubdesc = 0x0, rd_options = 0x0, rd_amhandler = 330,
rd_tableam = 0x0, rd_toastcachecxt = 0x0, rd_toastcache = 0x0, rd_index = 0x7f9ed8fa4970, rd_indextuple = 0x7f9ed8fa4928,
rd_indexcxt = 0x9560240, rd_indam = 0x9560360, rd_opfamily = 0x9560470, rd_opcintype = 0x9560488, rd_support = 0x95604a0,
rd_supportinfo = 0x94656a8, rd_indoption = 0x94658d0, rd_indexprs = 0x0, rd_indpred = 0x0, rd_exclops = 0x0, rd_exclprocs = 0x0,
rd_exclstrats = 0x0, rd_indcollation = 0x94658b8, rd_opcoptions = 0x94658e8, rd_amcache = 0x0, rd_fdwroutine = 0x0,
rd_toastoid = 0, pgstat_enabled = true, pgstat_info = 0x9563e28}
(gdb) print *relation.pgstat_info
$5 = {id = 16395, shared = false, trans = 0x0, counts = {numscans = 0, tuples_returned = 0, tuples_fetched = 0,
tuples_inserted = 0, tuples_updated = 0, tuples_deleted = 0, tuples_hot_updated = 0, tuples_newpage_updated = 0,
truncdropped = false, delta_live_tuples = 0, delta_dead_tuples = 0, changed_tuples = 0, blocks_fetched = 2, blocks_hit = 1,
rev_all_visible_pages = 0, rev_all_frozen_pages = 0, vacuum_ext = {total_blks_read = 0, total_blks_hit = 0,
total_blks_dirtied = 0, total_blks_written = 0, blks_fetched = 0, blks_hit = 0, wal_records = 0, wal_fpi = 0, wal_bytes = 0,
blk_read_time = 0, blk_write_time = 0, delay_time = 0, system_time = 0, user_time = 0, total_time = 0, interrupts = 0,
type = PGSTAT_EXTVAC_INVALID, {heap = {pages_scanned = 0, pages_removed = 0, pages_frozen = 0, pages_all_visible = 0,
tuples_deleted = 0, tuples_frozen = 0, dead_tuples = 0, index_vacuum_count = 0}, index = {pages_deleted = 0,
tuples_deleted = 0}}}}, relation = 0x7f9ed8fa4108}
(gdb) print relation->rd_rel
$6 = (Form_pg_class) 0x7f9ed8f9f958
(gdb) print *relation->rd_rel
$7 = {oid = 16395, relname = {data = "idx_test", '\000' <repeats 55 times>}, relnamespace = 2200, reltype = 0, reloftype = 0,
relowner = 10, relam = 403, relfilenode = 16395, reltablespace = 0, relpages = 1, reltuples = 0, relallvisible = 0,
relallfrozen = 0, reltoastrelid = 0, relhasindex = false, relisshared = false, relpersistence = 112 'p', relkind = 105 'i',
relnatts = 1, relchecks = 0, relhasrules = false, relhastriggers = false, relhassubclass = false, relrowsecurity = false,
relforcerowsecurity = false, relispopulated = true, relreplident = 110 'n', relispartition = false, relrewrite = 0,
relfrozenxid = 0, relminmxid = 0}
(gdb) print *relation->rd_rel->relname
❌️ Structure has no component named operator*.
(gdb) print relation->rd_rel->relname
$8 = {data = "idx_test", '\000' <repeats 55 times>}
(gdb) 



```bash
# [18154] Action 1
# ----------------------------------------------------------------------------------------------------------------------
{
  export repo=~/issue/18154/ent;
  export branch=origin/18154-ent-master;
  export patch=${notes}/patch/task/18154-v-test-1.patch

  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  export port=5432;
  
  home=$(pwd);
}

cd ${repo} && (
  tokens=(
    'build/pgpro/src/backend/access/nbtree/nbtpage.c:3191:-gt-one'
    'build/pgpro/src/backend/access/nbtree/nbtpage.c:3193:-eq-one'
  );
  logs=(
    "${log}"
  );
  item=0
  while true; do 
    item=$((item + 1))
    echo "item : ${item}"
    for log in "${logs[@]}"; do
      echo "log : ${log}"
      for token in "${tokens[@]}"; do grep ${token} ${log} | echo "${token} = $(wc -l)"; done   
    done    
    sleep 5
    test -f ~/stop1 && exit 0;
  done    
)
cd ${home}
rm ~/stop1
```

```bash
# [18154] Action 2
{
  export repo=~/issue/18154/ent;
  export branch=origin/18154-ent-master;
  export patch=${notes}/patch/task/18154-v-test-1.patch

  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  export port=5432;
  
  home=$(pwd);
}

cd ${install}  && (
  echo "install : $(pwd)"
  
  ./bin/psql --pset=pager=off \
             -d postgres \
             -c "drop table if exists test cascade;;
                 create table if not exists test(r int);
                 create index idx_test on test using btree (r);"
                 
  echo "Bench ... "
  ./bin/pgbench -n -j$(nproc) -c 100 -T 60 -P 10 -f "${notes}/sql-by-tasks/18154-c-ent-data-1.sql" postgres

)
cd ${home}
```







