# vds-bootstrap

A collection of lightweight, self-contained Bash scripts for provisioning and configuring fresh Debian/Ubuntu virtual machines (VDS) for C/PostgreSQL development and testing.

## Scripts Overview

| Script | Description |
| :--- | :--- |
| **`vds-info.sh`** | Collects system diagnostics: OS/kernel details, CPU/NUMA topology, RAM/swap, disk usage, `ulimit`, kernel `sysctl` parameters, `cgroup v2` limits, and installed compiler versions. |
| **`vds-deb-adduser.sh`** | Creates a non-root user, configures passwordless `sudo`, installs an SSH public key into `authorized_keys`, and hardens `sshd` to enforce key-only authentication. |
| **`vds-deb-packages.sh`** | Installs GCC/Clang toolchains, LLD linker, sanitizers (`compiler-rt`), `clangd`, PostgreSQL build dependencies, TAP test tools, and CLI utilities (`vim-gtk3`, `tmux`, `mc`, `micro`). |

## Quick Start

### 1. Clone the repository on a fresh VDS
```bash
git clone https://github.com/<your-username>/vds-bootstrap.git
cd vds-bootstrap
chmod +x *.sh
```

### 2. Inspect host environment
```bash
./vds-info.sh
```

### 3. Provision a user with SSH key access
Set your public SSH key inside `vds-deb-adduser.sh` (or pass it via environment variable) and run:
```bash
./vds-deb-adduser.sh -U devuser
```
Verify key-based login in a **new** terminal window before closing your current session:
```bash
ssh -i </path/to/private_key> devuser@<VDS_IP>
```

### 4. Install development toolchains and dependencies
```bash
./vds-deb-packages.sh
```

## Notes
* **Target OS:** Debian 12/13 (`bookworm` / `trixie`) and Ubuntu 22.04/24.04 LTS.
* **SSH Hardening:** `vds-deb-adduser.sh` writes rules to `/etc/ssh/sshd_config.d/01-key-only.conf` so they take precedence over cloud-init provider defaults (`50-cloud-init.conf`).
