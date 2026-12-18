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
rm -rf /var/lib/apt/lists/*
DEBIAN_FRONTEND=noninteractive apt-get update -qq
DEBIAN_FRONTEND=noninteractive apt-get install -y -qq sudo passwd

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

# Verify switching to the new user non-interactively (do not use bare 'su -', as it blocks script execution)
su - "${ADDUSER}" -c 'echo "[Info] Verified home directory for $(id -un): $(pwd)"'

# Public SSH key (paste the contents of your local ~/.ssh/id_ed25519_vds.pub here)
SSH_PUB_KEY="ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIILecpadvVucKvr80d4jEuzKctB5ndazTsndXzZyTsTX id-ed25519-jomikk-vds"

# Resolve target user's home directory and primary group
ADDUSER_HOME=$(getent passwd "${ADDUSER}" | cut -d: -f6)
ADDUSER_GROUP=$(id -gn "${ADDUSER}")
SSH_DIR="${ADDUSER_HOME}/.ssh"
AUTH_KEYS="${SSH_DIR}/authorized_keys"

# Install public SSH key into authorized_keys without duplicates and set strict permissions
sudo mkdir -p "${SSH_DIR}"
sudo touch "${AUTH_KEYS}"
sudo grep -qxF "${SSH_PUB_KEY}" "${AUTH_KEYS}" || printf '%s\n' "${SSH_PUB_KEY}" | sudo tee -a "${AUTH_KEYS}" >/dev/null

sudo chown -R "${ADDUSER}:${ADDUSER_GROUP}" "${SSH_DIR}"
sudo chmod 700 "${SSH_DIR}"
sudo chmod 600 "${AUTH_KEYS}"

# Harden SSH daemon: enforce key-based authentication and disable password/root login
# Use '01-' prefix so it takes precedence over provider defaults (e.g., 50-cloud-init.conf)
sudo mkdir -p /etc/ssh/sshd_config.d
sudo tee /etc/ssh/sshd_config.d/01-key-only.conf >/dev/null <<'EOF'
PubkeyAuthentication yes
PasswordAuthentication no
KbdInteractiveAuthentication no
PermitRootLogin no
EOF

# Validate sshd configuration syntax and reload the service without dropping active sessions
sudo sshd -t
sudo systemctl reload ssh 2>/dev/null || sudo systemctl reload sshd

# Detect the primary outbound local IPv4 address via the kernel routing table
LOCAL_IP=$(ip -4 route get 1.1.1.1 2>/dev/null | awk '{for(i=1;i<=NF;i++) if ($i=="src") print $(i+1)}')

# Query the external public IPv4 address (useful when the VM is behind NAT)
PUBLIC_IP=$(curl -fsS --max-time 3 https://ifconfig.me 2>/dev/null || true)

# Prefer the public IP for external SSH access if available; otherwise fall back to the local IP
SSH_IP="${LOCAL_IP}"
[[ -n "${PUBLIC_IP}" && "${PUBLIC_IP}" != "${LOCAL_IP}" ]] && SSH_IP="${PUBLIC_IP}"

echo "[Info] User '${ADDUSER}' is configured. Verify SSH login in a new window: ssh -i ~/.ssh/<private_key_file> ${ADDUSER}@${SSH_IP:-<vds_ip>}"

# Clone the vds-bootstrap repository into the new user's home directory before switching shells
# (Note: any commands placed after 'exec' would never be executed)
# echo "[Info] Cloning vds-bootstrap repository for '${ADDUSER}'..."
# sudo -iu "${ADDUSER}" bash -c '
#   if [[ ! -d "${HOME}/vds-bootstrap" ]]; then
#     wget -qO- "https://github.com/jomikk/vds-bootstrap/archive/refs/heads/main.tar.gz" | tar -xz -C .
#     cd "${HOME}/vds-bootstrap-main"
#     chmod +x *.sh
#   else
#     echo "[Info] Directory ~/vds-bootstrap already exists, skipping clone."
#   fi
# '

# Replace current shell with an interactive login shell of the new user inside the cloned repo
echo "[Info] Switching interactive shell to '${ADDUSER}'..."
# exec sudo -iu "${ADDUSER}" bash -c 'cd "${HOME}/vds-bootstrap" && exec bash -l'
exec sudo -iu "${ADDUSER}" bash -c 'echo pwd : $(pwd)'


