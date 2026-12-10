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

# Vin
echo "[Info] Installing Vim with clipboard support, Node.js, and LSP tools..."
DEV_PACKAGES=(
  vim-gtk3
  curl
  nodejs
  npm
  clangd
  xclip
)

sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  -o Dpkg::Progress-Fancy="1" \
  "${DEV_PACKAGES[@]}"

echo "[Info] Installing vim-plug plugin manager..."
curl -fLo "${HOME}/.vim/autoload/plug.vim" --create-dirs \
  https://githubusercontent.com

# Backup existing .vimrc if present
if [[ -f "${HOME}/.vimrc" ]]; then
  cp "${HOME}/.vimrc" "${HOME}/.vimrc.bak.$(date +%s)"
  echo "[Info] Existing ~/.vimrc backed up."
fi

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

call plug#begin()

Plug 'tpope/vim-sensible'
Plug 'preservim/nerdcommenter'
Plug 'ryanoasis/vim-devicons'
Plug 'vim-airline/vim-airline'
Plug 'vim-airline/vim-airline-themes'
Plug 'neoclide/coc.nvim', {'branch': 'release'}

call plug#end()

autocmd StdinReadPre * let s:std_in=1

let g:airline_theme='deus'

inoremap <expr> <Tab> coc#pum#visible() ? coc#pum#confirm() : "\<Tab>"
EOF

echo "[Info] Installing Vim plugins via PlugInstall..."
vim -es -u "${HOME}/.vimrc" -i NONE -c "PlugInstall" -c "qa" || \
  vim +PlugInstall +qall

echo "[Info] Installing coc.nvim extensions (coc-clangd, coc-sh, coc-json)..."
vim -c "CocInstall -sync coc-clangd coc-sh coc-json" -c "qall"

echo "[Info] Vim setup completed successfully!"

