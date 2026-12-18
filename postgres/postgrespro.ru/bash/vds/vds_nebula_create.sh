#!/usr/bin/env bash
set -euo pipefail

# --- Параметры подключения к OpenNebula XML-RPC API ---
ONE_XMLRPC="http://one.d.postgrespro.ru:2633/RPC2"
ONE_AUTH="i.mikhaylovskiy:\$EnterVPN123456"

# --- Параметры создаваемой ВМ ---
TEMPLATE_ID="504"
VM_NAME="test-create-by-api-deb-13"
CPU_COUNT="2"
VCPU_COUNT="2"
MEMORY_MB="8192"

# Публичный ключ доступа для ВМ
SSH_PUB_KEY_FILE="${HOME}/.ssh/id-ed25519-jomikk-vds.pub"

# Путь к локальной папке с вашими скриптами vds-bootstrap
BOOTSTRAP_DIR="${BOOTSTRAP_DIR:-${HOME}/vds-bootstrap}"

if [[ ! -f "${SSH_PUB_KEY_FILE}" ]]; then
  echo "[Error] SSH public key not found: ${SSH_PUB_KEY_FILE}" >&2
  exit 1
fi

if [[ ! -d "${BOOTSTRAP_DIR}" ]]; then
  echo "[Error] Local vds-bootstrap directory not found: ${BOOTSTRAP_DIR}" >&2
  exit 1
fi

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

# 3. Вызываем метод XML-RPC API: one.template.instantiate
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
