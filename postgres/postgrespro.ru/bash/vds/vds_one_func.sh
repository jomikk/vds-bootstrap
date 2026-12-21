#!/usr/bin/env bash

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



one_info_list_temp(){

ONE_AUTH_FILE="${HOME}/.token_one"

if [[ ! -f "${ONE_AUTH_FILE}" ]]; then
  echo "[Error] File of auth ONE not found." >&2
  return 1
fi

ONE_AUTH="$(<"${ONE_AUTH_FILE}")"

echo "[Info] Requesting list of VM templates..."

ONE_XMLRPC="http://one.d.postgrespro.ru:2633/RPC2"

local INFO_PAYLOAD
INFO_PAYLOAD=$(cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<methodCall>
  <methodName>one.templatepool.info</methodName>
  <params>
    <param><value><string>${ONE_AUTH}</string></value></param>
    <param><value><int>-2</int></value></param>
    <param><value><int>-1</int></value></param>
    <param><value><int>-1</int></value></param>
  </params>
</methodCall>
EOF
)

local raw_output=""
local curl_rc=0

# Выполняем запрос и дописываем HTTP-статус последней строкой
raw_output="$(curl -sS --connect-timeout 5 --max-time 15 \
  -H "Content-Type: text/xml" \
  -w '\n%{http_code}' \
  -d "${INFO_PAYLOAD}" \
  "${ONE_XMLRPC}" 2>&1)" || curl_rc=$?

if [[ "${curl_rc}" -ne 0 ]]; then
  echo "[Error] curl failed (rc=${curl_rc}): ${raw_output}" >&2
  return 1
fi

# Отделяем HTTP-код (последняя строка) и тело ответа XML
local http_code="${raw_output##*$'\n'}"
local RESPONSE="${raw_output%$'\n'*}"

if [[ "${http_code}" != "200" ]]; then
  echo "[Error] HTTP error ${http_code} from ${ONE_XMLRPC}:" >&2
  echo "${RESPONSE}" >&2
  return 1
fi

# Проверяем XML-RPC статус ответа OpenNebula (<boolean>1</boolean> = успех)
if ! grep -q '<boolean>1</boolean>' <<< "${RESPONSE}"; then
  local xml_err
  xml_err="$(sed -nE 's/.*<string>([^<]+)<\/string>.*/\1/p' <<< "${RESPONSE}" | head -n 1)"
  echo "[Error] OpenNebula API error (one.templatepool.info): ${xml_err:-unknown error}" >&2
  return 1
fi

# Декодируем XML-сущности и выводим таблицу шаблонов
# sed -e 's/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g; s/&quot;/"/g' <<< "${RESPONSE}"
# sed -e 's/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g' <<< "${RESPONSE}" | xmllint --format -

# Извлекаем внутренний XML пула шаблонов (xmllint сам декодирует &lt; и &gt;)
local POOL_XML
POOL_XML="$(xmllint --xpath 'string(//param/value/array/data/value[2]/string)' - <<< "${RESPONSE}")"

local count
count="$(xmllint --xpath 'count(/VMTEMPLATE_POOL/VMTEMPLATE)' - <<< "${POOL_XML}")"

printf "%-6s %-14s %-6s %-9s %s\n" "ID" "USER" "CPU" "MEM(MB)" "NAME"
echo "---------------------------------------------------------------------------"

if [[ "${count}" -eq 0 ]]; then
  echo "[Info] No templates found."
  return 0
fi

local i
for ((i = 1; i <= count; i++)); do
  local id uname name cpu mem
  id="$(xmllint --xpath "string(/VMTEMPLATE_POOL/VMTEMPLATE[${i}]/ID)" - <<< "${POOL_XML}")"
  uname="$(xmllint --xpath "string(/VMTEMPLATE_POOL/VMTEMPLATE[${i}]/UNAME)" - <<< "${POOL_XML}")"
  name="$(xmllint --xpath "string(/VMTEMPLATE_POOL/VMTEMPLATE[${i}]/NAME)" - <<< "${POOL_XML}")"
  cpu="$(xmllint --xpath "string(/VMTEMPLATE_POOL/VMTEMPLATE[${i}]/TEMPLATE/CPU)" - <<< "${POOL_XML}")"
  mem="$(xmllint --xpath "string(/VMTEMPLATE_POOL/VMTEMPLATE[${i}]/TEMPLATE/MEMORY)" - <<< "${POOL_XML}")"

  printf "%-6s %-14s %-6s %-9s %s\n" \
    "${id:--}" "${uname:--}" "${cpu:--}" "${mem:--}" "${name:--}"
done

return 0
}


