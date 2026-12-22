#!/usr/bin/env bash
# ==============================================================================
# OpenNebula XML-RPC API Helper Functions
# ==============================================================================
#
# Prerequisites & Security Setup:
#   Per information security requirements, store your OpenNebula authentication
#   token (formatted as 'username:pass') in a hidden file inside your home
#   directory with strict '600' permissions (owner read/write only):
#
#     test -f ~/.token_one || install -m 600 /dev/null ~/.token_one
#     printf '%s' 'username:your_opennebula_pass' > ~/.token_one
#
#   Create ~/.one.conf to configure settings for OpenNebula XML-RPC API calls
#   (the dictionary of required settings is defined in the 'conf_dictionary'
#   array inside '_load_one_config'):
#
#     test -f ~/.one.conf || install -m 600 /dev/null ~/.one.conf
#
# Security Note on Token Handling:
#   - Avoid using 'export ONE_AUTH=...' in your environment: exported variables
#     are inherited by all child processes and exposed via 'ps e' and
#     '/proc/<pid>/environ'.
#   - Instead, functions in this file read '~/.token_one' on demand into a local
#     shell variable (e.g., local one_auth="$(<"${HOME}/.token_one")") so the
#     secret stays scoped to the current function call and is never leaked to
#     child process environments.
#   - Note that '~/.bashrc' is only loaded for interactive non-login shells;
#     standalone scripts or cron jobs must read '~/.token_one' directly.
# ==============================================================================


