#!/bin/bash


# v.1 Действие-объект действия : install-pg (инсталировать ПГ)
# v.2 Объект как что-то , какое-то, для чего то : env-pg (Окружение для экземпляра ПГ)

env-git() {
  export repo=$1
  export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
  export gitmsg2="%C(auto)%H [%D]%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"

  mkdir -p ${repo};
}

env-pg() {
  env-git $1

  export build=${repo}/build
  export install=${build}/install
  export data=${install}/data

  export log=${data}/postgresql.log
  export conf=${data}/postgresql.conf

  export biha_repo=${repo}/../biha

  export valgrind=${2:-"${repo}/.ci/pg_valgrind"}

  export home=$(pwd);
}

goto(){
    local dir="${!1:-$1}"
    [[ -d "${dir}" ]] && cd "${dir}" && true || {
        echo -e "Failed goto \U1F4C1 by : ${dir}" >&2
        false
    }
}

commit-number(){
  local n=${1:-0}
  git --no-pager -C ${repo} rev-parse ${branch}~${n}
};

commit-diff(){
  local commit_hash=${1:-$(commit-number)}
  git --no-pager -C "${repo}" show ${commit_hash}
}

git-log(){
  gitlog_count=${1:-5}
  git --no-pager -C "${repo}" log -n ${gitlog_count} --date=iso --pretty=format:"${gitmsg}"
}

git-check() {
  # The function is executed in the current directory.
  # -------------------------------------------------------
  # $1 - Switch branches or commits.
  # $2 - Options of the additional action
  # -------------------------------------------------------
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
  ) || echo "${checkout} is not verify"
}

git-hubs() {
  local opts=${2:-'-pcrf'}
  local r=''
  if [[ "${opts}" =~ [pP] ]]; then
    r="${repo}/$(echo "${hub1}" | sed -E 's#^git@([^:]+):(.*)\.git$#\1/\2#')"
    mkdir -p ${r}
  else
    r=${repo}
  fi
  cd ${r} && git-check ${1:-"origin/master"} ${2:-'-crf'} || ech "ERROR : not exist is ~/repo/${r}"
}

git-pg() {
  # $1 - Switch branches or commits.
  # $2 - Options of the additional action
  # -------------------------------------------------------
  goto repo && (
    hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
    hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
    git-check ${1:-"origin/master"} ${2:-'-crf'}
    git rev-parse --verify "${1:-"origin/master"}" >/dev/null 2>&1 && mkdir -p ${build}
  )
  goto home
}

git-biha() {
  # $1 - Switch branches or commits.
  # $2 - Options of the additional action
  # -------------------------------------------------------
  mkdir -p ${biha_repo};
  goto biha_repo && (
    hub1='git@git.postgrespro.ru:pgpro-dev/biha-utils.git'
    hub2='https://git.postgrespro.ru/pgpro-dev/biha-utils.git'
    git-check ${1:-"origin/master"} ${2:-'-crf'}
  )
  goto home
}

git-vanilla() {
  # $1 - Switch branches or commits.
  # $2 - Options of the additional action
  # -------------------------------------------------------
  goto repo && (
    hub1='git@github.com:postgres/postgres.git'
    hub2='https://github.com/postgres/postgres.git'
    git-check ${1:-"origin/master"} ${2:-'-crf'}
    git rev-parse --verify "${1:-"origin/master"}" >/dev/null 2>&1 && mkdir -p ${build}
  )
  goto home
}

git-unpack() {
  goto repo && (
    [ -d .git/objects/pack ] && (
        tmp=$(mktemp -d /tmp/objects.XXXXXX)
        echo "tmp : ${tmp}"
        mv .git/objects/pack/*.pack ${tmp}
        mv .git/objects/pack/*.idx ${tmp}
        ls -l ${tmp}
        cat ${tmp}/*.pack | git unpack-objects
        du -sh .git/*/
    )
  )
  goto home
}

build-biha(){
  goto biha_repo && (
    GO=/usr/local/bin/go PG_VERSION=$(${install}/bin/postgres --version | cut -d ' ' -f3) make build
  )
  goto home
}


install-biha(){
  goto biha_repo && (
    PG_BIN="${install}/bin" make install
  )
  goto home
}

#git-pg() {
#  # $1 - Switch branches or commits.
#  # $2 - Options of the additional action
#  # -------------------------------------------------------
#  goto repo && (
#    echo "repo : $(pwd)"
#    hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
#    hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
#    (ls -A . 1>/dev/null 2>&1) && (
#      test -z "$(ls -A . )" && (
#        git clone ${hub1} . || git clone ${hub2} .
#      )
#    )
#    local opts=${2:-'-crf'}
#    [[ "${opts}" =~ [cC] ]] && git clean -dfxq
#    [[ "${opts}" =~ [rR] ]] && git reset --hard
#    [[ "${opts}" =~ [fF] ]] && git fetch --all
#    local checkout=${1:-"origin/master"}
#    git rev-parse --verify "${checkout}" >/dev/null 2>&1 && (
#      git checkout -f "${checkout}"
#      git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
#      mkdir -p ${build}
#    ) || echo "${checkout} is not verify"
#  )
#  goto home
#}

