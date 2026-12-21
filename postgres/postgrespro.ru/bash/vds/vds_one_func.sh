#!/usr/bin/env bash


# Usage: _request_raw_one xml_rpc_request
#
# Transport layer for OpenNebula XML-RPC API calls.
# Accepts an XML payload string, retries transient curl network errors,
# validates HTTP 200 and XML-RPC <boolean>1</boolean> status, and sets
# the 'response' variable for caller functions.
_request_raw_one() {
  if [[ -z "${1:-}" ]]; then
    echo "[Error] : _request_raw_one : xml_rpc_request argument is required." >&2
    return 1
  fi

  local payload="$1"
  local one_xmlrpc="http://one.d.postgrespro.ru:2633/RPC2"
  local attempt=0
  local max_attempts=12

  unset response

  for ((attempt = 1; attempt <= max_attempts; attempt++)); do
    local raw_output=""
    local curl_rc=0

    # Execute the HTTP POST request and append the HTTP status code as the last line
    raw_output="$(curl -sS --connect-timeout 5 --max-time 15 \
      -H "Content-Type: text/xml" \
      -w '\n%{http_code}' \
      -d "${payload}" \
      "${one_xmlrpc}" 2>&1)" || curl_rc=$?

    if [[ "${curl_rc}" -ne 0 ]]; then
      echo "[Warn] (attempt ${attempt}/${max_attempts}) curl failed (rc=${curl_rc}): ${raw_output}" >&2
      sleep 5
      continue
    fi

    # Extract the HTTP status code (last line) and the XML response body
    local http_code="${raw_output##*$'\n'}"
    local body="${raw_output%$'\n'*}"

    if [[ "${http_code}" != "200" ]]; then
      echo "[Error] HTTP error ${http_code} from ${one_xmlrpc}:" >&2
      echo "${body}" >&2
      return 1
    fi

    # Validate the OpenNebula XML-RPC status (<boolean>1</boolean> indicates success)
    if ! grep -q '<boolean>1</boolean>' <<< "${body}"; then
      local xml_err
      xml_err="$(sed -nE 's/.*<string>([^<]+)<\/string>.*/\1/p' <<< "${body}" | head -n 1)"
      echo "[Error] OpenNebula API error: ${xml_err:-unknown error}" >&2
      return 1
    fi

    response="${body}"
    return 0
  done

  echo "[Error] Failed after ${max_attempts} attempts (${one_xmlrpc})" >&2
  return 1
}


# Usage: one_info_list_temp
#
# Fetches and displays a formatted table of available OpenNebula VM templates
# (ID, owner, CPU, memory, and template name) via the one.templatepool.info API.
one_info_list_temp() {
  echo "[Info] Requesting list of VM templates..."

  local one_auth_file="${HOME}/.token_one"

  if [[ ! -f "${one_auth_file}" ]]; then
    echo "[Error] File of auth ONE not found." >&2
    return 1
  fi

  local one_auth
  one_auth="$(<"${one_auth_file}")"

  local xml_rpc_request
  xml_rpc_request=$(cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<methodCall>
  <methodName>one.templatepool.info</methodName>
  <params>
    <param><value><string>${one_auth}</string></value></param>
    <param><value><int>-2</int></value></param>
    <param><value><int>-1</int></value></param>
    <param><value><int>-1</int></value></param>
  </params>
</methodCall>
EOF
)

  local response=""
  _request_raw_one "${xml_rpc_request}" || return 1

  # Extract the inner template pool XML (xmllint automatically decodes &lt; and &gt;)
  local xml_pool
  xml_pool="$(xmllint --xpath 'string(//param/value/array/data/value[2]/string)' - <<< "${response}")"

  local count
  count="$(xmllint --xpath 'count(/VMTEMPLATE_POOL/VMTEMPLATE)' - <<< "${xml_pool}")"

  printf "%-6s %-14s %-6s %-9s %s\n" "ID" "USER" "CPU" "MEM(MB)" "NAME"
  echo "---------------------------------------------------------------------------"

  if [[ "${count}" -eq 0 ]]; then
    echo "[Info] No templates found."
    return 0
  fi

  local i
  for ((i = 1; i <= count; i++)); do
    local id uname name cpu mem
    id="$(xmllint --xpath "string(/VMTEMPLATE_POOL/VMTEMPLATE[${i}]/ID)" - <<< "${xml_pool}")"
    uname="$(xmllint --xpath "string(/VMTEMPLATE_POOL/VMTEMPLATE[${i}]/UNAME)" - <<< "${xml_pool}")"
    name="$(xmllint --xpath "string(/VMTEMPLATE_POOL/VMTEMPLATE[${i}]/NAME)" - <<< "${xml_pool}")"
    cpu="$(xmllint --xpath "string(/VMTEMPLATE_POOL/VMTEMPLATE[${i}]/TEMPLATE/CPU)" - <<< "${xml_pool}")"
    mem="$(xmllint --xpath "string(/VMTEMPLATE_POOL/VMTEMPLATE[${i}]/TEMPLATE/MEMORY)" - <<< "${xml_pool}")"

    printf "%-6s %-14s %-6s %-9s %s\n" \
      "${id:--}" "${uname:--}" "${cpu:--}" "${mem:--}" "${name:--}"
  done

  return 0
}


