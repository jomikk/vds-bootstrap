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

echo "pwd : $(pwd)"

mkdir -p ~/.ssh
key="id-$(id -un)-vds"
cd ~/.ssh && (ssh-keygen -C ${key} -f ${key} -t rsa -b 4096)


