#!/usr/bin/env bash
set -euo pipefail

# List of packages for PostgreSQL build, debugging, and development tools
DEV_PACKAGES=(
  # Compilers, linkers, build systems & caching (GCC + Clang/LLVM)
  build-essential
  gcc
  clang
  lld
  llvm
  llvm-dev
  # Runtime libraries for ASan / UBSan / MSan / Profile (required for PostgreSQL sanitizer builds)
  libclang-rt-dev
  ccache
  pkg-config
  meson
  ninja-build
  autoconf
  automake
  autotools-dev
  libtool

  # Debugging, crash dumps & profiling
  gdb
  valgrind
  libc6-dbg
  systemd-coredump
  libunwind-dev
  strace

  # Code analysis, LSP & compilation database
  clangd
  clang-tidy
  clang-format
  bear

  # PostgreSQL core required dependencies
  bison
  flex
  libreadline-dev
  zlib1g-dev
  libicu-dev
  icu-devtools

  # PostgreSQL optional features
  libssl-dev
  libxml2-dev
  libxslt-dev
  liblz4-dev
  libzstd-dev
  liburing-dev
  libcurl4-openssl-dev
  libldap2-dev
  libkrb5-dev
  libpam0g-dev
  libevent-dev
  uuid-dev

  # Procedural languages
  libperl-dev
  python3-dev
  tcl-dev

  # TAP tests & documentation build
  libipc-run-perl
  libxml2-utils
  xsltproc
  docbook-xml
  docbook-xsl
  pandoc

  # Version control, editors & terminal utilities
  git
  vim-gtk3
  xclip
  nodejs
  npm
  tmux
  mc
  micro
  htop
  curl
  unzip
  tree
)

echo "[Info] Installing development and PostgreSQL build packages..."
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  -o Dpkg::Progress-Fancy="1" \
  "${DEV_PACKAGES[@]}"

echo "[Info] All development packages installed successfully."

#Vim
echo "[Info] Installing Vim with clipboard support..."
DEV_PACKAGES=(
  vim-gtk3
  xclip
)

sudo DEBIAN_FRONTEND=noninteractive apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  -o Dpkg::Progress-Fancy="1" \
  "${DEV_PACKAGES[@]}"

[[ -f "${HOME}/.vimrc" ]] && cp "${HOME}/.vimrc" "${HOME}/.vimrc.bak.$(date +%s)"

echo "[Info] Writing ~/.vimrc..."
cat <<'EOF' > "${HOME}/.vimrc"
set encoding=utf-8

set number
set relativenumber

set ignorecase
set smartcase
set hlsearch
set incsearch

set wildmenu
set wildmode=longest,list

set clipboard=unnamedplus

colorscheme habamax

set colorcolumn=120

syntax on

map <S-Down> <C-E>
map <S-Up> <C-Y>
EOF

echo "[Info] Basic Vim setup completed!"

#Tmux
echo "[Info] Writing ~/.tmux.conf..."
cat <<'EOF' > "${HOME}/.tmux.conf"
cat > ~/.tmux.conf << EOF
set -g history-limit 5000000  # Number of history lines to keep
set -g mouse on               # Enable mouse for scrolling
EOF

echo "[Info] Basic Tmux setup completed!"