# Usage: one_info_list_vm
#
# Fetches and displays a formatted table of the current user's OpenNebula VMs
# (ID, lifecycle state, CPU, memory, IP addresses, and VM name) via the
# one.vmpool.info XML-RPC API.
one_info_list_vm() {
  echo "[Info] Requesting list of VMs..."

  local one_auth_file="${HOME}/.token_one"

  if [[ ! -f "${one_auth_file}" ]]; then
    echo "[Error] File of auth ONE not found." >&2
    return 1
  fi

  local one_auth
  one_auth="$(<"${one_auth_file}")"

  local xml_rpc_request
  xml_rpc_request=$(cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<methodCall>
  <methodName>one.vmpool.info</methodName>
  <params>
    <param><value><string>${one_auth}</string></value></param>
    <param><value><int>-3</int></value></param>
    <param><value><int>-1</int></value></param>
    <param><value><int>-1</int></value></param>
    <param><value><int>-1</int></value></param>
  </params>
</methodCall>
EOF
)

  local response=""
  _request_raw_one "${xml_rpc_request}" || return 1

  # Extract the inner VM pool XML (xmllint automatically decodes &lt; and &gt;)
  local xml_pool
  xml_pool="$(xmllint --xpath 'string(//param/value/array/data/value[2]/string)' - <<< "${response}")"

  local count
  count="$(xmllint --xpath 'count(/VM_POOL/VM)' - <<< "${xml_pool}")"

  printf "%-7s %-14s %-6s %-9s %-18s %s\n" "ID" "STATE" "CPU" "MEM(MB)" "IP" "NAME"
  echo "---------------------------------------------------------------------------"

  if [[ "${count}" -eq 0 ]]; then
    echo "[Info] No VMs found."
    return 0
  fi

  local -A st_map=(
    [0]="INIT" [1]="PENDING" [2]="HOLD" [3]="ACTIVE" [4]="STOPPED"
    [5]="SUSPENDED" [6]="DONE" [7]="FAILED" [8]="POWEROFF" [9]="UNDEPLOYED"
  )
  local -A lcm_map=(
    [0]="INIT" [1]="PROLOG" [2]="BOOT" [3]="RUNNING" [4]="MIGRATE"
    [5]="SAVE_STOP" [6]="SAVE_SUSPEND" [7]="SAVE_MIGRATE" [12]="SHUTDOWN"
    [16]="UNKNOWN" [17]="HOTPLUG" [18]="SHUTDOWN_POWEROFF"
  )

  local i
  for ((i = 1; i <= count; i++)); do
    local id name st lcm cpu mem ips state_str
    id="$(xmllint --xpath "string(/VM_POOL/VM[${i}]/ID)" - <<< "${xml_pool}")"
    name="$(xmllint --xpath "string(/VM_POOL/VM[${i}]/NAME)" - <<< "${xml_pool}")"
    st="$(xmllint --xpath "string(/VM_POOL/VM[${i}]/STATE)" - <<< "${xml_pool}")"
    lcm="$(xmllint --xpath "string(/VM_POOL/VM[${i}]/LCM_STATE)" - <<< "${xml_pool}")"
    cpu="$(xmllint --xpath "string(/VM_POOL/VM[${i}]/TEMPLATE/CPU)" - <<< "${xml_pool}")"
    mem="$(xmllint --xpath "string(/VM_POOL/VM[${i}]/TEMPLATE/MEMORY)" - <<< "${xml_pool}")"

    # Extract IP addresses from all NIC interfaces and strip CDATA wrappers
    ips="$(xmllint --xpath "/VM_POOL/VM[${i}]/TEMPLATE/NIC/IP/text()" - <<< "${xml_pool}" 2>/dev/null | sed -E 's/<!\[CDATA\[([^]]+)\]\]>/\1/g' | paste -sd ',' - || true)"
    [[ -z "${ips}" ]] && ips="-"

    # Resolve human-readable state (use LCM_STATE when VM is in ACTIVE state 3)
    if [[ "${st}" == "3" ]]; then
      state_str="${lcm:+${lcm_map[${lcm}]:-lcm_${lcm}}}"
      : "${state_str:=UNKNOWN}"
    else
      state_str="${st:+${st_map[${st}]:-st_${st}}}"
      : "${state_str:=UNKNOWN}"
    fi

    printf "%-7s %-14s %-6s %-9s %-18s %s\n" \
      "${id:--}" "${state_str}" "${cpu:--}" "${mem:--}" "${ips}" "${name:--}"
  done

  return 0
}




