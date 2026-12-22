#!/usr/bin/env bash
# ==============================================================================
# Usage: vds_access_gitlab.sh <USER@HOST | SSH_ALIAS> [LOCAL_PRIVATE_KEY]
#
# Deploys the GitLab SSH private key to a target VM (~/.ssh/id-ed25519-gitlab-vds),
# configures ~/.ssh/config on the VM (idempotently), and verifies GitLab SSH
# authentication.
#
# Arguments:
#   USER@HOST | SSH_ALIAS - Target VM connection string or ~/.ssh/config alias
#   LOCAL_PRIVATE_KEY     - Path to local private key
#                           (default: ~/.ssh/id-ed25519-gitlab-vds)
#
# Environment overrides (optional):
#   GITLAB_HOST           - GitLab hostname (default: git.postgrespro.ru)
#   REMOTE_KEY_NAME       - Key filename inside remote ~/.ssh (default: id-ed25519-gitlab-vds)
# ==============================================================================
set -euo pipefail

if [[ $# -lt 1 || "$1" == "-h" || "$1" == "--help" ]]; then
  sed -n '/^# Usage:/,/^# ====/p' "$0" | sed '$d; s/^# \{0,1\}//'
  exit 0
fi

TARGET_VM="$1"
LOCAL_KEY="${2:-${HOME}/.ssh/id-ed25519-gitlab-vds}"
GITLAB_HOST="${GITLAB_HOST:-git.postgrespro.ru}"
DEV_SCRIPT="${DEV_SCRIPT:-${ppg}/bash/vds/vds_develop.sh}"

if [[ ! -f "${LOCAL_KEY}" || ! -r "${LOCAL_KEY}" ]]; then
  echo "[Error] Local private key not found or unreadable: ${LOCAL_KEY}" >&2
  exit 1
fi

if [[ ! -f "${DEV_SCRIPT}" || ! -r "${DEV_SCRIPT}" ]]; then
  echo "[Error] Script develop not found or unreadable: ${DEV_SCRIPT}" >&2
  exit 1
fi

echo "[Info] Preparing ~/.ssh directory on '${TARGET_VM}'..."
ssh "${TARGET_VM}" 'mkdir -p ~/.ssh && chmod 700 ~/.ssh'

echo "[Info] Copying '${LOCAL_KEY}' -> '${TARGET_VM}:~/.ssh/'..."
scp -p "${LOCAL_KEY}" "${TARGET_VM}:~/.ssh/"

KEY_NAME="${LOCAL_KEY##*/}"

echo "[Info] 1. Verifying GitLab SSH authentication from '${TARGET_VM}'..."

# GitLab returns exit code 1 on interactive shell denial even when auth succeeds ("Welcome to GitLab")
VERIFY_OUT="$(ssh "${TARGET_VM}" "ssh -i ~/.ssh/${KEY_NAME} -T git@${GITLAB_HOST}" 2>&1 || true)"
echo "${VERIFY_OUT}"

if grep -q "Welcome to GitLab" <<< "${VERIFY_OUT}"; then
  echo "[Done] GitLab SSH access on '${TARGET_VM}' is configured and verified."
else
  echo "[Error] GitLab SSH verification failed on '${TARGET_VM}'." >&2
  exit 1
fi

echo "[Info] Configuring permissions and ~/.ssh/config on '${TARGET_VM}'..."

ssh "${TARGET_VM}" "touch ~/.ssh/config"
ssh "${TARGET_VM}" "echo 'Host ${GITLAB_HOST}' >>  ~/.ssh/config"
ssh "${TARGET_VM}" "echo '  Hostname ${GITLAB_HOST}' >>  ~/.ssh/config"
ssh "${TARGET_VM}" "echo '  IdentityFile ~/.ssh/${KEY_NAME}' >>  ~/.ssh/config"
ssh "${TARGET_VM}" "echo '  IdentitiesOnly yes' >>  ~/.ssh/config"
ssh "${TARGET_VM}" "cat ~/.ssh/config"

echo "[Info] 2. Short verifying GitLab SSH authentication from '${TARGET_VM}'..."

VERIFY_OUT="$(ssh "${TARGET_VM}" "ssh -T git@${GITLAB_HOST}" 2>&1 || true)"
echo "${VERIFY_OUT}"

if grep -q "Welcome to GitLab" <<< "${VERIFY_OUT}"; then
  echo "[Done] GitLab SSH access on '${TARGET_VM}' is configured and verified."
else
  echo "[Error] GitLab SSH verification failed on '${TARGET_VM}'." >&2
  exit 1
fi

echo "[Info] Preparing ~/upload directory on '${TARGET_VM}'..."
ssh "${TARGET_VM}" 'mkdir -p ~/upload && chmod 700 ~/upload'
echo "[Info] Copying '${DEV_SCRIPT}' -> '${TARGET_VM}:~/upload'..."
scp -p "${DEV_SCRIPT}" "${TARGET_VM}:~/upload/"
exit 0