git-pg2() {
  # $1 - Switch branches or commits.
  # $2 - Options of the additional action
  # -------------------------------------------------------
  echo "repo : $(pwd)"
  hub1='git@git.postgrespro.ru:pgpro-dev/postgrespro.git'
  hub2='https://git.postgrespro.ru/pgpro-dev/postgrespro.git'
  (ls -A -C ${repo} 1>/dev/null 2>&1) && (
    test -z "$(ls -A -C ${repo} )" && (
      git -C ${repo} clone ${hub1} . || git -C ${repo} clone ${hub2} .
    )
  )
  local opts=${2:-'-crf'}
  [[ "${opts}" =~ [cC] ]] && git -C ${repo} clean -dfxq
  [[ "${opts}" =~ [rR] ]] && git -C ${repo} reset --hard
  [[ "${opts}" =~ [fF] ]] && git -C ${repo} fetch --all
  local checkout=${1:-"origin/master"}
  git -C ${repo} rev-parse --verify "${checkout}" >/dev/null 2>&1 && (
    git -C ${repo} checkout -f "${checkout}"
    git -C ${repo} --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"
    mkdir -p ${build}
  ) || echo "${checkout} is not verify"
}

git-contrib(){
  echo "none git-contrib"
}

git-apply() {
  local patch="${1:-/tmp/empty.patch}"
  : >/tmp/empty.patch
  test -f "${patch}" && (
    git -C ${repo} apply --check --allow-empty "${patch}" && (
      git -C ${repo} apply --allow-empty "${patch}" && echo "git apply ${patch}"
    )
  )
}

git-reset(){
  # 1. Получить актуальное состояние удалённого репозитория
  git -C ${repo} fetch --all --prune

  # 2. Переключиться на master
  git -C ${repo} checkout master

  # 3. Сбросить master до origin/master
  git -C ${repo} reset --hard origin/master

  # 4. Удалить все локальные ветки, которых нет на удалённом сервере
  git -C ${repo} branch | grep -v "master" | xargs git -C ${repo} branch -D

  # 5. Очистить неотслеживаемые файлы
  git -C ${repo} clean -fd

  git -C ${repo} checkout ${branch}
}

patch-pg() {
  local patch="${1:-/tmp/empty.patch}"
  : > /tmp/empty.patch

  if [[ ! -d "${repo}" ]]; then
    echo "Repo dir does not exist: ${repo}" >&2
    return 1
  fi

  if [[ ! -f "${patch}" ]]; then
    echo "Patch does not exist: ${patch}" >&2
    return 1
  fi

  if git -C "${repo}" apply --check --allow-empty "${patch}"; then
    git -C "${repo}" apply --allow-empty "${patch}"
    echo "git apply ${patch}"
  else
    echo "Patch cannot be applied: ${patch}" >&2
    return 1
  fi
}

#patch-pg() {
#  local patch="${1:-/tmp/empty.patch}"
#  test -d "${repo}" && (
#    : >/tmp/empty.patch
#    test -f "${patch}" && (
#      git -C ${repo} apply --check --allow-empty "${patch}" && (
#        git -C ${repo} apply --allow-empty "${patch}" && echo "git apply ${patch}"
#      )
#    )
#  )
#}


# CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes"
# CPPFLAGS="-DUSE_VALGRIND -DTRACE_BGFREEZER=1"
# -Wno-incompatible-pointer-types -Wno-implicit-function-declaration -Wno-int-conversion

install-pg(){
  local port=${1:-5432}
  goto build && (
    echo "build : $(pwd), port : ${port}"
    echo "configure ..."
    CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
    CPPFLAGS="-DUSE_VALGRIND -DTRACE_BGFREEZER=1" \
    $(realpath --relative-to=$(pwd) ${repo})/configure \
      --enable-debug \
      --enable-tap-tests \
      --enable-cassert \
      --enable-injection-points \
      --prefix="${install}" --with-pgport="${port}" \
      --quiet
    echo "install ..."
    make -sj$(nproc) install-world-bin
    make -sj$(nproc) -C contrib/pageinspect install
    make -sj$(nproc) -C src/test/modules/injection_points install
    make -sj$(nproc) -C src/test/modules/test_slru install
    make -sj$(nproc) -C contrib/postgres_fdw
    make -sj$(nproc) -C contrib/pgpro_gbtree
  )
  goto home
}

