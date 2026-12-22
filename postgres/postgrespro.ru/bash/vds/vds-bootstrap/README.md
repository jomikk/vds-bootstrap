# vds-bootstrap

A collection of lightweight, self-contained Bash scripts for provisioning and configuring fresh Debian/Ubuntu virtual machines (VDS) for C/PostgreSQL development and testing.

## Scripts Overview

| Script                    | Description |
|:--------------------------| :--- |
| **`vds_info.sh`**         | Collects system diagnostics: OS/kernel details, CPU/NUMA topology, RAM/swap, disk usage, `ulimit`, kernel `sysctl` parameters, `cgroup v2` limits, and installed compiler versions. |
| **`vds_check_net.sh`**    | Verifies outbound internet connectivity via TCP probes against global/regional DNS and Anycast endpoints (`443`/`53`) with human-readable status output. |
| **`vds_adduser_deb.sh`**  | Creates a non-root user, configures passwordless `sudo`, installs an SSH public key into `authorized_keys`, and hardens `sshd` to enforce key-only authentication. |
| **`vds_packages_deb.sh`** | Installs GCC/Clang toolchains, LLD linker, sanitizers (`compiler-rt`), `clangd`, PostgreSQL build dependencies, TAP test tools, and CLI utilities (`vim-gtk3`, `tmux`, `mc`, `micro`). |
| **`vds_one_func.sh`**     | Provides `curl`-based OpenNebula XML-RPC API helper functions (VM creation with offline `vds-bootstrap` provisioning, status polling, listing, and deletion) for OS distributions where official `opennebula-tools` packages are unsupported or unavailable. |

## Quick Start

Usually no local OS is prepared for development and therefore and well:

### 1.1 Clone the repository on a local OS
```bash
{
  cd ~
  git clone https://github.com/jomikk/vds-bootstrap.git
  cd vds-bootstrap && {
  
    vds='<vds_user>@<vds_ip>'
    tar -czf - --exclude='.git' ./*.sh ./README.md 2>/dev/null \
    | ssh -T "${vds}" 'tar -xzf - -C ~ && chmod +x ~/*.sh && ls -l ~'
  }
}
```

### 1.2 Clone the repository on a not fresh VDS
```bash
{
  cd ~
  git clone https://github.com/jomikk/vds-bootstrap.git
  cd ~/vds-bootstrap
  chmod +x *.sh
}
```

### 1.3 Clone the repository on a fresh VDS
```bash
{
  cd ~
  wget -qO- "https://github.com/jomikk/vds-bootstrap/archive/refs/heads/main.tar.gz" | tar -xz -C .
  cd ~/vds-bootstrap-main
  chmod +x *.sh
}
```

### Recommended GUI Connection Manager (Linux)

For convenient management and monitoring of multiple VDS instances on Linux, consider **[SSH Pilot](https://sshpilot.app/)** ([GitHub](https://github.com/mfat/sshpilot)) — an open-source SSH and SFTP connection manager with key and secret storage support.

* **Direct `~/.ssh/config` integration:** SSH Pilot reads and writes `~/.ssh/config` directly without maintaining a separate database.
* **Important caveat:** Deleting a host from the SSH Pilot UI physically removes the corresponding `Host ...` block from your `~/.ssh/config` file.
* **Configuration & Backups:** The application includes a built-in backup mechanism and stores its configuration and local data under `~/.config/sshpilot/` and `~/.local/share/sshpilot/`. You can locate configuration and backup files with:

```bash
find ~/.config ~/.local/share -iname "*sshpilot*" -o -iname "*ssh*bak*" 2>/dev/null
```

```bash
ps aux | ps aux | grep [s]shpilot
```

### 2. Inspect host environment
```bash
./vds-info.sh
```

### 3. Provision a user with SSH key access

#### Step A: Generate an SSH key pair on your local machine (one-time setup)
On your local OS, create an SSH user key pair consisting of a **private** key and a **public** key (`.pub`). 
The public key is placed on the VDS inside `~/.ssh/authorized_keys`, while the private key stays strictly on your local client machine.

> In cryptography, the **private key** is your "key" and the **public key** is the "lock" you can place on any server. The private key (without `.pub`) must never leave your local computer or be copied to remote hosts. The public key (`.pub`) is deployed to the VDS in `~/.ssh/authorized_keys`.

```bash
{
  SSH_KEY_NAME="id-ed25519-\$(id -un)-vds"
  SSH_KEY_PATH="\({HOME}/.ssh/\){SSH_KEY_NAME}"

  mkdir -p "\({HOME}/.ssh" && chmod 700 "\){HOME}/.ssh"

  if [[ ! -f "\${SSH_KEY_PATH}" ]]; then
    ssh-keygen -t ed25519 -C "\({SSH_KEY_NAME}" -f "\){SSH_KEY_PATH}" -N ""
  fi

  # Display key fingerprint and public key string to copy
  ssh-keygen -lf "\${SSH_KEY_PATH}.pub"
  cat "\${SSH_KEY_PATH}.pub"
}
```

#### Step B: Create the user and install the public key on the VDS
Paste the printed `.pub` key string into `vds-deb-adduser.sh` (or pass it via environment variable) and run on the VDS:
```bash
./vds_adduser_deb.sh -U devuser
```
Verify key-based login in a **new** terminal window before closing your current session:
```bash
ssh -i ~/.ssh/id-ed25519-<local_user>-vds devuser@<vpn_ip>
```

### 4. Install development toolchains and dependencies
```bash
./vds_packages_deb.sh
```

## Notes
* **Target OS:** Debian 12/13 (`bookworm` / `trixie`) and Ubuntu 22.04/24.04 LTS.
* **SSH Hardening:** `vds-deb-adduser.sh` writes rules to `/etc/ssh/sshd_config.d/01-key-only.conf` so they take precedence over cloud-init provider defaults (`50-cloud-init.conf`).

```bash
# Terminate all running processes belonging to the target user
sudo pkill -9 -u <username>
# Remove the user account along with their home directory (suppress harmless missing mail spool warning)
sudo userdel -r <username> 2>/dev/null
# Clean up custom passwordless sudoers drop-in file
sudo rm -f "/etc/sudoers.d/<username>-nopasswd"
```

