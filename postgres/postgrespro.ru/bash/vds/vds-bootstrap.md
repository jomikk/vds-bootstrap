
## Репозиторий - vds-bootstrap

Репозиторий [vds-bootstrap](https://github.com/jomikk/vds-bootstrap) это набор легковесных, 
самодостаточных Bash-скриптов для подготовки и настройки новых виртуальных машин Debian/Ubuntu (VDS) 
для разработки и тестирования приложений на C/PostgreSQL.

Второй репозиторий - приватный и представляет собой рабочие заметки. 
Необходимо, чтобы они жили самостоятельно, но во втором будет директория ${ppg}/bash/vds/vds-bootstrap, 
которая быть первым репозиторием на локальной машине, 
эта же папка так же будет присутствовать и в приватный репозитории.


Для этой задачи идеально подходит git subtree.
Он решает сразу все ваши требования без лишних сложностей:
• На локальной машине: папка выглядит как обычная директория со всеми файлами публичного репозитория, из неё всё работает «из коробки».
• В приватном репозитории: все файлы публичного репозитория физически хранятся внутри истории приватного репозитория (как полноценный бэкап, а не просто ссылка на внешний коммит, как в submodule).
• Независимость: вы можете обновлять публичный репозиторий и одной командой подтягивать изменения в приватный (и при желании даже отправлять правки обратно в публичный).

Пошаговая настройка


1. Привязка публичного репозитория как удалённого (remote) внутри приватного

Из корня приватного репозитория на локальной машине добавить адрес публичного репозитория под коротким именем:

```bash
cd ${notes} && {
  git remote add vds-bootstrap git@github.com:jomikk/vds-bootstrap.git
  git remote -v
}
```

2. Влить публичный репозиторий в нужную поддиректорию (делается один раз)

Укажите имя поддиректории в --prefix=, этой директории не должно существовать 
и в приватном репозитории не должно быть никаких незафиксированных изменений.

```bash
cd ${notes} && {
  vds_prefix='postgres/postgrespro.ru/bash/vds/vds-bootstrap'
  git subtree add --prefix=${vds_prefix} vds-bootstrap main --squash
}
```

Флаг --squash объединяет всю историю публичного репозитория в один аккуратный коммит внутри приватного, 
чтобы не засорять лог приватного проекта. После этого изменения отправляют в приватный репозиторий:

```bash
cd ${notes} && {
  git add -A
  git config user.name "John"
  git config user.email "jomikk2706@gmail.com"
  git commit -am  "Add or update me notes" 
  git push origin
}
```

Основные действия:

А. После обновления публичного репозитория, необходимо обновить его копию в приватном.
```bash
cd ${notes} && {
  vds_prefix='postgres/postgrespro.ru/bash/vds/vds-bootstrap'
  # var.1
  GIT_MERGE_AUTOEDIT=no git subtree pull --prefix=${vds_prefix} vds-bootstrap main --squash
  # var.2
  # git subtree pull --prefix="${vds_prefix}" vds-bootstrap main --squash -m "Update vds-bootstrap subtree"
  git push origin
}
```

Б. Изменения в `vds-bootstrap` сделаны в приватном репозитории, необходимо отправить изменение в публичный репозиторий
```bash
cd "${notes}" && {
  vds_prefix='postgres/postgrespro.ru/bash/vds/vds-bootstrap'

  git config user.name "John"
  git config user.email "jomikk2706@gmail.com"
    
  # Фиксируем изменения внутри папки vds-bootstrap отдельным коммитом
  git add "${vds_prefix}"
  git commit -m "Update vds-bootstrap scripts, renaming"
  

  # Отправляем в публичный репозиторий только историю этой подпапки
  git subtree push --prefix="${vds_prefix}" vds-bootstrap main

  # Если остались другие правки в приватном репозитории — коммитим их отдельно
  if [[ -n "$(git status --porcelain)" ]]; then
    git add -A
    git commit -m "Add or update my notes"
  fi

  # Отправляем всё в приватный репозиторий
  git push origin
}
```
(И не забудьте сделать обычный git push origin main, чтобы сохранить коммит и в приватном репозитории).

В. Клонирование приватного репозитория на новой машине

Никаких специальных флагов вроде --recurse-submodules не требуется, 
обычный git clone сразу скачает и приватный проект, 
и актуальную копию папки vds-bootstrap внутри него.


```bash
{
  # Коммит в репозиторий vds-bootstrap из проекта notes-by
  # ---------------------------------------------------------
  message="Update VDS bootstrap, README.md"
  
  repo="/home/jomikk/repo/github.com/jomikk/vds-bootstrap"
  cp -f ${ppg}/bash/vds-bootstrap/*.sh ${repo}
  cp -f ${ppg}/bash/vds-bootstrap/README.md ${repo}
  cd ${repo} && {
    git config user.name "John"
    git config user.email "jomikk2706@gmail.com"
    git add -A && git commit -am  "${message}" &&  git push origin HEAD:main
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

### Обрезать историю публичного репозитория

Как безопасно обрезать историю публичного репозитория через отдельный клон


```text
1. Squash all commits into a single commit (самый популярный и понятный термин — «сжать все коммиты в один»):
"You can squash the entire commit history into a single commit on GitHub."
2. Truncate commit history (если акцент именно на «обрезании» старой истории):
"You can truncate the Git history to the latest commit."
```

1. Клонируем, только публичный репозиторий в изолированную временную папку:
```bash
{
  vbt="${HOME}/sandbox/vds-bootstrap-trunc"
  mkdir -p ${vbt}
  cd ${vbt} && {
    git clone git@github.com:jomikk/vds-bootstrap.git .
  }
}
```   

2. Обрезка истории до одного коммита:
```bash
{
  vbt="${HOME}/sandbox/vds-bootstrap-trunc"
  cd ${vbt} && {
      git config user.name "John"
      git config user.email "jomikk2706@gmail.com"
      
      # 1. Создаём новую ветку без истории коммитов, но с текущими файлами
      git checkout --orphan latest_branch
      
      # 2. Добавляем все текущие файлы в индекс
      git add -A
      
      # 3. Делаем единственный коммит (он станет новым начальным коммитом)
      git commit -m "Initial commit"
      
      # 4. Удаляем старую ветку main со всей историей
      git branch -D main
      
      # 5. Переименовываем текущую ветку в main
      git branch -m main
      
      # 6. Принудительно перезаписываем ветку на GitHub
      git push -f origin main  
      
      # 7. Удаляем все теги на сервере GitLab (origin)
      git tag -l | xargs -r git push --delete origin  
  }
}
```

3. В привватном репозитории выполнить:
```bash
  cd "${ppg}" && {
    vds_prefix="bash/vds/vds-bootstrap"
    git rm -rf "${vds_prefix}"
    git config user.name "John"
    git config user.email "jomikk2706@gmail.com"
    git commit -m "chore: reset subtree ${vds_prefix} before re-adding squashed history"
    git subtree add --prefix="${vds_prefix}" vds-bootstrap main --squash
}
```

4. Отправить в приватный репозиторий:
```bash
cd ${notes} && {
  git add -A
  git config user.name "John"
  git config user.email "jomikk2706@gmail.com"
  git commit -am  "Add or update me notes" 
  git push origin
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

### Предварительная подготовка доступа к Gitlab/GitHub

Необходим отдельный ключ для систем управления репозиториями так как требуется на VDS передавать приватный ключ
с размещением публичого ключа в системе управления репозиториями - Gitlab/GitHub.

```bash
{
  SSH_KEY_NAME="id-ed25519-gitlab-vds"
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

Разместить публичный ключ `~/.ssh/id-ed25519-gitlab-vds.pub` на
https://git.postgrespro.ru/-/user_settings/ssh_keys по кнопке [Add new key] и выполнив необходимые действия.
Действие выполняется как правило один раз, далее необходимо разместить приватный ключ на тех ВМ,
которым хотим выдать разрешение для работы с приватными репозиториями.

Приватный ключ необходимо будет скопировать на ВМ в домашний каталог пользователя `~/.ssh/id-ed25519-gitlab-vds`
и создать файл конфигурации (**~/.ssh/config**):

```bash
sudo chown "$(id -un):$(id -gn)" "${HOME}/.ssh/id-ed25519-gitlab-vds"
chmod 600 "${HOME}/.ssh/id-ed25519-gitlab-vds"

(test -f ~/.ssh/config || touch ~/.ssh/config) && (
{
  echo 'Host git.postgrespro.ru';
  echo '  Hostname git.postgrespro.ru';
  echo '  IdentityFile ~/.ssh/id-ed25519-gitlab-vds';
  echo '  IdentitiesOnly yes';
} >>  ~/.ssh/config
)
```

Проверка на ВМ, когда файл конфигуррации нее создан и требуется указать ключ доступа:

```bash
ssh -i ~/.ssh/id-ed25519-gitlab-vds -T git@git.postgrespro.ru
# Welcome to GitLab, @i.mikhaylovskiy!
```



Если возникает ошибка:

```
$ git clone git@git.postgrespro.ru:pgpro-dev/postgrespro.git

loning into 'postgrespro'...
(git@git.postgrespro.ru) Password: 
```

Скорее всего репозиторий был клонирован по HTTPS, а не SSH. SSH-ключ работает, но remote URL указан как HTTPS.

Шаблон исправления:
```bash
# Посмотреть текущий URL
git remote -v

# Если https://git.org/... → заменить на SSH
git remote set-url origin git@git.org:username/repo.git

# Проверить
git remote -v
# origin  git@git.org:username/repo.git (fetch)
# origin  git@git.org:username/repo.git (push)

# Теперь заработает
git fetch --all
```


### Hosting

Используется хостинг cloud4box.ru, приемлемые цены, несколько локаций серверов.

После оформления заказа, сервер доступен по ssh с паролем под пользователем `root`.

В Linux удобное приложение в виде бибилиотеки ssh коннекторов - https://sshpilot.app/index.html / https://github.com/mfat/sshpilot

Особенность - работает напрямую с системными файлами: "Reads and writes ~/.ssh/config directly". 
Удаление сервера из интерфейса приложения, физически вырезает соответствующий блок Host ... из ~/.ssh/config.

В приложении есть встроенный механизм резервного копирования. 
Директории конфигурации и данных в ~/.config/sshpilot/ или ~/.local/share/sshpilot/:
```bash
find ~/.config ~/.local/share -iname "*sshpilot*" -o -iname "*ssh*bak*" 2>/dev/null
```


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
#!/usr/bin/env bash
set -euo pipefail

# -----------------------------------------------------------------------------
# [1] Outbound internet reachability check via TCP (3-second timeout)
# -----------------------------------------------------------------------------
DNS_SERVERS=(
  "1.1.1.1:53|Cloudflare (fast global privacy-focused DNS)"
  "1.0.0.1:53|Cloudflare secondary"

  "8.8.8.8:53|Google (benchmark global high availability)"
  "8.8.4.4:53|Google secondary"

  "9.9.9.9:53|Quad9 (malicious domain threat blocking)"
  "149.112.112.112:53|Quad9 secondary"

  "208.67.222.222:53|OpenDNS (proven service with anti-phishing)"
  "208.67.220.220:53|OpenDNS secondary"

  "77.88.8.8:53|Yandex DNS (lowest latency in Russia)"
  "77.88.8.1:53|Yandex DNS secondary"

  "94.140.14.14:53|AdGuard DNS (blocks ads and trackers)"
  "94.140.15.15:53|AdGuard DNS secondary"

  "185.228.168.9:53|CleanBrowsing (threat and content filtering)"
  "185.228.169.9:53|CleanBrowsing secondary"

  "76.76.2.0:53|Control D (fast customizable filtering DNS)"
  "76.76.10.0:53|Control D secondary"

  "45.90.28.0:53|NextDNS (cloud-based configurable DNS firewall)"
  "45.90.30.0:53|NextDNS secondary"

  "8.26.56.26:53|Comodo Secure DNS (enterprise threat protection)"
  "8.20.247.20:53|Comodo Secure DNS secondary"
)

echo "[Info] Checking outbound internet connectivity..."
HAS_INTERNET=false

for entry in "${DNS_SERVERS[@]}"; do
  target="${entry%%|*}"
  desc="${entry#*|}"
  ip="${target%%:*}"
  port="${target#*:}"

  # Alternative without external 'cat' process:
  # if timeout 3 bash -c "exec 3<>/dev/tcp/${ip}/${port} && exec 3>&-" 2>/dev/null; then
  if timeout 3 bash -c "cat < /dev/null > /dev/tcp/${ip}/${port}" 2>/dev/null; then
    printf "[OK]   %-20s (%s)\n" "${target}" "${desc}"
    HAS_INTERNET=true
    # Uncomment 'break' below to stop immediately after the first reachable host
    # break
  else
    printf "[FAIL] %-20s (%s)\n" "${target}" "${desc}"
  fi
done

if [[ "${HAS_INTERNET}" == "true" ]]; then
  echo "[Info] Outbound internet access is available."
else
  echo "[Warn] No outbound internet access (offline mode)."
fi

# -----------------------------------------------------------------------------
# [2] Configured APT repositories reachability check (Debian / Ubuntu)
# -----------------------------------------------------------------------------
if command -v apt-get >/dev/null 2>&1; then
  echo -e "\n[Info] Checking configured APT repositories..."

  # Extract unique base repository URLs from APT configuration
  mapfile -t REPO_URLS < <(
    apt-get --print-uris -y update -dd 2>/dev/null \
      | sed -nE "s|^'(https?://[^/']+).*|\1|p" \
      | sort -u
  )

  if [[ ${#REPO_URLS[@]} -eq 0 ]]; then
    echo "[Warn] No HTTP/HTTPS APT repository URLs found."
  else
    ALL_REPOS_OK=true

    for url in "${REPO_URLS[@]}"; do
      # Extract host and port for fallback TCP check if curl is not installed
      proto="${url%%://*}"
      host_port="${url#*://}"
      host="${host_port%%:*}"
      port="${host_port#*:}"
      if [[ "${port}" == "${host_port}" ]]; then
        [[ "${proto}" == "https" ]] && port=443 || port=80
      fi

      if command -v curl >/dev/null 2>&1; then
        # -I performs HTTP HEAD request; accepts any valid HTTP status code (even 403/404 on root)
        if curl -s -o /dev/null --connect-timeout 5 "${url}"; then
          printf "[OK]   %-35s (APT repository reachable)\n" "${url}"
        else
          printf "[FAIL] %-35s (APT repository unreachable)\n" "${url}"
          ALL_REPOS_OK=false
        fi
      else
        if timeout 5 bash -c "cat < /dev/null > /dev/tcp/${host}/${port}" 2>/dev/null; then
          printf "[OK]   %-35s (APT repository TCP port %s open)\n" "${url}" "${port}"
        else
          printf "[FAIL] %-35s (APT repository TCP port %s closed)\n" "${url}" "${port}"
          ALL_REPOS_OK=false
        fi
      fi
    done

    if [[ "${ALL_REPOS_OK}" == "true" ]]; then
      echo "[Info] All configured APT repositories are reachable."
    else
      echo "[Warn] One or more APT repositories are unreachable."
    fi
  fi
fi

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


```bash
# Пример запуска на ВМ 
cat /etc/apt/sources.list
# Локальные репозитории PostgresPro
# deb https://dist.l.postgrespro.ru/debian/ trixie main contrib non-free non-free-firmware
# deb https://dist.l.postgrespro.ru/debian/ trixie-updates main contrib non-free non-free-firmware
# deb [check-valid-until=no] https://dist.l.postgrespro.ru/debian-security/ trixie-security main
# deb https://dist.l.postgrespro.ru/debian/ trixie main contrib non-free
# deb [check-valid-until=no] https://dist.l.postgrespro.ru/debian-security/ trixie-security main

#  От такого списка при apt-get update будут выданы warnings, проверка списка (локально, без сети).
apt-get --print-uris update 2>&1 >/dev/null | grep -E '^W:' 

# Скрипт удаление дубликатов.
{
  sudo cp /etc/apt/sources.list /etc/apt/sources.list.bak
  sudo awk '
    /^[[:space:]]*($|#)/ { print; next }
    {
      type = $1; idx = 2
      if ($idx ~ /^\[/) { while (idx <= NF && $idx !~ /\]$/) idx++; idx++ }
      url = $idx; suite = $(idx + 1)
      sub(/\/+$/, "", url)
      key = type " " url " " suite
      if (!seen[key]++) print
    }
  ' /etc/apt/sources.list.bak && cat /etc/apt/sources.list.bak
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

vds-deb-adduser.sh -> vds_adduser_deb.sh

vds-net-check.sh -> vds_check_net.sh



