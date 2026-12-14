
## VDS

### Предварительная подготовка

В локальной ОС необходимо создать ключ пользователя - это пара состоящая из публичного и приватного ключа.
Публичный ключ (с расширением .pub) передают на vds и сохраняют как файл ~/.ssh/authorized_keys, 
приватный остается в локальной ОС из которой осуществляют доступ по ssh.

> В криптографии приватный (закрытый) ключ — это "паспорт" или "ключ", а публичный (открытый) ключ — это "замок", 
> который можно повесить куда угодно. Приватный ключ (без .pub) никогда не покидает локальный компьютер (клиент). 
> Его никому не передают и не копируют на другие сервера или хосты. Публичный ключ (.pub) размещается на VDS в файле ~/.ssh/authorized_keys.

```bash
{
  SSH_KEY_NAME="id-ed25519-$(id -un)-vds"
  SSH_KEY_PATH="${HOME}/.ssh/${SSH_KEY_NAME}"

  mkdir -p "${HOME}/.ssh" && chmod 700 "${HOME}/.ssh"

  if [[ ! -f "${SSH_KEY_PATH}" ]]; then
    ssh-keygen -t ed25519 -C "${SSH_KEY_NAME}" -f "${SSH_KEY_PATH}" -N ""
  fi

  # The key fingerprint is:
  ssh-keygen -lf "${SSH_KEY_PATH}.pub"
  cat "${SSH_KEY_PATH}.pub"
}
```

## Git
git add -A && git commit -am  "Add VDS bootstrap scripts (info, adduser, packages)" &&  git push origin HEAD:main
git commit --amend --author="John <jomikk2706@gmail.com>" --no-edit
git push --force-with-lease origin main

$ git config user.name "John"
$ git config user.email "jomikk2706@gmail.com"
$ git commit --amend --reset-author --no-edit
[main 789b82e] Add VDS bootstrap scripts (info, adduser, packages)
3 files changed, 344 insertions(+)
create mode 100755 vds-deb-adduser.sh
create mode 100755 vds-deb-packages.sh
create mode 100755 vds-info.sh
[19:26:57.142] jomikk@fedora:vds-bootstrap$ git push --force-with-lease origin main
Enumerating objects: 6, done.
Counting objects: 100% (6/6), done.
Delta compression using up to 8 threads
Compressing objects: 100% (5/5), done.
Writing objects: 100% (5/5), 5.07 KiB | 5.07 MiB/s, done.
Total 5 (delta 0), reused 0 (delta 0), pack-reused 0 (from 0)
To github.com:jomikk/vds-bootstrap.git
+ 12d8c3b...789b82e main -> main (forced update)


### Hosting

Используется хостинг cloud4box.ru, приемлемые цены, несколько локаций серверов.

После оформления заказа, сервер доступен по ssh с паролем под пользователем `root`.

1. По ssh заходим на VDS под учетной записью root
```bash
ssh root@<vds>
```

2. Скачиваем или передаем по `scp` архив скриптов настройки и установки необходимого окружения и ПО из публичного репозитория GitHub: .
```bash
curl <Public GitHub> 

scp ~/
```

3. Run
```bash
./vds-deb-adduser.sh -U <adduser> 
```

Проверка доступности интернета

```bash
# Быстрая проверка выхода во внешнюю сеть по TCP (таймаут 3 сек)
# /dev/tcp/${ip}/${port}: встроенный механизм Bash устанавливает TCP-соединение.
{
  CHECK_IPS=(
    "1.1.1.1:443"      # Cloudflare (Global), Reference global Anycast node
    "8.8.8.8:443"      # Google DNS (Global), Global backup node 
    "77.88.8.8:443"    # Yandex DNS (RU)
    "77.88.8.1:443"    # Yandex DNS (RU), Backup
    "193.0.14.129:53"  # K-Root (RIPE NCC), Internet root DNS servers with local nodes in RU.
  )
  
  HAS_INTERNET=false
  for target in "${CHECK_IPS[@]}"; do
    ip="${target%%:*}"
    port="${target#*:}"
    # if timeout 3 bash -c "exec 3<>/dev/tcp/${ip}/${port} && exec 3>&-" 2>/dev/null; then
    if timeout 3 bash -c "cat < /dev/null > /dev/tcp/${ip}/${port}" 2>/dev/null; then
      echo "[OK] -> ${ip}:${port} "
      # HAS_INTERNET=true
      # break
    else
      echo "[FAIL] -> ${ip}:${port}"
    fi
  done
}
```


