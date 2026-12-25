#!/usr/bin/env bash
set -euo pipefail

#
# Script: vds_check_pkg.sh
# Description: Detects the system package manager (APT or DNF) and verifies
#              network reachability of all configured HTTP/HTTPS repositories.
#              Uses curl for HTTP checks with a /dev/tcp fallback.

# Helper function to verify reachability of extracted repository URLs
check_repo_urls() {
  local pkg_mgr="$1"
  shift
  local repo_urls=("$@")

  if [[ ${#repo_urls[@]} -eq 0 ]]; then
    echo "[Warn] No HTTP/HTTPS ${pkg_mgr} repository URLs found."
    return 0
  fi

  # Calculate max URL length for clean column alignment (minimum 35)
  local max_len=35
  local u
  for u in "${repo_urls[@]}"; do
    [[ ${#u} -gt ${max_len} ]] && max_len=${#u}
  done

  local all_repos_ok=true
  local url proto host_port host port

  for url in "${repo_urls[@]}"; do
    proto="${url%%://*}"
    host_port="${url#*://}"
    host="${host_port%%:*}"
    port="${host_port#*:}"
    if [[ "${port}" == "${host_port}" ]]; then
      [[ "${proto}" == "https" ]] && port=443 || port=80
    fi

    if command -v curl >/dev/null 2>&1; then
      # Use HEAD (-I) with --max-time so slow anti-bot pages don't hang after connect
      if curl -sI -o /dev/null --connect-timeout 5 --max-time 8 "${url}"; then
        printf "[OK]   %-${max_len}s  (%s repository reachable)\n" "${url}" "${pkg_mgr}"
      else
        printf "[FAIL] %-${max_len}s  (%s repository unreachable)\n" "${url}" "${pkg_mgr}"
        all_repos_ok=false
      fi
    else
      if timeout 5 bash -c "cat < /dev/null > /dev/tcp/${host}/${port}" 2>/dev/null; then
        printf "[OK]   %-${max_len}s  (%s repository TCP port %s open)\n" "${url}" "${pkg_mgr}" "${port}"
      else
        printf "[FAIL] %-${max_len}s  (%s repository TCP port %s closed)\n" "${url}" "${pkg_mgr}" "${port}"
        all_repos_ok=false
      fi
    fi
  done

  if [[ "${all_repos_ok}" == "true" ]]; then
    echo "[Info] All configured ${pkg_mgr} repositories are reachable."
  else
    echo "[Warn] One or more ${pkg_mgr} repositories are unreachable."
  fi
}

if command -v apt-get >/dev/null 2>&1; then
  echo -e "[Info] Checking configured APT repositories..."

  # Extract unique base repository URLs from APT configuration
  mapfile -t REPO_URLS < <(
    apt-get --print-uris -y update -dd 2>/dev/null \
      | sed -nE "s|^'(https?://[^/']+).*|\1|p" \
      | sort -u
  )

  check_repo_urls "APT" "${REPO_URLS[@]}"

elif command -v dnf >/dev/null 2>&1; then
  echo -e "[Info] Checking configured DNF repositories..."

  # Extract unique base repository URLs from active DNF repos (supports DNF4 and DNF5)
  mapfile -t REPO_URLS < <(
    dnf repoinfo --enabled 2>/dev/null \
      | grep -Ei '^[[:space:]]*(Repo-)?(Base ?URL|Metalink|Mirrors?)[[:space:]]*:' \
      | sed -nE 's#.*(https?://[^/[:space:]]+).*#\1#p' \
      | sort -u
  )

  # echo "[Debug] Extracted REPO_URLS (${#REPO_URLS[@]}): ${REPO_URLS[*]}"

  check_repo_urls "DNF" "${REPO_URLS[@]}"

else
  echo -e "[Info] Neither APT nor DNF package manager found, skipping repository check."
fi