# Название проекта ONE состоит из двух корней: [O]pen + [Ne]bula = ONE, читается как английское слово - one
# Link - http://one.d.postgrespro.ru
# OpenNebula: Hotplug CPU и памяти : https://confluence.postgrespro.ru/spaces/INF4DEV/pages/402328361
# Служба one-context [open nebula] и все стартовые скрипты START_SCRIPT / START_SCRIPT_BASE64) по умолчанию всегда запускается от root,
# так как нужны права суперпользователя для настройки сети, имени хоста,
# дисков и создания пользователей в системе.
# Служба one-context запускает one-start-script из своей временной рабочей директории /var/lib/one-context/tmp/one-context.XXXXXX/,
# которая может быть удалена, после завершения скрипта.
# Чтобы скрипты сохранились на ВМ после загрузки, необходимо указать явный путь в командах:
# mkdir -p "/root/vds-bootstrap", cd "/root/vds-bootstrap".



# Параметры создаваемой ВМ
TEMPLATE_ID="504"
VM_NAME="test-create-by-api-deb-13"
CPU_COUNT="2"
VCPU_COUNT="2"
MEMORY_MB="8192"



one_create_vm(){

# Данные аутентификации для доступа к api проекта ONE
one_auth_file="${HOME}/.token_one"

# Публичный ключ доступа для ВМ
SSH_PUB_KEY_FILE="${HOME}/.ssh/id-ed25519-jomikk-vds.pub"

# Путь к локальной папке с вашими скриптами vds-bootstrap
BOOTSTRAP_DIR="${ppg}/bash/vds/vds-bootstrap"

if [[ ! -f "${one_auth_file}" ]]; then
  echo "[Error] File of auth ONE not found." >&2
  exit 1
fi

if [[ ! -f "${SSH_PUB_KEY_FILE}" ]]; then
  echo "[Error] SSH public key not found: ${SSH_PUB_KEY_FILE}" >&2
  exit 1
fi

if [[ ! -d "${BOOTSTRAP_DIR}" ]]; then
  echo "[Error] Local vds-bootstrap directory not found: ${BOOTSTRAP_DIR}" >&2
  exit 1
fi

one_auth="$(<"${one_auth_file}")"

SSH_PUB_KEY="$(<"${SSH_PUB_KEY_FILE}")"

# Упаковываем локальные файлы репозитория в tar.gz и кодируем в base64 (без интернета!)
BUNDLE_B64="$(tar -czf - --exclude='.git' -C "${BOOTSTRAP_DIR}" . | base64 -w 0)"


# Формируем стартовый скрипт для выполнения от root при загрузке ВМ
read -r -d '' STARTUP_SCRIPT <<EOF || true
#!/usr/bin/env bash
set -euo pipefail

exec > /var/log/vds-bootstrap-init.log 2>&1

echo "[Info] Starting automated VDS provisioning ..."
echo "[Info] username : pwd -> \$(id -un) : \$(pwd)"

mkdir -p "/root/vds-bootstrap"
cd "/root/vds-bootstrap"

# Распаковываем встроенный архив со скриптами в vds-bootstrap
echo '${BUNDLE_B64}' | base64 -d | tar -xz -C .

chmod +x *.sh

./vds-deb-adduser.sh -U jomikk

echo "[Done] VDS provisioning completed successfully."
EOF

STARTUP_SCRIPT_B64="$(printf '%s' "${STARTUP_SCRIPT}" | base64 -w 0)"

# 2. Формируем дополнительный блок атрибутов шаблона (экранируем XML-спецсимволы)
EXTRA_TEMPLATE=$(cat <<EOF
CPU = "${CPU_COUNT}"
VCPU = "${VCPU_COUNT}"
MEMORY = "${MEMORY_MB}"
CONTEXT = [
  NETWORK = "YES",
  SET_HOSTNAME = "${VM_NAME}",
  SSH_PUBLIC_KEY = "${SSH_PUB_KEY}",
  START_SCRIPT_BASE64 = "${STARTUP_SCRIPT_B64}"
]
EOF
)

# Экранирование &, <, > для вставки внутрь XML-пакета
XML_EXTRA_TEMPLATE="${EXTRA_TEMPLATE//&/&amp;}"
XML_EXTRA_TEMPLATE="${XML_EXTRA_TEMPLATE//</&lt;}"
XML_EXTRA_TEMPLATE="${XML_EXTRA_TEMPLATE//>/&gt;}"

# Url подключения к ONE XML-RPC API ---
ONE_XMLRPC="http://one.d.postgrespro.ru:2633/RPC2"

# Вызываем метод XML-RPC API: one.template.instantiate

XML_PAYLOAD=$(cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<methodCall>
  <methodName>one.template.instantiate</methodName>
  <params>
    <param><value><string>${one_auth}</string></value></param>
    <param><value><int>${TEMPLATE_ID}</int></value></param>
    <param><value><string>${VM_NAME}</string></value></param>
    <param><value><boolean>0</boolean></value></param>
    <param><value><string>${XML_EXTRA_TEMPLATE}</string></value></param>
    <param><value><boolean>0</boolean></value></param>
  </params>
</methodCall>
EOF
)

echo "[Info] Instantiating template ${TEMPLATE_ID} as '${VM_NAME}'..."
response="$(curl -fsS -H "Content-Type: text/xml" -d "${XML_PAYLOAD}" "${ONE_XMLRPC}")"

# Проверяем успешность ответа (<boolean>1</boolean>) и извлекаем vm_id
if ! grep -q '<boolean>1</boolean>' <<< "${response}"; then
  echo "[Error] OpenNebula API returned an error:" >&2
  echo "${response}" >&2
  exit 1
fi

vm_id="$(sed -nE 's/.*<int>([0-9]+)<\/int>.*/\1/p' <<< "${response}" | head -n 1)"
echo "[OK] Created VM '${VM_NAME}' with ID: ${vm_id}"
}



