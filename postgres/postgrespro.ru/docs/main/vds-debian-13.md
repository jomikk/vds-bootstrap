
## Hosting

Используется хостинг cloud4box.ru, приемлемые цены, несколько локаций серверов.

После оформления заказа, сервер доступен под пользователем `root`

```bash
{
  echo "[Info] Timestamp"
  date -u '+%Y-%m-%d %H:%M:%S UTC'
  
  echo -e "\n[Info] System and kernel information"
  uname -a
  
  if [[ -f /etc/os-release ]]; then
    echo -e "\n[Info] OS release"
    grep -E '^(NAME|VERSION|PRETTY_NAME)=' /etc/os-release
  fi
  
  echo -e "\n[Info] CPU topology and load average"
  uptime
  command -v lscpu >/dev/null 2>&1 && lscpu | grep -E '^(Architecture|Model name|CPU\(s\)|Thread|Core|Socket|NUMA)' || nproc
  
  echo -e "\n[Info] RAM and swap usage"
  free -h
  
  echo -e "\n[Info] Root filesystem disk usage"
  df -h /
  
  echo -e "\n[Info] Compiler and build tools"
  command -v gcc >/dev/null 2>&1 && gcc --version | head -n 1
  command -v clang >/dev/null 2>&1 && clang --version | head -n 1
  
  if command -v ccache >/dev/null 2>&1; then
    echo -e "\n[Info] ccache statistics"
    ccache -s
  fi
  
  read -p "press [Enter] to continue ..."
}
```




## Settings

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

```