install-clang-pg(){
  local port=${1:-5432}
  local cc="${CC:-clang}"
  local cxx="${CXX:-clang++}"
  local ldflags="${LDFLAGS:--fuse-ld=lld}"

  goto build && (
    echo "build : $(pwd), port : ${port}, compiler : ${cc}"
    echo "configure ..."
    CC="${cc}" \
    CXX="${cxx}" \
    LDFLAGS="${ldflags}" \
    CFLAGS="-std=gnu17 -g3 -O0 -Wall -Wno-incompatible-pointer-types-discards-qualifiers -Wno-attributes" \
    CPPFLAGS="-DUSE_VALGRIND -DTRACE_BGFREEZER=1" \
    "$(realpath --relative-to="$(pwd)" "${repo}")/configure" \
      --enable-debug \
      --enable-tap-tests \
      --enable-cassert \
      --enable-injection-points \
      --prefix="${install}" --with-pgport="${port}" \
      --quiet
    echo "install ..."
    make -sj"$(nproc)" install-world-bin
    make -sj"$(nproc)" -C contrib/pageinspect install
    make -sj"$(nproc)" -C src/test/modules/injection_points install
    make -sj"$(nproc)" -C src/test/modules/test_slru install
    make -sj"$(nproc)" -C contrib/postgres_fdw install
  )
  goto home
}



install-ofi-pg() {
  local port=${1:-5432}
  local rc=0

  if [[ -z "${LIBFABRIC_PREFIX:-}" ]]; then
    echo "Error: LIBFABRIC_PREFIX is not set. Run build-libfabric first." >&2
    return 1
  fi

  echo "LIBFABRIC_PREFIX : ${LIBFABRIC_PREFIX}"

  goto build || return 1

  {
    echo "build : $(pwd), port : ${port}"
    echo "configure ..."
    CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes ${CFLAGS:-}" \
    CPPFLAGS="-DTRACE_BGFREEZER=1 ${CPPFLAGS:-}" \
    LDFLAGS="${LDFLAGS:-}" \
    "$(realpath --relative-to="$(pwd)" "${repo}")/configure" \
      --enable-debug \
      --enable-tap-tests \
      --enable-cassert \
      --enable-injection-points \
      --enable-ofi-replication \
      --with-includes="${LIBFABRIC_PREFIX}/include" \
      --with-libraries="${LIBFABRIC_PREFIX}/lib" \
      --prefix="${install}" \
      --with-pgport="${port}" \
      --quiet && \
    {
      echo "install ..."
      make -sj"$(nproc)" install-world-bin && \
      make -sj"$(nproc)" -C contrib/pageinspect install && \
      make -sj"$(nproc)" -C src/test/modules/injection_points install && \
      make -sj"$(nproc)" -C src/test/modules/test_slru install && \
      make -sj"$(nproc)" -C contrib/postgres_fdw
    }
  } || rc=$?

  goto home || true
  return "${rc}"
}




install-asan-pg(){
  local port=${1:-5432}
  goto build && (
    echo "build : $(pwd), port : ${port}"
    echo "configure ..."
    CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
    CPPFLAGS="-Og -fsanitize=address -fsanitize=undefined -fno-sanitize-recover=all -fno-sanitize=nonnull-attribute -fstack-protector" \
    LDFLAGS="-fsanitize=address -fsanitize=undefined -static-libasan" \
    $(realpath --relative-to=$(pwd) ${repo})/configure \
      --enable-debug \
      --enable-tap-tests \
      --enable-cassert \
      --enable-injection-points \
      --prefix="${install}" --with-pgport="${port}" \
      --quiet
    echo "install ..."
    make -sj$(nproc) install-world-bin
    make -sj$(nproc) -C contrib/pageinspect install
    make -sj$(nproc) -C src/test/modules/injection_points install
    # make -sj$(nproc) -C contrib/test_decoding install
    # make -sj$(nproc) -C src/test/modules/test_slru install
    # make -sj$(nproc) -C src/test/modules/test_atomic_group install
    # make -sj$(nproc) -C contrib/postgres_fdw
    # make -sj$(nproc) -C contrib/pg_stat_statements
    # make -sj$(nproc) -C src/test/modules/pgpro_stat_statements
  )
  goto home
}

install-pg-v2(){
  local port=${1:-5432}
  goto build && (
    echo "build : $(pwd), port : ${port}"
    echo "configure ..."
    CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
    CPPFLAGS="-DUSE_VALGRIND -DTRACE_BGFREEZER=1" \
    $(realpath --relative-to=$(pwd) ${repo})/configure \
      --enable-debug \
      --enable-cassert \
      --enable-depend \
      --enable-tap-tests \
      --enable-nls \
      --with-liburing \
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
    make -sj$(nproc) -C src/test/modules/injection_points install
  )
  goto home
}