# Usage: _load_one_config
#
# Loads OpenNebula client configuration from ~/.one.conf (or $ONE_CONF_FILE),
# applies fallback defaults for optional timeouts, and validates that all
# required configuration variables are set and non-empty.
#
# Returns:
#   0 if all required variables are present, 1 if any required setting is missing.
_load_one_config() {
  local conf_file="${ONE_CONF_FILE:-${HOME}/.one.conf}"

  # Load user config if present
  if [[ -f "${conf_file}" && -r "${conf_file}" ]]; then
    # shellcheck disable=SC1090
    source "${conf_file}"
  fi

  # Apply fallback defaults if not set in ~/.one.conf or environment
  : "${ONE_CONNECT_TIMEOUT:=2}"
  : "${ONE_MAX_TIME:=10}"

  # Validate that all required configuration variables are defined and non-empty
  local -a conf_dictionary=(
    "ONE_XMLRPC"
    "ONE_CONNECT_TIMEOUT"
    "ONE_MAX_TIME"
  )

  local -a missing_vars=()
  local var
  for var in "${conf_dictionary[@]}"; do
    if [[ -z "${!var:-}" ]]; then
      missing_vars+=("${var}")
    fi
  done

  if [[ ${#missing_vars[@]} -gt 0 ]]; then
    echo "[Error] : _load_one_config : Missing required setting(s) in '${conf_file}': ${missing_vars[*]}" >&2
    return 1
  fi

  return 0
}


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

  _load_one_config || return 1

  local payload="$1"
  local one_xmlrpc=${ONE_XMLRPC}
  local one_connect_timeout=${ONE_CONNECT_TIMEOUT}
  local one_max_time=${ONE_MAX_TIME}

  unset response

  local attempt=0
  local max_attempts=12

  for ((attempt = 1; attempt <= max_attempts; attempt++)); do
    local raw_output=""
    local curl_rc=0

    # Execute the HTTP POST request and append the HTTP status code as the last line
    raw_output="$(curl -sS --connect-timeout ${one_connect_timeout} --max-time ${one_max_time} \
      -H "Content-Type: text/xml" \
      -w '\n%{http_code}' \
      -d "${payload}" \
      "${one_xmlrpc}" 2>&1)" || curl_rc=$?

    if [[ "${curl_rc}" -ne 0 ]]; then
      echo "[Warn] (attempt ${attempt}/${max_attempts}) curl failed (rc=${curl_rc}): ${raw_output}" >&2
      sleep ${one_connect_timeout}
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

    # Debug
    # sed -e 's/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g' <<< "${payload}" | xmllint --format -
    # sed -e 's/&lt;/</g; s/&gt;/>/g; s/&amp;/\&/g' <<< "${body}" | xmllint --format -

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


# Usage: one_create_vm PROFILE_ENV_FILE
#
# Instantiates a new OpenNebula VM from a template using settings loaded from
# the specified profile (.env) file, bundling local 'vds-bootstrap' scripts as
# a base64 payload into START_SCRIPT_BASE64 for offline provisioning.
#
# Arguments:
#   PROFILE_ENV_FILE - Path to the .env profile file (e.g., ./profiles/deb13.env).
#
# Returns:
#   0 on success, 1 on missing/invalid profile file or API failure.
one_create_vm() {
  # Settings for VM creation by profile
  # ------------------------------------------------------------------------------
  if [[ -z "${1:-}" ]]; then
    echo "[Error] : one_create_vm : Path to profile .env file is required (e.g., one_create_vm ./profiles/deb13.env)." >&2
    return 1
  fi

  local profile_file="$1"
  if [[ ! -f "${profile_file}" || ! -r "${profile_file}" ]]; then
    echo "[Error] : one_create_vm : Profile file not found or unreadable: ${profile_file}" >&2
    return 1
  fi

  local one_auth_file="${HOME}/.token_one"

  # Pre-declare local variables so sourced profile settings stay scoped to this function
  local template_id="" vm_name="" cpu_count="" vcpu_count="" memory_mb=""
  local vds_user="" adduser_script="" ssh_pub_key_file="" bootstrap_dir=""

  # Load profile overrides
  # shellcheck disable=SC1090
  source "${profile_file}"

  # Support uppercase variable names if used inside the .env file
  template_id="${TEMPLATE_ID:-${template_id}}"
  vm_name="${VM_NAME:-${vm_name}}"
  cpu_count="${CPU_COUNT:-${cpu_count}}"
  vcpu_count="${VCPU_COUNT:-${vcpu_count}}"
  memory_mb="${MEMORY_MB:-${memory_mb}}"
  vds_user="${VDS_USER:-${vds_user}}"
  adduser_script="${ADDUSER_SCRIPT:-${adduser_script}}"
  ssh_pub_key_file="${SSH_PUB_KEY_FILE:-${ssh_pub_key_file}}"
  bootstrap_dir="${BOOTSTRAP_DIR:-${bootstrap_dir}}"

  # Apply fail-fast defensive pattern to catch missing required settings
  : "${template_id:=-1}"
  : "${vm_name:=noname}"
  : "${cpu_count:=2}"
  : "${vcpu_count:=${cpu_count}}"
  : "${memory_mb:=8192}"
  : "${vds_user:=noname}"
  : "${adduser_script:=}"
  : "${one_auth_file:=}"
  : "${ssh_pub_key_file:=}"
  : "${bootstrap_dir:=}"

#  # Debian/Ubuntu
#  # --------------
#    # Target VM parameters
#    local template_id="504"
#    local vm_name="jomikk-deb-13-node-1"
#    local cpu_count="2"
#    local vcpu_count="2"
#    local memory_mb="8192"
#    local vds_user="jomikk"
#
#    # OS-specific user provisioning script inside bootstrap_dir
#    local adduser_script="vds-deb-adduser.sh"
#
#    # Authentication token file for OpenNebula API access
#    local one_auth_file="${HOME}/.token_one"
#
#    # Public SSH key to inject into the VM
#    local ssh_pub_key_file="${HOME}/.ssh/id-ed25519-jomikk-vds.pub"
#
#    # Local path to the vds-bootstrap scripts directory
#    local bootstrap_dir="${ppg}/bash/vds/vds-bootstrap"

  # Create VM
  # ------------------------------------------------------------------------------
  if [[ ! -f "${one_auth_file}" ]]; then
    echo "[Error] File of auth ONE not found: ${one_auth_file}" >&2
    return 1
  fi

  if [[ ! -f "${ssh_pub_key_file}" ]]; then
    echo "[Error] SSH public key not found: ${ssh_pub_key_file}" >&2
    return 1
  fi

  if [[ ! -d "${bootstrap_dir}" ]]; then
    echo "[Error] Local vds-bootstrap directory not found: ${bootstrap_dir}" >&2
    return 1
  fi

  if [[ ! -f "${bootstrap_dir}/${adduser_script}" ]]; then
    echo "[Error] Provisioning script not found: ${bootstrap_dir}/${adduser_script}" >&2
    return 1
  fi

  local one_auth
  one_auth="$(<"${one_auth_file}")"

  local ssh_pub_key
  ssh_pub_key="$(<"${ssh_pub_key_file}")"

  # Archive local repository files into tar.gz and encode as base64 (offline bundle)
  local bundle_b64
  bundle_b64="$(tar -czf - --exclude='.git' -C "${bootstrap_dir}" . | base64 -w 0)"

  # Build startup script executed as root on first VM boot
  # Build startup script executed as root on first VM boot
  local startup_script
  read -r -d '' startup_script <<EOF || true
#!/usr/bin/env bash
set -euo pipefail

exec > /var/log/vds-bootstrap-init.log 2>&1

export HOME="\${HOME:-/root}"
echo "[Info] Starting automated VDS provisioning ..."
echo "[Info] username : pwd -> \$(id -un) : \$(pwd)"

mkdir -p "/root/vds-bootstrap"
cd "/root/vds-bootstrap"

# Unpack embedded scripts archive into /root/vds-bootstrap
echo '${bundle_b64}' | base64 -d | tar -xz -C .

chmod +x *.sh

# Create user, configure SSH key access, and harden sshd
./"${adduser_script}" -U "${vds_user}"

# Verify that the target user exists, then copy vds-bootstrap into their home directory
if id -u "${vds_user}" >/dev/null 2>&1; then
  user_home="\$(getent passwd "${vds_user}" | cut -d: -f6)"
  target_dir="\${user_home}/vds-bootstrap"

  echo "[Info] Copying vds-bootstrap scripts to \${target_dir} ..."
  mkdir -p "\${target_dir}"
  cp -a /root/vds-bootstrap/. "\${target_dir}/"

  # Set recursive ownership to the target user and ensure all shell scripts are executable
  chown -R "${vds_user}:${vds_user}" "\${target_dir}"
  chmod +x "\${target_dir}"/*.sh
else
  echo "[Error] User '${vds_user}' was not created; skipping copy to user home directory." >&2
  exit 1
fi

echo "[Done] VDS provisioning completed successfully."
EOF

  local startup_script_b64
  startup_script_b64="$(printf '%s' "${startup_script}" | base64 -w 0)"

  # Build extra template attributes block overriding resources and CONTEXT
  local extra_template
  extra_template=$(cat <<EOF
CPU = "${cpu_count}"
VCPU = "${vcpu_count}"
MEMORY = "${memory_mb}"
CONTEXT = [
  NETWORK = "YES",
  SET_HOSTNAME = "${vm_name}",
  SSH_PUBLIC_KEY = "${ssh_pub_key}",
  START_SCRIPT_BASE64 = "${startup_script_b64}"
]
EOF
)

  # Escape XML special characters (&, <, >) before embedding into XML-RPC payload
  local xml_extra_template="${extra_template//&/&amp;}"
  xml_extra_template="${xml_extra_template//</&lt;}"
  xml_extra_template="${xml_extra_template//>/&gt;}"

  # Build XML-RPC request payload for one.template.instantiate
  local xml_rpc_request
  xml_rpc_request=$(cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<methodCall>
  <methodName>one.template.instantiate</methodName>
  <params>
    <param><value><string>${one_auth}</string></value></param>
    <param><value><int>${template_id}</int></value></param>
    <param><value><string>${vm_name}</string></value></param>
    <param><value><boolean>0</boolean></value></param>
    <param><value><string>${xml_extra_template}</string></value></param>
    <param><value><boolean>0</boolean></value></param>
  </params>
</methodCall>
EOF
)

  echo "[Info] Instantiating template ${template_id} as '${vm_name}'..."

  local response=""
  _request_raw_one "${xml_rpc_request}" || return 1

  # Extract created VM ID from the XML-RPC response
  # Extract created VM ID from the XML-RPC response (<int> or <i4>)
  local vm_id
  vm_id="$(xmllint --xpath 'string(//param/value/array/data/value[2]/*)' - <<< "${response}")"
  echo "[OK] Created VM '${vm_name}' with ID: ${vm_id}"

  return 0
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


# Usage: one_delete_vm VM_ID [ACTION]
#
# Terminates and deletes an OpenNebula VM by its ID via the one.vm.action
# XML-RPC API.
#
# Arguments:
#   VM_ID            - Numeric ID of the virtual machine to delete.
#   ACTION (optional)- Termination action passed to one.vm.action
#                      (default: 'terminate-hard'; alternative: 'terminate').
#
# Returns:
#   0 on success, 1 on missing arguments, auth error, or API failure.
one_delete_vm() {
  if [[ -z "${1:-}" ]]; then
    echo "[Error] : one_delete_vm : VM_ID argument is required." >&2
    return 1
  fi

  local vm_id="$1"
  local action="${2:-terminate-hard}"
  local one_auth_file="${HOME}/.token_one"

  if [[ ! -f "${one_auth_file}" ]]; then
    echo "[Error] File of auth ONE not found: ${one_auth_file}" >&2
    return 1
  fi

  local one_auth
  one_auth="$(<"${one_auth_file}")"

  # Build XML-RPC request payload for one.vm.action
  local xml_rpc_request
  xml_rpc_request=$(cat <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<methodCall>
  <methodName>one.vm.action</methodName>
  <params>
    <param><value><string>${one_auth}</string></value></param>
    <param><value><string>${action}</string></value></param>
    <param><value><int>${vm_id}</int></value></param>
  </params>
</methodCall>
EOF
)

  echo "[Info] Sending '${action}' action for VM ${vm_id}..."

  local response=""
  _request_raw_one "${xml_rpc_request}" || return 1

  echo "[OK] VM ${vm_id} scheduled for deletion (${action})."
  return 0
}
