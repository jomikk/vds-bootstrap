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
  export hub='v'
  export repo=~/task/0/vanilla;
  # Вариант, когда директория сборки отделена от директории депозитария.
  export build=${repo}/build;
  # Вариант, когда сборка применима и для применения .ci c Valgrind
  # export build=${repo};

  export install=${build}/install;
  export data=${install}/data;

  export branch=origin/master;

  export patch=${notes}/patch/jmk/v1-itself.patch;
  # export patch=${notes}/patch/task/empty.patch;
  # export patch=~/upload/empty.patch;
  export port=54321;

  export home=$(pwd);
  mkdir -p ${repo};
}

{
  case ${hub} in
    v) export hub1='git@github.com:postgres/postgres.git'
       export hub2='https://github.com/postgres/postgres.git'
       ;;
    e) export hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
       export hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
       ;;
  esac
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
  # Если не задан ssh ключ доступа то по https  -вариант для ВМ
  # (ls -A . 1>/dev/null 2>&1) && \
  #   (test -z "$(ls -A . )" && (git clone https://git.postgrespro.ru/pgpro-dev/postgrespro.git . ))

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
  test -d ${data} || ./bin/initdb -D ${data} -k

  log=${data}/postgresql.log
  conf=${data}/postgresql.conf
  hba=${data}/pg_hba.conf

  echo 'postgresql.conf ...'
  sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug1/" ${conf}
  sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug1/" ${conf}

  sed -n '/^log_min_messages/{=;p}' ${conf}
  sed -n '/^log_min_error_statement/{=;p}' ${conf}

  echo 'pg_hba.conf ...'
  # Так и локальные и удаленные подключения с паролем, если он не задан будет ошибка.
  # sed -i "s/^host\s*all\s*all\s*127.0.0.1\/32.*/host  all  all  0.0.0.0\/0   md5/" ${hba}
  # Добавить строку ПОСЛЕ найденной, не заменяя её
  sed -i "s/^host\s*all\s*all\s*127.0.0.1\/32.*/ a\host  all  all  0.0.0.0\/0   md5" ${hba}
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