```bash
traceroute 1.1.1.1 \
  | sed -nE '2,$ s/[^(]*\(([0-9]+\.[0-9]+\.[0-9]+\.[0-9]+)\)[^(]*/\1\n/gp' \
  | sed '/^$/d' \
  | while read -r ip; do
      echo "=== ${ip} ==="
      # Skip private (RFC 1918) and carrier-grade NAT (CGNAT) (RFC 6598: 100.64.0.0 – 100.127.255.255) addresses.
      if [[ "${ip}" =~ ^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[0-1])\.|100\.(6[4-9]|[7-9][0-9]|1[01][0-9]|12[0-7])\.) ]]; then
        echo "=== ${ip} === (Internal / CGNAT hop, skipped)"
        continue
      fi
      whois "${ip}" | grep -iE '^(netname|descr|country|city|address|orgname|organization):' # | head -n 4
    done
```


## dev-install.sh

```bash
{
#!/usr/bin/env bash
set -euo pipefail

# Parse command-line arguments (-U / --adduser, -H / --password-hash)
while [[ $# -gt 0 ]]; do
  case "$1" in
    -U|--adduser)
      if [[ -z "${2:-}" ]]; then
        echo "Error: Option $1 requires a username" >&2
        exit 1
      fi
      ADDUSER="$2"
      shift 2
      ;;
    --adduser=*)
      ADDUSER="${1#*=}"
      shift
      ;;
    -H|--password-hash)
      if [[ -z "${2:-}" ]]; then
        echo "Error: Option $1 requires a SHA-512 password hash" >&2
        exit 1
      fi
      USER_PASS_HASH="$2"
      shift 2
      ;;
    --password-hash=*)
      USER_PASS_HASH="${1#*=}"
      shift
      ;;
    *)
      echo "Error: Unknown argument '$1'" >&2
      exit 1
      ;;
  esac
done

# Set default username if not provided; leave password hash empty by default
ADDUSER="${ADDUSER:-user}"
USER_PASS_HASH="${USER_PASS_HASH:-}"

# Clean stale package lists and install sudo and passwd (provides chpasswd)
sudo rm -rf /var/lib/apt/lists/*
sudo DEBIAN_FRONTEND=noninteractive apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq sudo passwd

# Create the user non-interactively if it does not exist yet
if ! id "${ADDUSER}" >/dev/null 2>&1; then
  sudo adduser --disabled-password --gecos "" "${ADDUSER}"
fi

# Set password: use pre-generated SHA-512 hash if provided, otherwise use username as password.
# To generate a compatible SHA-512 hash on any Linux host, run:
#   openssl passwd -6 "my_pass"
# Note: Since the hash contains '$' characters (e.g., $6$salt$hash...), ALWAYS wrap it
# in single quotes ('...') when passing via CLI or env to prevent bash variable expansion:
#   ./setup-user.sh -U user -H '$6$...'
if [[ -n "${USER_PASS_HASH}" ]]; then
  printf '%s:%s\n' "${ADDUSER}" "${USER_PASS_HASH}" | sudo chpasswd -e
else
  printf '%s:%s\n' "${ADDUSER}" "${ADDUSER}" | sudo chpasswd
fi

# Add the user to the sudo group
sudo usermod -aG sudo "${ADDUSER}"

# Configure passwordless sudo with syntax validation via visudo
SUDOERS_FILE="/etc/sudoers.d/${ADDUSER}-nopasswd"
echo "${ADDUSER} ALL=(ALL) NOPASSWD:ALL" | sudo EDITOR='tee' visudo -f "${SUDOERS_FILE}" >/dev/null
sudo chmod 0440 "${SUDOERS_FILE}"

su - ${ADDUSER}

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
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq "${DEV_PACKAGES[@]}"

echo "[Info] All development packages installed successfully."
}
```


