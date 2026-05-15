#!/bin/bash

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
  export hub='e';
  export repo=~/task/0/ent-master;

  export branch=origin/ent-master;
  export patch=;
  # export patch=${notes}/patch/jmk/v1-itself.patch;
  # export patch=${notes}/patch/task/empty.patch;
  # export patch=~/upload/empty.patch;

  # export contrib=pgpro_stats;
  # export contrib_branch=origin/PGPRO-18625;
  # export contrib_hub='git@git.postgrespro.ru:pgpro-dev/pgpro_stats.git'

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
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && \
    (kill -9 ${pid} && echo "kill pid [${pid}] by socket .s.PGSQL.${port}")

  (ls -A . 1>/dev/null 2>&1) && (
    test -z "$(ls -A . )" && \
      (git clone ${hub1} . || git clone ${hub2} . )
    )

  git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${branch}
  git --no-pager log -n 5 --date=iso --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n"

  (test "${patch}" != '') && (
    git apply --check --allow-empty ${patch} && (
      git apply --allow-empty ${patch} && echo "git apply ${patch}"
    ) || exit 0
  )

  # cd contrib && (
  #   rm -rf ${contrib}
  #   git clone ${contrib_hub} ${contrib}
  #   git -C ${contrib} checkout -f ${contrib_branch}
  #   git -C ${contrib} --no-pager log -n 5 --date=iso --pretty=format:"${tpl_msg}"
  # )
  # cd ..

  mkdir -p ${build}
)

cd ${build} && (
  echo "build : $(pwd)"
  echo "configure ..."
  : '
      -Og -- Отладка с умеренной оптимизацией (рекомендуется для GDB)
      -O0 -- Полное отключение оптимизации (медленнее, но точнее отладка)
  '
  # -------------------------------------------------------------------------------------------------------------------
  # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND" ${repo}/configure \
    --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
    --prefix=${install} --with-pgport=${port} \
    --quiet
  # ----------------------------------------------------------------------------------------------------------------
  # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)
  # CC='gcc -m32' CFLAGS="-m32 -std=gnu17 -ggdb -O0 -Wall" LDFLAGS="-m32" CPPFLAGS="-DUSE_VALGRIND" ${repo}/configure \
  #   --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
  #   --without-readline --without-zlib --without-icu \
  #   --prefix=${install} --with-pgport=${port} \
  #   --quiet

  echo "install ..."
  make -sj$(nproc) install-world-bin
  make -sj$(nproc) -C src/test/modules/injection_points install
  make -sj$(nproc) -C contrib/postgres_fdw install

  # make -sj$(nproc) -C contrib/postgres_fdw check

  mkdir -p ${install}
)

cd ${install} && (
  echo "install : $(pwd)"
  ./bin/initdb -D ${data} -k

  echo 'postgresql.conf ...'
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}
  # Проверка сделанных настроек - postgresql.conf
  sed -n '/^log_min_messages/{=;p}' ${conf}
  sed -n '/^log_min_error_statement/{=;p}' ${conf}

  echo 'pg_hba.conf ...'
  # Так и локальные и удаленные подключения с паролем, если он не задан будет ошибка.
  # sed -i "s/^host\s*all\s*all\s*127.0.0.1\/32.*/host  all  all  0.0.0.0\/0   md5/" ${hba}
  # Добавить строку ПОСЛЕ найденной, не заменяя её
  sed -i "s/^host\s*all\s*all\s*127.0.0.1\/32.*/ a\host  all  all  0.0.0.0\/0   md5" ${hba}
  # Проверка сделанных настроек - pg_hba.conf
  sed -n '/^host\s*all\s*all\s*/{=;p}' ${hba}

  ./bin/pg_ctl start -D ${data} -l ${log}
  ./bin/psql --pset=pager=off \
              -d "postgres" \
              -c "select pg_backend_pid(), version();"
  # Не останавливаем для проведения installcheck
  # ./bin/pg_ctl stop -D ${data}
)

cd ${build} && (
  echo "build : $(pwd)"

  # Примеры тестов для запуска после сборки.
  #  PG_TEST_NOCLEAN=1

  echo "installcheck : contrib/postgres_fdw ... "
  make -sj$(nproc) -C contrib/postgres_fdw installcheck

  # echo "installcheck : src/test/regress ... "
  # make -sj$(nproc) -C src/test/regress installcheck

  # echo "installcheck : src/test/recovery ... "
  # make -sj$(nproc) -C src/test/recovery installcheck

  # Получаем выполнение тестов в несколько потоков, выводы об успехе делают микс.
  # echo "installcheck : src/test/* ... "
  # make -sj$(nproc) -C src/test/ installcheck
  #
  # Получаем выполнение тестов в один поток
  # echo "installcheck : src/test/* ... "
  # make -s -C src/test/ installcheck
)

cd ${install} && (
  echo "install : $(pwd)"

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
  # EXTRA_REGRESS_OPTS='--load-extension=pgpro_stats' - эквивалентно запуску: create extension pgpro_stats;

  echo "installcheck : contrib/pgpro_stats ... "
  make -sj$(nproc) -C contrib/pgpro_stats installcheck

  echo "installcheck : src/test/regress ... "
  make -sj$(nproc) -C src/test/regress installcheck

  echo "installcheck : src/test/recovery ... "
  make -sj$(nproc) -C src/test/recovery installcheck

  grep VALGRINDERROR ${data}/postgresql.log
)

cd ${home}
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