install-pg-ci(){
  local port=${1:-5432}
  goto build && (
    echo "build : $(pwd), port : ${port}"
    echo "configure ..."
    # ----------------------------------------------------------------------------------------------------------------
    # ELF 64-bit LSB executable, x86-64, version 1 (SYSV)
    # -Wno-discarded-qualifiers
    # gcc-13 : CC="/usr/local/bin/gcc" \
    CC="/usr/local/bin/gcc" \
    CFLAGS="-std=gnu17 -Og -fno-omit-frame-pointer -ggdb3" \
    CPPFLAGS=" -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=3" \
    $(realpath --relative-to=$(pwd) ${repo})/configure \
      --enable-svt5 --enable-injection-points --enable-nls --with-gssapi --with-icu --with-ldap --with-libxml --with-libxslt --with-lz4 --with-perl --with-python --with-ssl=openssl --with-tcl --with-zstd --enable-crash-info --enable-cassert --enable-debug --enable-tap-tests --enable-pgpro-tune \
      --prefix="${install}" --with-pgport="${port}" \
      --quiet
    echo "install ..."
    make -sj$(nproc) install-world-bin
    make -sj$(nproc) -C src/test/modules/injection_points install
  )
  goto home
}

install-pg2-template(){
  local port=${1:-5432}
  goto build && (
    echo "build : $(pwd), port : ${port}"
    echo "configure ..."
    CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes -fPIC -pie -fno-omit-frame-pointer -g -fstack-protector-strong -Wformat -Werror=format-security" \
    CPPFLAGS="-D_GNU_SOURCE  -DTRACE_BGFREEZER=1 -Wdate-time -D_FORTIFY_SOURCE=2" \
    LDFLAGS="-Wl,--as-needed -Wl,-rpath,--enable-new-dtags -Wl,-z,relro -Wl,-z,now" \
    LIBS="-lzstd -llz4 -lxslt -lxml2 -lpam -lssl -lcrypto -lgssapi_krb5 -lz -lreadline -lm -lnuma" \
    $(realpath --relative-to=$(pwd) ${repo})/configure \
      --prefix="${install}" \
      --with-pgport="${port}" \
      --enable-nls \
      --enable-integer-datetimes \
      --enable-thread-safety \
      --enable-tap-tests \
      --enable-debug \
      --enable-cassert \
      --with-uuid=e2fs \
      --with-gnu-ld \
      --with-system-tzdata=/usr/share/zoneinfo \
      --without-selinux \
      --with-readline \
      --with-icu \
      --enable-pgpro-tune \
      --with-libnuma \
      --with-libcurl \
      --with-zstd \
      --with-lz4 \
      --with-llvm \
      --with-systemd \
      --enable-crash-info \
      --with-tcl \
      --with-perl \
      --with-python \
      --with-pam \
      --with-openssl \
      --with-libxml \
      --with-libxslt \
      --with-gssapi \
      --with-ldap \
      PYTHON=/usr/bin/python3 \
      --quiet
    echo "install ..."
    make -sj$(nproc) install-world-bin
  )
  goto home
}

install-contrib(){
  local contrib=${1:-''}
  goto build && (
    echo "install ..."
    make -sj$(nproc) -C contrib/${contrib} install
  )
  goto home
}

install-old(){
  # ver 9.6.8
  local port=${1:-5432}
  goto build && (
    echo "build : $(pwd), port : ${port}"
    echo "configure ..."
    CFLAGS="-std=gnu17 -ggdb -O0 -Wall \
            -Wno-error=implicit-function-declaration \
            -Wno-error=implicit-int \
            -Wno-discarded-qualifiers \
            -Wno-attributes \
            -Wno-format-truncation \
            -Wno-stringop-truncation \
            -Wno-unused-but-set-variable \
            -Wno-maybe-uninitialized \
            -Wno-unused-variable \
            -Wno-unused-function \
            -Wno-dangling-pointer \
            -Wno-array-parameter \
            -Wno-format-overflow \
            -Wno-format-truncation" \
    $(realpath --relative-to=$(pwd) ${repo})/configure \
      --enable-debug --enable-tap-tests --enable-cassert \
      --prefix="${install}" --with-pgport="${port}" \
      --quiet
    echo "install ..."
    # В старых версиях (на ent-9.6.8, для pgpro-upgrade), что то требует сначала all и только потом install
    make -sj$(nproc)
    make -sj$(nproc) install
  )
  goto home
}

