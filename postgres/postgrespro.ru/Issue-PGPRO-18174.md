
## Build



```bash
# 
# ---------------------------------------------------------
{
  export test=on
  
  export repo=~/pgpro;
  export branch=origin/18174-ent-master;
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
  # make -s -C src/test/regress installcheck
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
  export test=on
  
  export repo=~/issue/18174/ent-master;
  export branch=origin/18174-ent-master;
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





