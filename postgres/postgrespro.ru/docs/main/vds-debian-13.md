
## Hosting

Используется хостинг cloud4box.ru, приемлемые цены, несколько локаций серверов.

После оформления заказа, сервер доступен по ssh с паролем под пользователем `root`, что необходимо поменять.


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

