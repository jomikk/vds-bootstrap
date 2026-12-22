#!/usr/bin/env bash

# Quick outbound internet reachability check via TCP (3-second timeout)
# /dev/tcp/${ip}/${port}: built-in Bash pseudo-device for opening a TCP connection
{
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

  HAS_INTERNET=false
  for entry in "${DNS_SERVERS[@]}"; do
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
