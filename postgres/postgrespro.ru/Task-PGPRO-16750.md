
Старая задача:
> https://jira.postgrespro.ru/browse/PGPRO-16263
> https://jira.postgrespro.ru/browse/PGPRO-16416



```bash
# 
# ---------------------------------------------------------
{
  export hub='e';
  export repo=~/task/16750/ent;
  export branch=origin/16750-ent-18;
  
#  export contrib=pgpro_stats;
#  export contrib_hub='git@git.postgrespro.ru:pgpro-dev/pgpro_stats.git'
#  export contrib_branch=origin/PGPRO-18625;
  
  mkdir -p ${repo};
}

{
  # Редко изменяемые значения.
  export build=${repo}/build;
  export install=${build}/install;
  export data=${install}/data;
  
  export log=${data}/postgresql.log;
  export conf=${data}/postgresql.conf;
  export hba=${data}/pg_hba.conf;
  
  export port=5432;
  
  case ${hub} in
    v) export hub1='git@github.com:postgres/postgres.git'
       export hub2='https://github.com/postgres/postgres.git'
       ;;
    e) export hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
       export hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
       ;;
  esac;
  home=$(pwd);
}

cd ${repo} && (
  echo "repo : $(pwd)"
  
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (
    kill -9 ${pid} && echo "kill pid [${pid}] by socket .s.PGSQL.${port}"
  )
  
  (ls -A . 1>/dev/null 2>&1) && (
    test -z "$(ls -A . )" && ( 
      git clone ${hub1} . || git clone ${hub2} . 
    )
  )
    
  tpl_msg="%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"
  
  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${branch}
  git --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
  
#  cd contrib && (
#    rm -rf ${contrib}
#    git clone ${contrib_hub} ${contrib}
#    git -C ${contrib} checkout -f ${contrib_branch}
#    git -C ${contrib} --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
#  )
#  cd ..
  
  mkdir -p ${build}
)
  
cd ${build} && (
  echo "build : $(pwd)"
  echo "configure ..."
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND" ${repo}/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
    --prefix=${install} --with-pgport=${port} \
    --quiet

  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) -C src/test/modules/injection_points install
  # make -sj$(nproc) -C contrib/${contrib} install

  mkdir -p ${install}
)

cd ${install} && (
  echo "install : $(pwd)"
  
  ./bin/initdb -D ${data} -k
      
  echo 'postgresql.conf ...'
#  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
#  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}
#  # Проверка сделанных настроек - postgresql.conf    
#  sed -n '/^log_min_messages/{=;p}' ${conf}
#  sed -n '/^log_min_error_statement/{=;p}' ${conf}

  echo 'pg_hba.conf ...'
  sed -i "s/^host\s*all\s*all\s*127.0.0.1\/32.*/ a\host  all  all  0.0.0.0\/0   md5" ${hba}
  # Проверка сделанных настроек - pg_hba.conf
  sed -n '/^host\s*all\s*all\s*/{=;p}' ${hba}
  
  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version();"
)

cd ${build} && (
  echo "build : $(pwd)"
  echo "installcheck : src/test/regress ... "
  make -sj$(nproc) -C src/test/regress installcheck
  
  echo "installcheck : src/test/recovery ... "
  make -sj$(nproc) -C src/test/recovery installcheck
)

cd ${install} && (
  # Запуск ПГ под Valgrind
  export SRC=${repo}
  export BIN=${install}/bin
     
  ./bin/pg_ctl restart -D ${data} -l ${log} -p ${repo}/.ci/pg_valgrind
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version();"
)

cd ${build} && (
  # Тесты под Valgrind
  echo "installcheck : src/test/regress ... "
  make -sj$(nproc) -C src/test/regress installcheck
  
  echo "installcheck : src/test/recovery ... "
  make -sj$(nproc) -C src/test/recovery installcheck

  grep VALGRINDERROR ${data}/postgresql.log
)
  
cd ${install} && (
  echo "install : $(pwd)"
  ./bin/pg_ctl stop -D ${data}  
)

cd ${home}
```


