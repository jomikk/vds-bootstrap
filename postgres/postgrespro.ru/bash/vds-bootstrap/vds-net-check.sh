#!/usr/bin/env bash

# Quick outbound internet reachability check via TCP (3-second timeout)
# /dev/tcp/${ip}/${port}: built-in Bash pseudo-device for opening a TCP connection
{
  CHECK_IPS=(
    "1.1.1.1:443|Cloudflare (Global, Anycast)"
    "8.8.8.8:443|Google Public DNS (Global, backup)"
    "77.88.8.8:443|Yandex DNS (RU, primary)"
    "77.88.8.1:443|Yandex DNS (RU, secondary)"
    "193.0.14.129:53|K-Root RIPE NCC (Root DNS, local nodes in RU)"
  )

  HAS_INTERNET=false
  for entry in "${CHECK_IPS[@]}"; do
    target="${entry%%|*}"
    desc="${entry#*|}"
    ip="${target%%:*}"
    port="${target#*:}"

    # Alternative without external 'cat' process:
    # if timeout 3 bash -c "exec 3<>/dev/tcp/${ip}/${port} && exec 3>&-" 2>/dev/null; then
    if timeout 3 bash -c "cat < /dev/null > /dev/tcp/${ip}/${port}" 2>/dev/null; then
      printf "[OK]   %-18s (%s)\n" "${target}" "${desc}"
      HAS_INTERNET=true
      # Uncomment 'break' below to stop immediately after the first reachable host
      # break
    else
      printf "[FAIL] %-18s (%s)\n" "${target}" "${desc}"
    fi
  done

  if [[ "${HAS_INTERNET}" == "true" ]]; then
    echo "[Info] Outbound internet access is available."
  else
    echo "[Warn] No outbound internet access (offline mode)."
  fi
}
