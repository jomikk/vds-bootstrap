#!/bin/bash

# Собираем БД
# ----------------------------------------------------------------------------------------------------------------------
export repo=~/ent-master  up=origin/ent-master  port=5432

mkdir -p ${repo}
cd ${repo} && (

  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "$pid" && "$pid" =~ ^[0-9]+$ ]] && (
    kill -9 $pid \
    && echo "[Kill] <${pid}> by socket .s.PGSQL.${port}"
  ) || echo "[None] <pid> by socket .s.PGSQL.${port}"

  echo "PWD : $(pwd)"
  (ls -A . 1>/dev/null 2>&1) && \
    (test -z "$(ls -A . )" && (git clone https://git.postgrespro.ru/pgpro-dev/postgrespro.git . ))

  # git fetch --all
  git clean -dfxq
  git reset --hard
  git checkout -f ${up} && echo -e "[Ok] git checkout -f ${up}"
  git --no-pager log -n 5 --pretty=format:"%H%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n" --date=iso

  mkdir -p build
  cd build && (
    echo "configure ..."
    # ----------------------------------------------------------------------------------------------------------------
    # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
    CC='/usr/bin/gcc' CFLAGS="-std=gnu17 -O0 -Wall" CPPFLAGS="-DUSE_VALGRIND -Og" ./../configure \
      --enable-debug --enable-tap-tests --enable-cassert --enable-injection-points \
      --prefix=$(pwd)/install --with-pgport=${port} \
      --quiet
    # ----------------------------------------------------------------------------------------------------------------
    # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)
    # CC='/usr/bin/gcc -m32' CFLAGS="-std=gnu17 -m32 -O0 -Wall" LDFLAGS="-m32" ./../configure \
    #   --enable-debug --enable-tap-tests --enable-cassert \
    #   --without-readline --without-zlib --without-icu \
    #   --prefix=$(pwd)/install --with-pgport=${port} \
    #   --quiet

    echo "install ..."
    make -sj$(nproc) install-world-bin
    make -sj$(nproc) -C src/test/modules/injection_points install
    # make -sj$(nproc) -C contrib/partition_key_as_fraction install

    cd install && (
      test -d ./data || ./bin/initdb -D ./data -k

      export log=./data/postgresql.logfile
      export conf=./data/postgresql.conf
      export hba=./data/pg_hba.conf

      echo 'postgresql.conf ...'
      sed -i "s/^#\?listen_addresses = .*$/listen_addresses = '*'/" ${conf}
      sed -i "s/^#\?log_min_messages = .*$/log_min_messages = debug2/" ${conf}
      sed -i "s/^#\?log_min_error_statement = .*$/log_min_error_statement = debug2/" ${conf}
      sed -i "s/^#\?log_min_duration_statement = .*$/log_min_duration_statement = 0/" ${conf}
      sed -i "s/^#\?log_min_duration_sample = .*$/log_min_duration_sample = 0/" ${conf}
      sed -n '/^#\?listen_addresses/{=;p}' ${conf}
      sed -n '/^log_min_messages/{=;p}' ${conf}
      sed -n '/^log_min_error_statement/{=;p}' ${conf}
      sed -n '/^log_min_duration_statement/{=;p}' ${conf}
      sed -n '/^log_min_duration_sample/{=;p}' ${conf}

      echo 'pg_hba.conf ...'

      sed -i "s/^host\s*all\s*all\s*127.0.0.1\/32.*/host  all  all  0.0.0.0\/0   md5/" ${hba}
      sed -n '/^host\s*all\s*all\s*/{=;p}' ${hba}

      ./bin/pg_ctl start -D ./data -l ${log}
      ./bin/psql --pset=pager=off \
                 -d "postgres" \
                 -c "select pg_backend_pid(), version(); create database r2_cred_debt; "
      # Не останавливаем для проведения installcheck
      # ./bin/pg_ctl stop -D ./data
    )
    # cd ..
    # echo "installcheck .. "
    # make -s -C contrib/pgpro_gbtree installcheck PG_TEST_NOCLEAN=1 || echo "-- [TAP ERR] --"
  )
)
cd -
ss -xlp | grep .s.PGSQL.
coredumpctl list | grep $(date +%Y-%m-%d)