install-m32(){
  local port=${1:-5432}
  goto build && (
    echo "build : $(pwd), port : ${port}"
    echo "configure ..."
    # ELF 32-bit LSB executable, Intel i386, version 1 (SYSV)
    CFLAGS="-std=gnu17 -m32 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
    LDFLAGS="-m32 -D_FILE_OFFSET_BITS=32" \
    $(realpath --relative-to=$(pwd) ${repo})/configure \
      --enable-debug --enable-tap-tests --enable-cassert \
      --without-readline --without-zlib --without-icu \
      --prefix="${install}" --with-pgport="${port}" \
      --quiet
    echo "install ..."
    make -sj$(nproc) install-world-bin
    file ${install}/bin/initdb
  )
  goto home
}

install-valgrind(){
  local port=${1:-5432}
  goto build && (
    echo "build : $(pwd), port : ${port}";echo $(realpath --relative-to=$(pwd) ${repo})
    echo "configure ..."
    CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes " \
    CPPFLAGS="-DUSE_VALGRIND -DTRACE_BGFREEZER=1" \
    $(realpath --relative-to=$(pwd) ${repo})/configure \
      --enable-debug --enable-tap-tests --enable-cassert \
      --prefix="${install}" --with-pgport="${port}" \
      --quiet
    echo "install ..."
    make -sj$(nproc) install-world-bin
  )
  goto home
}

ensure-libfabric-deps() {
  local required_pkgs=(
    autoconf
    automake
    libtool
    pkgconf-pkg-config
    hwloc-devel
    rdma-core-devel
    numactl-devel
  )
  local missing_pkgs=()

  for pkg in "${required_pkgs[@]}"; do
    if ! rpm -q "${pkg}" >/dev/null 2>&1; then
      missing_pkgs+=("${pkg}")
    fi
  done

  if [[ ${#missing_pkgs[@]} -gt 0 ]]; then
    echo "Installing missing packages: ${missing_pkgs[*]}..."
    sudo dnf install -y -q "${missing_pkgs[@]}" || {
      echo "Error: Failed to install required packages: ${missing_pkgs[*]}" >&2
      return 1
    }
  fi
}

build-libfabric() {
  # rpm -q autoconf automake libtool hwloc-devel rdma-core-devel numactl-devel
  # sudo dnf install -y autoconf automake libtool pkgconf-pkg-config hwloc-devel rdma-core-devel numactl-devel
  local branch="v2.6.x"
  local prefix=""
  local force=false

  while [[ $# -gt 0 ]]; do
    case "$1" in
      -b|--branch)   branch="$2"; shift 2 ;;
      --branch=*)    branch="${1#*=}"; shift ;;
      -p|--prefix)   prefix="$2"; shift 2 ;;
      --prefix=*)    prefix="${1#*=}"; shift ;;
      -f|--force)    force=true; shift ;;
      -h|--help)
        echo "Usage: build-libfabric [-b|--branch <branch>] [-p|--prefix <dir>] [-f|--force]"
        return 0
        ;;
      *)
        echo "Error: Unexpected argument '$1'" >&2
        return 1
        ;;
    esac
  done

  # If prefix is not explicitly passed, derive it from the branch name (e.g. ~/.local/libfabric-v2.6.x)
  if [[ -z "${prefix}" ]]; then
    prefix="${HOME}/.local/libfabric-${branch}"
  fi

  if [[ "${force}" == false && -f "${prefix}/include/rdma/fabric.h" ]]; then
    echo "Using existing libfabric installation at ${prefix}"
  else
    local src_dir="/tmp/libfabric-src-$$"
    rm -rf "${src_dir}" "${prefix}"

    echo "Cloning libfabric (branch: ${branch})..."
    if ! git clone --depth 1 -b "${branch}" "git@git.postgrespro.ru:pgpro-dev/libfabric.git" "${src_dir}" 2>/dev/null \
      && ! git clone --depth 1 -b "${branch}" "https://git.postgrespro.ru/pgpro-dev/libfabric.git" "${src_dir}"; then
      echo "Error: Failed to clone libfabric repository" >&2
      rm -rf "${src_dir}"
      return 1
    fi

    echo "Building and installing libfabric into ${prefix}..."
    (
      cd "${src_dir}" || exit 1
      ./autogen.sh || { echo "Error: autogen.sh failed (check autoconf/automake/libtool)" >&2; exit 1; }
      echo "configure ..."
      ./configure \
        --prefix="${prefix}" \
        --enable-only \
        --enable-sm2=no \
        --enable-psm3=yes \
        --enable-psm3-hwloc \
        --enable-tcp=yes \
        --enable-verbs=yes \
        --enable-udp=yes \
        --enable-rxm=yes \
        --enable-rxd=yes \
        --enable-shm=yes \
        --with-dlopen=no \
        --quiet || { echo "Error: configure libfabric failed" >&2; exit 1; }
      echo "install ..."
      make -sj"$(nproc)" && make -sj"$(nproc)" install \
        || { echo "Error: make/install libfabric failed" >&2; exit 1; }
      echo "Check : fi_info -p tcp, fi_info -p psm3, ... "
    )
    local build_rc=$?
    rm -rf "${src_dir}"

    if [[ "${build_rc}" -ne 0 ]]; then
      return "${build_rc}"
    fi
    echo "libfabric successfully installed to ${prefix}"
  fi

  # Export paths for subsequent PostgreSQL configure/build steps
  export LIBFABRIC_PREFIX="${prefix}"
  export PKG_CONFIG_PATH="${prefix}/lib/pkgconfig:${PKG_CONFIG_PATH:-}"
  export LD_LIBRARY_PATH="${prefix}/lib:${LD_LIBRARY_PATH:-}"
  export CPPFLAGS="-I${prefix}/include ${CPPFLAGS:-}"
  export CFLAGS="-I${prefix}/include ${CFLAGS:-}"
  export LDFLAGS="-L${prefix}/lib -Wl,-rpath,${prefix}/lib ${LDFLAGS:-}"
}


