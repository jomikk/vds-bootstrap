#!/usr/bin/env bash
# Draft

source vds_repo.sh

build(){
  repo --without-checkout || return 1

  local repo="${REPO}"
  local build="${BUILD:-"${repo}/build"}"
  local install="${INSTALL:-"${build}/install"}"

  local port="${PGPORT:-5432}"

  mkdir -p "${build}"
  cd "${build}" \
    || { echo "[Error] Cannot create or enter <build> directory: ${build}" >&2; return 1; }

  echo "build : ${PWD}, configure ..."
  $(realpath --relative-to="${PWD}" "${repo}")/\
configure \
  CFLAGS="-std=gnu17 -ggdb -O0 -Wall -Wno-discarded-qualifiers -Wno-attributes" \
  CPPFLAGS="-DUSE_VALGRIND" \
  --enable-debug \
  --enable-tap-tests \
  --enable-cassert \
  --enable-injection-points \
  --prefix="${install}" \
  --with-pgport="${port}" \
  --quiet

  echo "build : ${PWD}, make ..."
  make -sj$(nproc) world-bin

  BUILD=${build}
  INSTALL=${install}

  echo "[Info] BUILD : ${BUILD}"
  echo "[Info] INSTALL : ${INSTALL}"
}

build_contrib(){
  repo --without-checkout || return 1

  local repo="${REPO}"
  local build="${BUILD}"
  local install="${INSTALL}"

  cd "${build}" \
    || { echo "[Error] Cannot create or enter <build> directory: ${build}" >&2; return 1; }

  echo "build : ${PWD}, make ..."
  make -sj$(nproc) -C contrib/pageinspect
  make -sj$(nproc) -C contrib/postgres_fdw

  make -sj$(nproc) -C src/test/modules/injection_points
  make -sj$(nproc) -C src/test/modules/test_slru

  BUILD=${build}
  INSTALL=${install}

  echo "[Info] BUILD : ${BUILD}"
  echo "[Info] INSTALL : ${INSTALL}"
}

build_here(){

  [[ "${PWD}" != "${HOME}" ]] \
    || { echo "Error: Home directory cannot be used as a build directory ." >&2; return 1; }

  BUILD="${PWD}"

  build "$@" || return 1
}

build_contrib_here(){

  [[ "${PWD}" != "${HOME}" ]] \
    || { echo "Error: Home directory cannot be used as a build directory ." >&2; return 1; }

  BUILD="${PWD}"

  build_contrib "$@" || return 1
}

install_this(){
  echo "[Info] Not implemented yet (work in progress)."
}