$ cat /etc/apt/sources.list
# Локальные репозитории corp
deb http://dist.internal-corp.com/debian/ trixie main contrib non-free non-free-firmware
deb http://dist.internal-corp.com/debian/ trixie-updates main contrib non-free non-free-firmware
deb http://dist.internal-corp.com/debian-security/ trixie-security main
deb http://dist.internal-corp.com/debian/ trixie main contrib non-free
deb http://dist.internal-corp.com/debian-security/ trixie-security main


## System info.

```bash
{
  # Body for func - sys-diag() { ... }
  echo "[Info] Timestamp and host"
  echo "UTC: $(date -u '+%Y-%m-%d %H:%M:%S UTC') | Local: $(date '+%Y-%m-%d %H:%M:%S %Z')"
  echo "Host: $(hostname -f 2>/dev/null || hostname) | User: $(id)"

  echo -e "\n[Info] System and kernel information"
  uname -a
  if [[ -f /etc/os-release ]]; then
    grep -E '^(NAME|VERSION|PRETTY_NAME)=' /etc/os-release
  fi
  if command -v systemd-detect-virt >/dev/null 2>&1; then
    echo "Virtualization / Container: $(systemd-detect-virt || true)"
  fi

  echo -e "\n[Info] CPU topology and load average"
  uptime
  command -v lscpu >/dev/null 2>&1 && lscpu | grep -E '^(Architecture|Model name|CPU\(s\)|Thread|Core|Socket|NUMA)' || nproc

  echo -e "\n[Info] RAM and swap usage"
  free -h

  echo -e "\n[Info] Filesystems disk usage (/, /tmp, /dev/shm, build dir)"
  # df сам отфильтрует дубликаты, если /tmp на том же разделе, что и /
  df -hP / /tmp /dev/shm "${build:-.}" 2>/dev/null | awk '!seen[$0]++'

  echo -e "\n[Info] Process resource limits (ulimit)"
  ulimit -a

  echo -e "\n[Info] Kernel sysctl parameters (memory, shm, core dumps, fs)"
  sysctl_params=(
    vm.overcommit_memory
    vm.overcommit_ratio
    vm.swappiness
    vm.max_map_count
    kernel.shmmax
    kernel.shmall
    kernel.sem
    kernel.core_pattern
    fs.file-max
    fs.aio-max-nr
  )
  for param in "${sysctl_params[@]}"; do
    proc_file="/proc/sys/${param//.//}"
    if [[ -r "${proc_file}" ]]; then
      # tr сжимает табуляции в одну строку (актуально для многозначного kernel.sem)
      printf "%-22s = %s\n" "${param}" "$(tr '\t' ' ' < "${proc_file}")"
    else
      printf "%-22s = (unavailable)\n" "${param}"
    fi
  done

  # Проверка жестких лимитов контейнера/раннера (cgroup v2), которые часто не видны в free -h
  if [[ -r /sys/fs/cgroup/memory.max || -r /sys/fs/cgroup/cpu.max ]]; then
    echo -e "\n[Info] Container / cgroup v2 limits"
    [[ -r /sys/fs/cgroup/memory.max ]] && echo "cgroup memory.max: $(cat /sys/fs/cgroup/memory.max)"
    [[ -r /sys/fs/cgroup/memory.swap.max ]] && echo "cgroup memory.swap.max: $(cat /sys/fs/cgroup/memory.swap.max)"
    [[ -r /sys/fs/cgroup/cpu.max ]] && echo "cgroup cpu.max: $(cat /sys/fs/cgroup/cpu.max)"
  fi

  echo -e "\n[Info] Compiler, build tools and sanitizers"
  command -v gcc >/dev/null 2>&1 && gcc --version | head -n 1
  command -v clang >/dev/null 2>&1 && clang --version | head -n 1
  command -v ld >/dev/null 2>&1 && ld --version | head -n 1
  command -v meson >/dev/null 2>&1 && echo "meson: $(meson --version)"
  command -v perl >/dev/null 2>&1 && perl -v | grep -m1 'This is perl'
  if command -v ccache >/dev/null 2>&1; then
    echo -e "\n[Info] ccache statistics"
    ccache -s
  fi

  echo -e "\n[Info] Relevant build and runtime environment variables"
  env | grep -E '^(CC|CXX|CFLAGS|CPPFLAGS|LDFLAGS|ASAN_OPTIONS|UBSAN_OPTIONS|PG|FI_|LD_LIBRARY_PATH)=' | sort || echo "(none set)"
  
  read -p "press [Enter] to continue ..."
}
```