one_check_vm() {
  if [[ -z "${1:-}" ]]; then
    echo "[Error] vm_id argument is required." >&2
    return 1
  fi

  local vm_id="$1"
  local one_auth_file="${HOME}/.token_one"

  if [[ ! -r "${one_auth_file}" ]]; then
    echo "[Error] File of auth ONE not found." >&2
    return 1
  fi

  local one_auth
  one_auth="$(<"${one_auth_file}")"

  local xml_rpc_request
  xml_rpc_request=$(cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<methodCall>
  <methodName>one.vm.info</methodName>
  <params>
    <param><value><string>${one_auth}</string></value></param>
    <param><value><int>${vm_id}</int></value></param>
  </params>
</methodCall>
EOF
)

  echo "[Info] Check for VM ${vm_id} to get RUNNING state..."

  local poll=0
  local max_polls=120
  for ((poll = 1; poll <= max_polls; poll++)); do
    local response=""
    _request_raw_one "${xml_rpc_request}" || return 1

    local vm_state
    local lcm_state
    vm_state="$(grep -oE '&lt;STATE&gt;[0-9]+&lt;/STATE&gt;' <<< "${response}" | grep -oE '[0-9]+' || true)"
    lcm_state="$(grep -oE '&lt;lcm_state&gt;[0-9]+&lt;/lcm_state&gt;' <<< "${response}" | grep -oE '[0-9]+' || true)"

    if [[ "${vm_state}" == "3" && "${lcm_state}" == "3" ]]; then
      local vm_ip
      vm_ip="$(grep -oE '&lt;IP&gt;&lt;!\[CDATA\[[^]]+\]\]&gt;&lt;/IP&gt;' <<< "${response}" | sed -E 's/.*\[CDATA\[([^]]+)\]\].*/\1/' | paste -sd ',' -)"
      echo "[Ready] (attempt ${poll}/${max_polls}) VM ${vm_id} is RUNNING. IP address(es): ${vm_ip:-N/A}"
      return 0
    elif [[ "${vm_state}" == "6" || "${vm_state}" == "7" ]]; then
      echo "[Error] VM ${vm_id} entered failed/done state (STATE=${vm_state})." >&2
      return 1
    fi

    sleep 5
  done

  echo "[Error] VM ${vm_id} did not reach RUNNING state after ${max_polls} checks." >&2
  return 1
}


