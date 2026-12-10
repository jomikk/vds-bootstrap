#!/usr/bin/env bash
set -euo pipefail

# List of packages for PostgreSQL build, debugging, and development tools
DEV_PACKAGES=(
  # Compilers, build systems & debuggers
  build-essential
  gcc
  gdb
  ccache
  pkg-config
  automake
  autotools-dev
  libtool
  systemd-coredump

  # PostgreSQL core & extension build dependencies
  libreadline-dev
  zlib1g-dev
  flex
  bison
  libxml2-dev
  libxslt-dev
  libssl-dev
  libxml2-utils
  xsltproc
  icu-devtools
  libicu-dev
  liblz4-dev
  libzstd-dev
  libevent-dev
  libunwind-dev
  libldap2-dev
  tcl-dev
  libperl-dev
  python3-dev

  # TAP tests & documentation
  libipc-run-perl
  pandoc

  # CLI & console tools
  git
  vim
  tmux
  mc
  micro
)

echo "[Info] Installing development and PostgreSQL build packages..."
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  -o Dpkg::Progress-Fancy="1" \
  "${DEV_PACKAGES[@]}"

echo "[Info] All development packages installed successfully."


