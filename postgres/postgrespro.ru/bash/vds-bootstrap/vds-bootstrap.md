
## Репозиторий - vds-bootstrap

```bash
{
  # Коммит в репозиторий vds-bootstrap из проекта notes-by
  # ---------------------------------------------------------
  message="Update VDS bootstrap scripts, add vds-net-check.sh"
  
  repo="/home/jomikk/repo/github.com/jomikk/vds-bootstrap"
  cp -f ${ppg}/bash/vds-bootstrap/*.sh ${repo}
  cp -f ${ppg}/bash/vds-bootstrap/README.md ${repo}
  cd ${repo} &&{
    git config user.name "John"
    git config user.email "jomikk2706@gmail.com"
    git add -A && git commit -am  ${message} &&  git push origin HEAD:main
  }
}
```

```bash
{
  # Поменять автора на последнем коммите
  repo="/home/jomikk/repo/github.com/jomikk/vds-bootstrap"
  cd ${repo} &&{
    git config user.name "John"
    git config user.email "jomikk2706@gmail.com"
    git commit --amend --reset-author --no-edit
    git push --force-with-lease origin main
  }
}
```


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




$ cat /etc/apt/sources.list
# Локальные репозитории corp
deb http://dist.internal-corp.com/debian/ trixie main contrib non-free non-free-firmware
deb http://dist.internal-corp.com/debian/ trixie-updates main contrib non-free non-free-firmware
deb http://dist.internal-corp.com/debian-security/ trixie-security main
deb http://dist.internal-corp.com/debian/ trixie main contrib non-free
deb http://dist.internal-corp.com/debian-security/ trixie-security main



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