init-pg(){
  goto install && ./bin/initdb -D ${data} -k 2> initdb.log
  goto home
}

init-pg-v2(){
  goto install && ./bin/initdb -D ${data} -k --no-locale 2> initdb.log
  goto home
}

start-pg(){
  goto install && ./bin/pg_ctl start -D ${data} -l ${log}
  goto home
#  pg_ctl_pid=$!;
#  wait $pg_ctl_pid;
#  echo "return: $?";
#  echo "pg_ctl, postmaster: $pg_ctl_pid"
}

restart-pg(){
  goto install && ./bin/pg_ctl restart -D ${data} -l ${log}
  goto home
#  pg_ctl_pid=$!;
#  wait $pg_ctl_pid;
#  echo "return: $?";
#  echo "pg_ctl, postmaster: $pg_ctl_pid"
}

valgrind(){
  exec valgrind \
  --error-limit=no \
  --error-markers=VALGRINDERROR-BEGIN,VALGRINDERROR-END \
  --gen-suppressions=all \
  --leak-check=no \
  --num-callers=50 \
  --quiet \
  --read-var-info=yes \
  --suppressions="${repo}/src/tools/valgrind.supp" \
  --trace-children=yes \
  --track-origins=yes \
  ${repo}/postgres "$@"
}

restart-valgrind(){
  export SRC=${repo}
  export BIN=${install}/bin
  goto install && ./bin/pg_ctl restart -D ${data} -l ${log} -p valgrind
  goto home
}

start-valgrind(){
  export SRC=${repo}
  export BIN=${install}/bin
  goto install && ./bin/pg_ctl start -D ${data} -l ${log} -p ${valgrind}
  # goto install && ./bin/pg_ctl start -D ${data} -l ${log} -p valgrind
  goto home
}

stop-pg(){
  goto install && ./bin/pg_ctl stop -D ${data}
  goto home
}

stop-pg-v2(){
  goto install && ./bin/pg_ctl stop -D ${data} -m immediate || true
  goto home
}

#psql-c(){
#  export sql="${1:-"select 1;"}"
#  goto install && ./bin/psql --pset=pager=off -d postgres -q -c "${sql}"
#  goto home
#}

psql-c() {
  local sql="${1:-"select 1;"}"
  local rc=0

  goto install || return 1
  ./bin/psql --pset=pager=off -v ON_ERROR_STOP=1 -d postgres -q -c "${sql}" || rc=$?
  goto home || true

  return "${rc}"
}

psql-biha-c(){
  export sql="${1:-"select 1;"}"
  goto install && ./bin/psql --pset=pager=off -d biha_db -q -c "${sql}"
  goto home
}

psql-pgbench-c(){
  export sql="${1:-"select 1;"}"
  goto install && ./bin/psql --pset=pager=off -d pgbench -q -c "${sql}"
  goto home
}

psql-tAq(){
  export port="${1:-"select 1;"}"
  goto install && ./bin/psql --pset=pager=off -d postgres -t -A -q -c "$1"
  goto home
}

psql-f(){
  export port="${1:-""}"
  goto install && ./bin/psql --pset=pager=off -d postgres -q -f $1
  goto home
}

psql-f-tAq(){
  export port="${1:-""}"
  goto install && ./bin/psql --pset=pager=off -d postgres -t -A -q -f $1
  goto home
}

psql-h(){
  # for heredoc
  export port="${1:-"select 1;"}"
  goto install && ./bin/psql --pset=pager=off -d postgres -q
  goto home
}