## Settings

```bash
{
  apt update && apt install sudo 
  
}

```





## Other

```bash
# Создаем пользователя
sudo adduser jomikk

# Для Ubuntu / Debian
sudo usermod -aG sudo jomikk

# Для CentOS / RHEL / Fedora
sudo usermod -aG wheel jomikk


# Для Ubuntu / Debian
apt update && apt install sudo

# Для CentOS / RHEL / Fedora
dnf install sudo

visudo --version

echo "user1 ALL=(ALL) NOPASSWD:ALL" | sudo EDITOR='tee' visudo -f /etc/sudoers.d/user1-nopasswd

Выйдите из системы и зайдите снова под user1 ,но проще используйте: su - user1, чтобы обновить членство в группах.
Затем проверьте:
sudo whoami

sudo apt-get install -y gcc gdb git vim

```


```text
Для любых bash-скриптов, Dockerfile и CI/CD-пайплайнов однозначно лучше использовать apt-get.
Это официальная рекомендация разработчиков Debian и Ubuntu: утилита apt-get гарантирует обратную совместимость формата вывода и аргументов командной строки, не рисует псевдографических прогресс-баров и не выводит предупреждений о нестабильном интерфейсе в логи сборки.

Идеальный шаблон для использования apt-get в скриптах:

bash
sudo DEBIAN_FRONTEND=noninteractive apt-get update -qq && \
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq gcc
Use code with caution.
• DEBIAN_FRONTEND=noninteractive — запрещает пакетам открывать интерактивные диалоги настройки (например, выбор часового пояса для tzdata), на которых зависают CI-раннеры.
• -y — автоматически отвечает «да» на установку зависимостей.
• -qq — убирает лишний шум из логов, оставляя только важные сообщения об ошибках.
Нужна ли помощь в добавлении универсальной функции установки зависимостей (определяющей apt-get или dnf автоматически) в ваши сборочные скрипты?

```

```bash

# clang
echo "[Info] Installing Clang compiler, LLD linker, sanitizers, and LLVM tools..."
CLANG_PACKAGES=(
  # Core Clang compiler & fast LLD linker
  clang
  lld
  llvm

  # Runtime libraries for ASan / UBSan / MSan / Profile (required for PostgreSQL sanitizer builds)
  libclang-rt-dev

  # Code analysis, formatting, LSP & compilation database generator
  clangd
  clang-tidy
  clang-format
  bear
)

sudo DEBIAN_FRONTEND=noninteractive apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  -o Dpkg::Progress-Fancy="1" \
  "${CLANG_PACKAGES[@]}"

echo "[Info] Installed versions:"
clang --version | head -n 1
ld.lld --version | head -n 1
clangd --version | head -n 1

echo "[Info] Clang toolchain installation completed!"

```

```bash

# Vim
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
PLUG_VIM_DST="${HOME}/.vim/autoload/plug.vim"
PLUG_ZIP="${1:-./vim-plug-0.15.0.zip}"   # путь к архиву (можно передать аргументом или положить рядом)

mkdir -p "$(dirname "${PLUG_VIM_DST}")"

echo "[Info] Installing vim-plug plugin manager..."
if ! curl -fsSL --connect-timeout 5 -o "${PLUG_VIM_DST}" \
  https://raw.githubusercontent.com/junegunn/vim-plug/master/plug.vim 2>/dev/null; then

  echo "[Warn] Network unavailable, extracting plug.vim from local archive: ${PLUG_ZIP}"
  if [[ ! -f "${PLUG_ZIP}" ]]; then
    echo "Error: Local archive '${PLUG_ZIP}' not found!" >&2
    exit 1
  fi

  # Извлекаем именно plug.vim из архива (независимо от имени корневой папки внутри zip)
  unzip -p "${PLUG_ZIP}" "*/plug.vim" > "${PLUG_VIM_DST}" || {
    echo "Error: Failed to extract plug.vim from '${PLUG_ZIP}'" >&2
    exit 1
  }
fi

echo "[Info] vim-plug installed to ${PLUG_VIM_DST}"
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


```