one_info_list_vm(){

ONE_AUTH_FILE="${HOME}/.token_one"

if [[ ! -f "${ONE_AUTH_FILE}" ]]; then
  echo "[Error] File of auth ONE not found." >&2
  return 1
fi

ONE_AUTH="$(<"${ONE_AUTH_FILE}")"

echo "[Info] Requesting list of VMs..."

ONE_XMLRPC="http://one.d.postgrespro.ru:2633/RPC2"

local INFO_PAYLOAD
INFO_PAYLOAD=$(cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<methodCall>
  <methodName>one.vmpool.info</methodName>
  <params>
    <param><value><string>${ONE_AUTH}</string></value></param>
    <param><value><int>-3</int></value></param>
    <param><value><int>-1</int></value></param>
    <param><value><int>-1</int></value></param>
    <param><value><int>-1</int></value></param>
  </params>
</methodCall>
EOF
)

local raw_output=""
local curl_rc=0

# Выполняем запрос и дописываем HTTP-статус последней строкой
raw_output="$(curl -sS --connect-timeout 5 --max-time 15 \
  -H "Content-Type: text/xml" \
  -w '\n%{http_code}' \
  -d "${INFO_PAYLOAD}" \
  "${ONE_XMLRPC}" 2>&1)" || curl_rc=$?

if [[ "${curl_rc}" -ne 0 ]]; then
  echo "[Error] curl failed (rc=${curl_rc}): ${raw_output}" >&2
  return 1
fi

# Отделяем HTTP-код (последняя строка) и тело ответа XML
local http_code="${raw_output##*$'\n'}"
local RESPONSE="${raw_output%$'\n'*}"

if [[ "${http_code}" != "200" ]]; then
  echo "[Error] HTTP error ${http_code} from ${ONE_XMLRPC}:" >&2
  echo "${RESPONSE}" >&2
  return 1
fi

# Проверяем XML-RPC статус ответа OpenNebula (<boolean>1</boolean> = успех)
if ! grep -q '<boolean>1</boolean>' <<< "${RESPONSE}"; then
  local xml_err
  xml_err="$(sed -nE 's/.*<string>([^<]+)<\/string>.*/\1/p' <<< "${RESPONSE}" | head -n 1)"
  echo "[Error] OpenNebula API error (one.vmpool.info): ${xml_err:-unknown error}" >&2
  return 1
fi

# Декодируем XML-сущности и выводим таблицу ВМ
# sed -e 's/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g; s/&quot;/"/g' <<< "${RESPONSE}"

local POOL_XML
POOL_XML="$(xmllint --xpath 'string(//param/value/array/data/value[2]/string)' - <<< "${RESPONSE}")"

local count
count="$(xmllint --xpath 'count(/VM_POOL/VM)' - <<< "${POOL_XML}")"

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
  id="$(xmllint --xpath "string(/VM_POOL/VM[${i}]/ID)" - <<< "${POOL_XML}")"
  name="$(xmllint --xpath "string(/VM_POOL/VM[${i}]/NAME)" - <<< "${POOL_XML}")"
  st="$(xmllint --xpath "string(/VM_POOL/VM[${i}]/STATE)" - <<< "${POOL_XML}")"
  lcm="$(xmllint --xpath "string(/VM_POOL/VM[${i}]/LCM_STATE)" - <<< "${POOL_XML}")"
  cpu="$(xmllint --xpath "string(/VM_POOL/VM[${i}]/TEMPLATE/CPU)" - <<< "${POOL_XML}")"
  mem="$(xmllint --xpath "string(/VM_POOL/VM[${i}]/TEMPLATE/MEMORY)" - <<< "${POOL_XML}")"

  # Собираем все IP-адреса из всех сетевых интерфейсов NIC
  ips="$(xmllint --xpath "/VM_POOL/VM[${i}]/TEMPLATE/NIC/IP/text()" - <<< "${POOL_XML}" 2>/dev/null | sed -E 's/<!\[CDATA\[([^]]+)\]\]>/\1/g' | paste -sd ',' - || true)"
  [[ -z "${ips}" ]] && ips="-"

  if [[ "${st}" == "3" ]]; then
    state_str="${lcm_map[${lcm}]:-LCM_${lcm}}"
  else
    state_str="${st_map[${st}]:-ST_${st}}"
  fi

  printf "%-7s %-14s %-6s %-9s %-18s %s\n" \
    "${id:--}" "${state_str}" "${cpu:--}" "${mem:--}" "${ips}" "${name:--}"
done

return 0
}




# Параметры создаваемой ВМ
TEMPLATE_ID="504"
VM_NAME="test-create-by-api-deb-13"
CPU_COUNT="2"
VCPU_COUNT="2"
MEMORY_MB="8192"