kill-pg() {
  export port="${1:-5432}"
  pid=$(ss -xlp | grep .s.PGSQL.${port} | sed -n 's/.*pid=\([0-9]*\).*/\1/p')
  [[ -n "${pid}" && "${pid}" =~ ^[0-9]+$ ]] && (kill -9 ${pid} && echo "Kill -9 ${pid}")
}

port-pg(){
  ss -xlp | grep .s.PGSQL.${port}
}

get-guc() {
  input="${1:-"none:none:off"}"
  IFS=':' read -r context guc value <<< ${input}
  stmt="
      select 'current_setting' as method,
             '${guc}' as name,
             current_setting('${guc}') as value;
      select 'pg_file_settings' as method,
              name,
              setting as value,
              applied,
              error
        from pg_file_settings
       where name = '${guc}';
       "
  echo "Get guc (by ${conf})"
  sed -n "/^#\?${guc}/{=;p}" ${conf}
  echo "stmt :"
  goto install && ./bin/psql --pset=pager=off -d postgres -c "${stmt}"
}

get-guc2() {
  guc="${1:-"none"}"
  stmt="
      select 'current_setting' as method,
             '${guc}' as name,
             current_setting('${guc}') as value;
      select *
        from pg_settings
       where name = '${guc}';
       "
  echo "Get guc (by ${conf})"
  sed -n "/^#\?${guc}/{=;p}" ${conf}
  echo "stmt :"
  goto install && ./bin/psql --pset=pager=off -d postgres -x -c "${stmt}"
}

set-guc() {
  input="${1:-"error:error:off"}"
  action="${2:-0}"
  IFS=':' read -r context guc value <<< ${input}
  echo "Try set guc : ${guc} with value : ${value}"
  if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]]
  then
    echo "${guc} = ${value}" >> ${conf}
  else
    sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}
  fi
  [[ ${action} > 0 ]] && (
                           ${install}/bin/pg_ctl restart -D ${data} -l ${log} &
                           pg_ctl_pid=$!;
                           while [ true ]; do
                             pg_pid=$(ps --ppid $pg_ctl_pid -o pid=);
                             [[ -n "$pg_pid" ]] && break
                           done;
                           wait $pg_ctl_pid;
                           echo "return: $?";
                           echo "pg_ctl, postmaster: $pg_ctl_pid, $pg_pid"
                         ) || echo "The value set without restart PG."
  [[ ${action} > 1 ]] && get-guc ${input}
}

