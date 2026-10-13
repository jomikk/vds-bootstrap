#!/bin/bash
{
  # -----------------------------------------------------------------------------
  # Function
  # -----------------------------------------------------------------------------
  kill-pg() {
    local port="${1:-5432}"
    local pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
    echo "kill-pg ..."
    [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
  }
  env-pg() {
    export repo="${1:-~}";
    export build=${repo}/build;
    export install=${build}/install;
    export data=${install}/data;

    export log=${data}/postgresql.log;
    export conf=${data}/postgresql.conf;

    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    export home=$(pwd);
    mkdir -p ${repo};
  }
  git-pg() {
    # $1 - Switch branches or commits.
    # $2 - Options of the additional action
    # -------------------------------------------------------
    cd ${repo} && (
      hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
      hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
      echo "repo : $(pwd)"
      (ls -A . 1>/dev/null 2>&1) && (
        test -z "$(ls -A . )" && (
          git clone ${hub1} . || git clone ${hub2} .
        )
      )
      local opts=${2:-'-crf'}
      [[ "${opts}" =~ [cC] ]] && git clean -dfxq
      [[ "${opts}" =~ [rR] ]] && git reset --hard
      [[ "${opts}" =~ [fF] ]] && git fetch --all
      local checkout=${1:-"origin/master"}
      git rev-parse --verify "${checkout}" >/dev/null 2>&1 && (
        git checkout -f "${checkout}"
        git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
        mkdir -p ${build}
      ) || echo "${checkout} is not verify"
    )
    cd ${home}
  }
  patch-pg() {
    local patch="${1:-/tmp/empty.patch}"
    test -d "${repo}" && (
      : >/tmp/empty.patch
      test -f "${patch}" && (
        git -C ${repo} apply --check --allow-empty "${patch}" && (
          git -C ${repo} apply --allow-empty "${patch}" && echo "git apply ${patch}"
        ) || exit 0
      )
    )
  }
  install-pg() {
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-D_GNU_SOURCE -DTRACE_BGFREEZER=1" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
         --enable-debug \
         --enable-cassert \
         --enable-tap-tests \
         --enable-coverage \
         --prefix="${install}" --with-pgport="${port}" \
         --quiet
      echo "install ..."
      make -sj$(nproc) install-world-bin
    )
    cd ${home}
  }
  install-pg-v2(){
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-DTRACE_BGFREEZER=1" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
        --enable-debug \
        --enable-cassert \
        --enable-depend \
        --enable-tap-tests \
        --enable-nls \
        --with-perl \
        --with-icu \
        --with-libxml \
        --with-libxslt \
        --with-gssapi \
        --with-openssl \
        --with-zstd \
        --with-lz4 \
        --with-ldap \
        --with-python \
        --enable-crash-info \
        --enable-pgpro-tune  \
        --enable-injection-points \
        --enable-coverage \
        --enable-dtrace \
        --prefix="${install}" --with-pgport="${port}" \
        --quiet
      echo "install ..."
      make -sj$(nproc) install-world-bin
    )
    cd ${home}
  }
  install-pg-v3(){
    local port=${1:-5432}
    cd ${build} && (
      echo "build : $(pwd), port : ${port}"
      echo "configure ..."
      CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
      CPPFLAGS="-DTRACE_BGFREEZER=1" \
      $(realpath --relative-to=$(pwd) ${repo})/configure \
        --enable-debug \
        --enable-cassert \
        --enable-depend \
        --enable-tap-tests \
        --enable-nls \
        --enable-crash-info \
        --enable-pgpro-tune \
        --enable-coverage \
        --enable-dtrace \
        --prefix="${install}" --with-pgport="${port}" \
        --quiet
      echo "install ..."
      make -sj$(nproc) install-world-bin
    )
    cd ${home}
  }
  init-pg() {
    cd ${install} && ./bin/initdb -D ${data} -k 2> initdb.log
    cd ${home}
  }
  start-pg() {
    cd ${install} && ./bin/pg_ctl start -D ${data} -l ${log}
    cd ${home}
  }
  stop-pg() {
    cd ${install} && ./bin/pg_ctl stop -D ${data} -m immediate
    cd ${home}
  }
  set-conf() {
    input="${1:-"error:off"}"
    IFS=':' read -r guc value <<< ${input}
    echo "Try set guc : ${guc} with value : ${value}"
    if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]]
    then
      echo "${guc} = ${value}" >> ${conf}
    else
      sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}
    fi
  }
  psql-c() {
    cd ${install} && ./bin/psql --pset=pager=off -d postgres -q -c "$1"
    cd ${home}
  }
  psql-f(){
    cd ${install} && ./bin/psql --pset=pager=off -d postgres -q -f "$1"
    cd ${home}
  }

  for func in kill-pg env-pg git-pg patch-pg install-pg install-pg-v2 install-pg-v3 start-pg stop-pg set-conf psql-c psql-f;
  do
    export -f "${func}"
  done

  # -----------------------------------------------------------------------------
  # Build
  # -----------------------------------------------------------------------------
  {
    export test=~/18928-thread-test-v1
  }
  {
    echo "Std ... "
    kill-pg
    env-pg ${test}/std
    git-pg origin/std-14
    install-pg-v2
    init-pg
    start-pg
  }
  {
    echo "Ent 1 ... "
    env-pg ${test}/ent-1
    git-pg origin/18928-ent-19.1
    # git-pg origin/18928-ent-18.7
    # git-pg origin/18928-ent-master

    patch-pg ${test}/18928-v-elog-v1.patch
    install-pg-v2
    init-pg
  }
  # -----------------------------------------------------------------------------
  # Test
  # -----------------------------------------------------------------------------
  {
    begin_time=$(date +'%Y-%m-%d %H:%M:%S')
    token_time=$(date +%s.%6N)

    # Std --------------------------------------------------------------------------------------------------------------
    env-pg ${test}/std

    cd ${install} && (
      gunzip -c ${test}/demo-20250901-3m.sql.gz | ./bin/psql -d postgres
    )
    psql-f ${test}/16750-c-std-data-1.sql
    export fp="$(psql-tAq 'select pg_relation_filepath('\''idx_readings_2025_11_brin'\'');')"
    stop-pg

    echo "fp : ${data}/${fp}"
    test -f ${data}//${fp} && (
      dd if=/dev/urandom of=${data}/${fp} bs=8192 count=1 conv=notrunc && echo 'the file is corrupted'
    ) || echo 'the file is NOT corrupted'

    export std=${install}

    # Ent 1 ------------------------------------------------------------------------------------------------------------
    env-pg ${test}/ent-1

    cd ${install} && (
      echo "pwd : $(pwd)"
      ./bin/pg_upgrade -B ./bin -D ./data  -b ${std}/bin -d ${std}/data
    )
    set-conf-v2 "io_method:io_uring"
    start-pg

    cd ${install}

    for thread in $(seq 20);do
      (
        echo "pwd :: $(pwd)"
        ./bin/psql --pset=pager=off \
                   -d postgres \
                   -f ${test}/16750-c-ent-data-1.sql
        ./bin/psql --pset=pager=off \
                 -d demo \
                 -f ${test}/16750-c-air.sql
      ) &
    done
    wait
    stop-pg

    export tokens=(
      'pgaio_io_set_handle_relation'
      'StartReadBuffer'
      'ResOwnerReleaseBufferConvert'
      'LockBufferForConvert'
      'UnLockBufferAfterConvert'
      'ProcessConvertPage'
      'ProcessConvertPages'
      'VALGRINDERROR'
    )
    log-token-pg

    export ent1=${install}
    # ------------------------------------------------------------------------------------------------------------------
    echo "--- [If you need to stop the test now, press Ctrl+C.] ---"
    sleep 5

    since_time=$(date -d "@${token_time%.*}" +'%Y-%m-%d %H:%M:%S')
    echo "time (begin,since,end) : ${begin_time}, ${since_time}, $(date +'%Y-%m-%d %H:%M:%S')"
    coredumpctl --no-pager --since="${since_time}" --until="now";
  }
  cd ${home}
}