one_create_vm(){

# Данные аутентификации для доступа к api проекта ONE
ONE_AUTH_FILE="${HOME}/.token_one"

# Публичный ключ доступа для ВМ
SSH_PUB_KEY_FILE="${HOME}/.ssh/id-ed25519-jomikk-vds.pub"

# Путь к локальной папке с вашими скриптами vds-bootstrap
BOOTSTRAP_DIR="${ppg}/bash/vds/vds-bootstrap"

if [[ ! -f "${ONE_AUTH_FILE}" ]]; then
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

ONE_AUTH="$(<"${ONE_AUTH_FILE}")"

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
    <param><value><string>${ONE_AUTH}</string></value></param>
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
RESPONSE="$(curl -fsS -H "Content-Type: text/xml" -d "${XML_PAYLOAD}" "${ONE_XMLRPC}")"

# Проверяем успешность ответа (<boolean>1</boolean>) и извлекаем VM_ID
if ! grep -q '<boolean>1</boolean>' <<< "${RESPONSE}"; then
  echo "[Error] OpenNebula API returned an error:" >&2
  echo "${RESPONSE}" >&2
  exit 1
fi

VM_ID="$(sed -nE 's/.*<int>([0-9]+)<\/int>.*/\1/p' <<< "${RESPONSE}" | head -n 1)"
echo "[OK] Created VM '${VM_NAME}' with ID: ${VM_ID}"
}


one_check_vm(){

if [[ -z "${1:-}" ]]; then
  echo "[Error] : one_check_vm : VM_ID argument is required." >&2
  return 1
fi

local VM_ID="$1"

ONE_AUTH_FILE="${HOME}/.token_one"

if [[ ! -f "${ONE_AUTH_FILE}" ]]; then
  echo "[Error] File of auth ONE not found." >&2
  return 1
fi

ONE_AUTH="$(<"${ONE_AUTH_FILE}")"

# Ожидаем перехода ВМ в состояние RUNNING (STATE=3, LCM_STATE=3) и выводим IP
echo "[Info] Check for VM ${VM_ID} to get RUNNING state..."

ONE_XMLRPC="http://one.d.postgrespro.ru:2633/RPC2"

local INFO_PAYLOAD
INFO_PAYLOAD=$(cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<methodCall>
  <methodName>one.vm.info</methodName>
  <params>
    <param><value><string>${ONE_AUTH}</string></value></param>
    <param><value><int>${VM_ID}</int></value></param>
  </params>
</methodCall>
EOF
)

local attempt=0
local max_attempts=12
for ((attempt = 1; attempt <= max_attempts; attempt++)); do
  local raw_output=""
  local curl_rc=0

  # Выполняем запрос и дописываем HTTP-статус последней строкой
  raw_output="$(curl -sS --connect-timeout 5 --max-time 15 \
    -H "Content-Type: text/xml" \
    -w '\n%{http_code}' \
    -d "${INFO_PAYLOAD}" \
    "${ONE_XMLRPC}" 2>&1)" || curl_rc=$?

  if [[ "${curl_rc}" -ne 0 ]]; then
    echo "[Warn] (attempt ${attempt}/${max_attempts}) curl failed (rc=${curl_rc}): ${raw_output}" >&2
    sleep 5
    continue
  fi

  # Отделяем HTTP-код (последняя строка) и тело ответа XML
  local http_code="${raw_output##*$'\n'}"
  local RESPONSE="${raw_output%$'\n'*}"

  if [[ "${http_code}" != "200" ]]; then
    echo "[Error] HTTP error ${http_code} from ${ONE_XMLRPC}:" >&2
    echo "${RESPONSE}" >&2
    return 1
  fi

  # Проверяем XML-RPC статус ответа OpenNebula (<boolean>1</boolean> = успех)
  if ! grep -q '<boolean>1</boolean>' <<< "${RESPONSE}"; then
    local xml_err
    xml_err="$(sed -nE 's/.*<string>([^<]+)<\/string>.*/\1/p' <<< "${RESPONSE}" | head -n 1)"
    echo "[Error] OpenNebula API error for VM ${VM_ID}: ${xml_err:-unknown error}" >&2
    return 1
  fi

  local VM_STATE
  local LCM_STATE
  VM_STATE="$(grep -oE '&lt;STATE&gt;[0-9]+&lt;/STATE&gt;' <<< "${RESPONSE}" | grep -oE '[0-9]+' || true)"
  LCM_STATE="$(grep -oE '&lt;LCM_STATE&gt;[0-9]+&lt;/LCM_STATE&gt;' <<< "${RESPONSE}" | grep -oE '[0-9]+' || true)"

  if [[ "${VM_STATE}" == "3" && "${LCM_STATE}" == "3" ]]; then
    local VM_IP
    VM_IP="$(grep -oE '&lt;IP&gt;&lt;!\[CDATA\[[^]]+\]\]&gt;&lt;/IP&gt;' <<< "${RESPONSE}" | sed -E 's/.*\[CDATA\[([^]]+)\]\].*/\1/' | paste -sd ',' -)"
    echo "[Ready] (attempt ${attempt}/${max_attempts}) VM ${VM_ID} is RUNNING. IP address(es): ${VM_IP:-N/A}"
    return 0
  elif [[ "${VM_STATE}" == "6" || "${VM_STATE}" == "7" ]]; then
    echo "[Error] VM ${VM_ID} entered failed/done state (STATE=${VM_STATE})." >&2
    return 1
  fi

  sleep 5
done

echo "[Error] Failed after ${max_attempts} attempts (one.vm.info ${ONE_XMLRPC})" >&2
return 1
}