set-conf() {
  input="${1:-"error:off"}"
  action="${2:-0}"
  IFS=':' read -r guc value <<< ${input}
  echo "Try set guc : ${guc} with value : ${value}"
  if [[ "$(sed -n "/^#\?${guc}/{=;p}" ${conf})" == "" ]]
  then
    echo "${guc} = ${value}" >> ${conf}
  else
    sed -i "s/^#\?${guc} = .*$/${guc} = ${value}/" ${conf}
  fi
  [[ ${action} > 0 ]] && (
                           ${install}/bin/pg_ctl restart -D ${data} -l ${log} &
                           pg_ctl_pid=$!;
                           while [ true ]; do
                             pg_pid=$(ps --ppid $pg_ctl_pid -o pid=);
                             [[ -n "$pg_pid" ]] && break
                           done;
                           wait $pg_ctl_pid;
                           echo "return: $?";
                           echo "pg_ctl, postmaster: $pg_ctl_pid, $pg_pid"
                         ) || echo "The value set without restart PG."
  [[ ${action} > 1 ]] && get-guc ${input}
}

set-conf-v2() {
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

log-pg(){
  tokens=(
    'background freezer'
    'background freezer, BgFreezerMain'
    'background freezer, skip'
    'background freezer, send'
    '_bf_cleanupPage reloid'
    '_bf_cleanupPage(finish)'
    '_bf_processCollectionsOfRelations'
    'background freezer, process page'
    '_bf_fill_cutoffs: update_multi_xact = '
    '_bf_fill_cutoffs: update_multi_xact = 0'
    '_bf_fill_cutoffs: update_multi_xact = 1'
    'VALGRINDERROR'
  );

  logs=(
    ${log}
  );

  for log_item in "${logs[@]}"; do
    echo "log : ${log_item}"
    for token in "${tokens[@]}"; do grep "${token}" ${log_item} | echo "${token} = $(wc -l)"; done
  done
}

log-token-pg(){
  logs=(
    ${log}
  );

  for log_item in "${logs[@]}"; do
    echo "log : ${log_item}"
    for token in "${tokens[@]}"; do grep "${token}" ${log_item} | echo "${token} = $(wc -l)"; done
  done
}

count-VALGRINDERROR(){
  grep 'VALGRINDERROR' "${log}" | wc -l
}

git-bisect(){
  local l=${1:-''}
  local n=${2:-0}
  local commit_hash=$(sed -n "${n}p" ${l})
  git-pg ${commit_hash} -cr
  install-valgrind
  init-pg
  start-pg
  restart-valgrind
  psql-c "select * from pg_config;"
  stop-pg
  echo "============================================================="
  if [[ $(grep 'VALGRINDERROR' ${log} | wc -l) -eq 0 ]] then
    echo "good"
    true   # good
  else
    echo "bad"
    false  # bad
  fi
}

# ----------------------------------------------------------------------------------------------------------------------
# Issue - 21800 ========================================================================================================
# ---------------------------------------------------------------------------
# test: torn copy of pg_control in base backups
# ("Avoid torn copy of the control file in base backups")
# ---------------------------------------------------------------------------

env-21800() {
  export backup=${build}/backup
  export restored=${build}/restored
  export restored_data=${restored}/data
  export restored_log=${restored}/postgresql.log
  export restored_conf=${restored}/data/postgresql.conf
  export port_restored=55433
}

chk_pid=""

stat-pg_control(){
  # $1 - data dir (default: ${data})
  local d="${1:-${data}}"
  [[ -f "${d}/global/pg_control" ]] || { echo "no pg_control in ${d}" >&2; return 1; }
  stat -c '%s %n' "${d}/global/pg_control"
}

controldata-pg(){
  # $1 - data dir (default: ${data})
  local d="${1:-${data}}"
  "${install}/bin/pg_controldata" "${d}"
}

basebackup-pg(){
  # $1 - dest dir (default: ${backup})
  # $2 - primary data dir (default: ${data})
  local dst="${1:-${backup}}"
  local src_data="${2:-${data}}"
  local port=${port:-5432}
  echo "port : ${port}"
  rm -rf "${dst}"
  mkdir -p "${dst}"
  echo "pg_basebackup -> ${dst}"
  "${install}/bin/pg_basebackup" -D "${dst}" -p "${port}" \
      -X stream -c fast -w \
      > "${build}/basebackup.log" 2>&1 \
    || { echo "pg_basebackup failed, see ${build}/basebackup.log" >&2; cat "${build}/basebackup.log" >&2; return 1; }
  echo "pg_basebackup done"
}

chk-loop-pg(){
  # start background CHECKPOINT loop against running primary
  # $1 - port (default: ${port:-5432})
  local port=${1:-${port:-5432}}
  echo "starting background CHECKPOINT loop (port=${port})"
  (
    while :; do
      "${install}/bin/psql" -p "${port}" \
         -d postgres -Atq -c 'CHECKPOINT;' >/dev/null 2>&1 || true
      sleep 0.05
    done
  ) &
  chk_pid=$!
  echo "chk_pid=${chk_pid}"
}

chk-stop-pg(){
  if [[ -n "${chk_pid}" ]]; then
    kill "${chk_pid}" 2>/dev/null || true
    wait "${chk_pid}" 2>/dev/null || true
    echo "background CHECKPOINT loop stopped (pid=${chk_pid})"
    chk_pid=""
  fi
}

restore-pg(){
  # restore ${backup} -> ${restored}, make it a standalone cluster on port_restored
  [[ -d "${backup}" ]] || { echo "no backup in ${backup}" >&2; return 1; }
  rm -rf "${restored}"
  mkdir -p "${restored}"
  cp -a "${backup}" "${restored_data}"
  chmod 700 "${restored_data}"

  cat >> "${restored_conf}" <<EOF

# --- test_pgcontrol_torn ---
port = ${port_restored}
unix_socket_directories = '$(dirname "${restored_data}")'
listen_addresses = ''
EOF

  # we want a standalone cluster (to validate pg_control), not a standby
  rm -f "${restored_data}/standby.signal"
  echo "restored -> ${restored_data} (port=${port_restored})"
}

start-pg-restored(){
  goto install && ./bin/pg_ctl -D "${restored_data}" -l "${restored_log}" -w start
  goto home
}

stop-pg-restored(){
  goto install && ./bin/pg_ctl -D "${restored_data}" -m immediate stop || true
  goto home
}

psql-restored-c(){
  local sql="${1:-"select 1;"}"
  goto install && ./bin/psql -h "$(dirname "${restored_data}")" -p "${port_restored}" \
       -d postgres --pset=pager=off -q -c "${sql}"
  goto home
}

psql-restored-tAq(){
  local sql="${1:-"select 1;"}"
  goto install && ./bin/psql -h "$(dirname "${restored_data}")" -p "${port_restored}" \
       -d postgres --pset=pager=off -t -A -q -c "${sql}"
  goto home
}
# ----------------------------------------------------------------------------------------------------------------------


