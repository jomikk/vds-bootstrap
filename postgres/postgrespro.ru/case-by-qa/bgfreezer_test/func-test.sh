
# -----------------------------------------------------------------------------
# Function
# -----------------------------------------------------------------------------
kill-pg() {
  local port="${1:-5432}"
  local pid
  echo "kill-pg ..."
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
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
install-pg(){
  local port=${1:-5432}
  cd ${build} && (
    echo "build : $(pwd), port : ${port}"
    echo "configure ..."
    CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
    CPPFLAGS="-D_GNU_SOURCE" \
    $(realpath --relative-to=$(pwd) ${repo})/configure \
       --prefix="${install}" \
       --with-pgport="${port}" \
       --enable-debug \
       --enable-cassert \
       --enable-tap-tests \
       --enable-pgpro-tune \
       --quiet
    echo "install ..."
    make -sj$(nproc) install-world-bin
  )
  cd ${home}
}
init-pg(){
  cd ${install} && ./bin/initdb -D ${data} -k 2> initdb.log
  cd ${home}
}
start-pg(){
  cd ${install}  && ./bin/pg_ctl start -D ${data} -l ${log}
  cd ${home}
}
psql-c(){
  cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -X -q -c "$2"
  cd ${home}
}
psql-tAq(){
  cd ${install} && ./bin/psql --pset=pager=off -p $1 -d postgres -t -A -q -c "$2"
  cd ${home}
}

# # Экспортировать, когда в консоле
# for func in kill-pg env-pg git-pg install-pg start-pg psql-c psql-tAq; do
#   export -f "${func}"
# done
