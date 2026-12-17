#!/bin/bash


# Usage: setenv_repo [PATH]
#
# Sets and exports the 'repo' environment variable as an absolute path
# and ensures the target directory exists.
#
# Arguments:
#   PATH (optional) - Relative or absolute path to the repository directory.
#                     Trailing path components do not need to exist yet.
#                     If omitted or empty, defaults to the current working directory.
#
# Returns:
#   0 on success, 1 if more than one argument is provided.
setenv_repo() {
  # Validate argument count (0 or 1 argument allowed)
  if [[ $# -gt 1 ]]; then
    echo "[Error] : setenv_repo : accepts at most 1 argument (got $#)." >&2
    return 1
  fi

  local target_path="${1:-}"
  local abs_repo=""

  # Manually expand a leading '~' to $HOME (handles paths passed inside quotes)
  target_path="${target_path/#\~/${HOME}}"

  if [[ -z "${target_path}" ]]; then
    # No argument (or empty string) -> use absolute path of current directory
    abs_repo="$(pwd -P)"
  else
    # Resolve relative or absolute path even if trailing components do not exist yet
    if command -v realpath >/dev/null 2>&1; then
      abs_repo="$(realpath --canonicalize-missing -- "${target_path}")"
    else
      # Fallback if realpath is unavailable
      if [[ "${target_path}" == /* ]]; then
        abs_repo="${target_path}"
      else
        abs_repo="$(pwd -P)/${target_path}"
      fi
    fi
  fi

  export repo="${abs_repo}"
  export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
  export gitmsg2="%C(auto)%H [%D]%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"

  if mkdir -p "${repo}"; then
    echo "[Done] : setenv_repo : repo=${repo}" >&2
    return 0
  else
    echo "[Error] : setenv_repo : Failed to create directory '${repo}'." >&2
    return 1
  fi
}


# Usage: setenv_pg [REPO_PATH] [OPTIONS]
#
# Configures and exports PostgreSQL directory layout variables:
#   home    - Working directory from which setenv_pg was invoked
#   repo    - Source code repository tree (via setenv_repo)
#   build   - Build tree directory (where ./configure is executed for VPATH builds)
#   install - Installation prefix directory (--prefix)
#   data    - PostgreSQL cluster data directory (PGDATA)
#   log     - Default server log file path (${data}/postgresql.log)
#   conf    - Primary configuration file path (${data}/postgresql.conf)
#
# Arguments:
#   REPO_PATH (optional, positional) - Path to the source repository (passed to setenv_repo).
#                                      Must precede named flags if specified.
#
# Options:
#   -B PATH, --build=PATH     Set custom build tree directory (default: ${repo}/build)
#   -I PATH, --install=PATH   Set custom installation prefix (default: ${build}/install)
#   -D PATH, --data=PATH      Set custom cluster data directory (default: ${install}/data)
#   --default                 Use standard PostgreSQL ./configure defaults:
#                               build=${repo} (in-tree build)
#                               install=/usr/local/pgsql (standard PostgreSQL default prefix)
#                               data=${install}/data
#   -h, --help                Show this help message
#
# Returns:
#   0 on success, 1 on invalid arguments or error.
setenv_pg() {
  local repo_arg=""
  local has_repo_arg=false
  local build_arg=""
  local install_arg=""
  local data_arg=""
  local use_default=false

  # Helper to resolve relative/tilde paths to canonical absolute paths
  _resolve_pg_path() {
    local p="$1"
    # Expand leading tilde (~) to $HOME
    p="${p/#\~/${HOME}}"
    if command -v realpath >/dev/null 2>&1; then
      realpath -m -- "${p}"
    elif [[ "${p}" == /* ]]; then
      printf '%s\n' "${p}"
    else
      printf '%s/%s\n' "$(pwd -P)" "${p}"
    fi
  }

  # Optional first positional argument (if it does not start with '-')
  if [[ $# -gt 0 && "$1" != -* ]]; then
    repo_arg="$1"
    has_repo_arg=true
    shift
  fi

  # Parse named flags
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -B|--build)
        if [[ $# -lt 2 || -z "$2" ]]; then
          echo "Error: Option '$1' requires a directory path." >&2
          return 1
        fi
        build_arg="$2"
        shift 2
        ;;
      --build=*)
        build_arg="${1#*=}"
        if [[ -z "${build_arg}" ]]; then
          echo "Error: Option '--build=' cannot be empty." >&2
          return 1
        fi
        shift
        ;;
      -I|--install)
        if [[ $# -lt 2 || -z "$2" ]]; then
          echo "Error: Option '$1' requires a directory path." >&2
          return 1
        fi
        install_arg="$2"
        shift 2
        ;;
      --install=*)
        install_arg="${1#*=}"
        if [[ -z "${install_arg}" ]]; then
          echo "Error: Option '--install=' cannot be empty." >&2
          return 1
        fi
        shift
        ;;
      -D|--data)
        if [[ $# -lt 2 || -z "$2" ]]; then
          echo "Error: Option '$1' requires a directory path." >&2
          return 1
        fi
        data_arg="$2"
        shift 2
        ;;
      --data=*)
        data_arg="${1#*=}"
        if [[ -z "${data_arg}" ]]; then
          echo "Error: Option '--data=' cannot be empty." >&2
          return 1
        fi
        shift
        ;;
      --default)
        use_default=true
        shift
        ;;
      -h|--help)
        sed -n '/^# Usage: setenv_pg/,/^setenv_pg()/p' "${BASH_SOURCE[0]}" 2>/dev/null | sed '$d; s/^# \{0,1\}//'
        return 0
        ;;
      *)
        echo "Error: Unknown or misplaced argument '$1' (positional repo path must come first)." >&2
        return 1
        ;;
    esac
  done

  # Save launch working directory
  export home
  home="$(pwd -P)"

  # Initialize 'repo' via setenv_repo (creates directory if it does not exist yet)
  if [[ "${has_repo_arg}" == "true" ]]; then
    setenv_repo "${repo_arg}" || return 1
  else
    setenv_repo || return 1
  fi

  # Compute build, install, and data paths (explicit flags override defaults)
  if [[ -n "${build_arg}" ]]; then
    export build
    build="$(_resolve_pg_path "${build_arg}")"
  elif [[ "${use_default}" == "true" ]]; then
    export build="${repo}"
  else
    export build="${repo}/build"
  fi

  if [[ -n "${install_arg}" ]]; then
    export install
    install="$(_resolve_pg_path "${install_arg}")"
  elif [[ "${use_default}" == "true" ]]; then
    export install="/usr/local/pgsql"
  else
    export install="${build}/install"
  fi

  if [[ -n "${data_arg}" ]]; then
    export data
    data="$(_resolve_pg_path "${data_arg}")"
  else
    export data="${install}/data"
  fi

  export log="${data}/postgresql.log"
  export conf="${data}/postgresql.conf"

  # Create build directory (and install/data only if writable without root)
  mkdir -p "${build}"
  if mkdir -p "${install}" 2>/dev/null; then
    mkdir -p "${data}" 2>/dev/null || true
  else
    echo "[Warn] Cannot create '${install}' without elevated privileges (run chown if needed)." >&2
  fi

  cat <<EOF >&2
[Done] : setenv_pg : Environment exported for child processes
  home    = ${home}
  repo    = ${repo}
  build   = ${build}
  install = ${install}
  data    = ${data}
  log     = ${log}
  conf    = ${conf}
EOF
  return 0
}


