#!/bin/bash


# Usage: setenv_repo [PATH] [--clone=ALIAS_OR_URL]
#
# Sets and exports 'repo' (and optionally 'link') environment variables
# and ensures the target repository directory exists.
#
# Arguments:
#   PATH (optional, positional) - Relative or absolute path to the repository directory.
#                                 Trailing path components do not need to exist yet.
#                                 If omitted or empty, defaults to the current working directory.
#
# Options:
#   --clone=ALIAS_OR_URL        - Resolve a repository alias from the built-in catalog
#                                 (e.g., pg, pgpro-std, pgpro-ent, gcc, llvm, vds-bootstrap)
#                                 or accept a direct Git URL, exporting it as 'link'.
#   -h, --help                  - Show this help message (must be the sole argument).
#
# Returns:
#   0 on success, 1 on invalid arguments or directory creation failure.
setenv_repo() {
  # Built-in dictionary of common C / PostgreSQL development repositories
  local default_alias="pg"
  local -A REPO_CATALOG=(
    ["pg"]="https://git.postgresql.org/git/pgrpms.git"
    ["pg-gh"]="https://github.com/postgres/postgres.git"
    ["gcc"]="https://gcc.gnu.org/git/gcc.git"
    ["gcc-gh"]="https://github.com/gcc-mirror/gcc.git"
    ["llvm"]="https://github.com/llvm/llvm-project.git"
    ["glibc"]="https://sourceware.org/git/glibc.git"
    ["valgrind"]="https://sourceware.org/git/valgrind.git"
    ["vds-bootstrap"]="https://github.com/jomikk/vds-bootstrap.git"
    ["gdb-dashboard"]="https://github.com/cyrus-and/gdb-dashboard.git"
  )

  # Allow -h / --help only as a single standalone argument
  if [[ $# -eq 1 && ( "$1" == "-h" || "$1" == "--help" ) ]]; then
    sed -n '/^# Usage: setenv_repo \[PATH\]/,/^setenv_repo()/p' "${BASH_SOURCE[0]}" 2>/dev/null | sed '$d; s/^# \{0,1\}//'
    echo ""
    echo "Built-in repository aliases (default: '${default_alias}'):"
    for key in $(printf '%s\n' "${!REPO_CATALOG[@]}" | sort); do
      if [[ "${key}" == "${default_alias}" ]]; then
        printf "  %-16s -> %s (default)\n" "${key}" "${REPO_CATALOG[${key}]}"
      else
        printf "  %-16s -> %s\n" "${key}" "${REPO_CATALOG[${key}]}"
      fi
    done
    return 0
  fi

  local target_path=""
  local has_path=false
  local clone_arg=""

  # Parse arguments (at most 1 positional path and optional --clone=...)
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h|--help)
        echo "Error: Option '$1' cannot be combined with other arguments." >&2
        return 1
        ;;
      --clone=*)
        if [[ -n "${clone_arg}" ]]; then
          echo "Error: Option '--clone=' specified multiple times." >&2
          return 1
        fi
        clone_arg="${1#*=}"
        if [[ -z "${clone_arg}" ]]; then
          echo "Error: Option '--clone=' cannot be empty." >&2
          return 1
        fi
        shift
        ;;
      --clone)
        echo "Error: Use '--clone=ALIAS_OR_URL' syntax." >&2
        return 1
        ;;
      -*)
        echo "Error: Unknown option '$1'." >&2
        return 1
        ;;
      *)
        if [[ "${has_path}" == "true" ]]; then
          echo "Error: setenv_repo accepts at most 1 directory path argument." >&2
          return 1
        fi
        target_path="$1"
        has_path=true
        shift
        ;;
    esac
  done

  # Default to the primary repository alias when '--clone=' is omitted
  [[ -z "${clone_arg}" ]] && clone_arg="${default_alias}"

  # Resolve '--clone=' against built-in dictionary or validate direct URL
  local resolved_link=""
  if [[ -n "${clone_arg}" ]]; then
    if [[ -n "${REPO_CATALOG[${clone_arg}]+x}" ]]; then
      resolved_link="${REPO_CATALOG[${clone_arg}]}"
    else
      if [[ "${clone_arg}" =~ ^(https?|git|ssh|file)://|^git@ ]]; then
        resolved_link="${clone_arg}"
      else
        echo "Error: Unknown repository alias '${clone_arg}'." >&2
        echo "Available aliases: ${!REPO_CATALOG[*]}" >&2
        return 1
      fi
    fi
  fi

  # Resolve target directory path
  local abs_repo=""
  if [[ -z "${target_path}" ]]; then
    # No argument (or empty string) -> use absolute path of current directory
    abs_repo="$(pwd -P)"
  else
    # Expand leading tilde (~) to the user's home directory
    target_path="${target_path/#\~/${HOME}}"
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

  if mkdir -p "${abs_repo}"; then
    export repo="${abs_repo}"
    export link="${resolved_link}"
    export gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"
    export gitmsg2="%C(auto)%H [%D]%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"

    if [[ -n "${link}" ]]; then
      echo "[Done] : setenv_repo : repo=${repo}, link=${link}" >&2
    else
      echo "[Done] : setenv_repo : repo=${repo}, link2=${link}" >&2
    fi
    return 0
  else
    echo "[Error] : setenv_repo : Failed to create directory '${abs_repo}'." >&2
    return 1
  fi
}


# Usage: setenv_repo2 [PATH]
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
setenv_repo2() {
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
  # Действует набор параметров как сигнатура, описывая, где ПГ и все его окрестности.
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

  # Allow -h / --help only as a single standalone argument
  if [[ $# -eq 1 && ( "$1" == "-h" || "$1" == "--help" ) ]]; then
    sed -n '/^# Usage: setenv_pg/,/^setenv_pg()/p' "${BASH_SOURCE[0]}" 2>/dev/null | sed '$d; s/^# \{0,1\}//'
    return 0
  fi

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
        echo "Error: Option '$1' cannot be combined with other arguments." >&2
        return 1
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


# Usage: checkout_repo [REF] [OPTIONS]
#
# Clones (if target directory is empty) or resets and updates a Git repository
# configured via 'setenv_repo' (${repo}, ${link}), checks out the specified
# branch/tag/commit, and displays the recent commit history.
#
# Arguments:
#   REF (optional)     - Branch, tag, or commit hash to check out.
#                        If omitted, defaults to 'origin/HEAD' (or origin/main / origin/master).
#   OPTIONS (optional) - Action flags string (default: '-crf'):
#                          c / C - Run 'git clean -dfxq' (remove untracked/ignored files)
#                          r / R - Run 'git reset --hard' (discard local modifications)
#                          f / F - Run 'git fetch --all --prune' (update remote refs)
#   -h, --help         - Show this help message (must be the sole argument).
#
# Returns:
#   0 on success, 1 on clone/checkout error or invalid repository state.
checkout_repo() {
  # Allow -h / --help only as a single standalone argument
  if [[ $# -eq 1 && ( "$1" == "-h" || "$1" == "--help" ) ]]; then
    sed -n '/^# Usage: checkout_repo/,/^checkout_repo()/p' "${BASH_SOURCE[0]}" 2>/dev/null | sed '$d; s/^# \{0,1\}//'
    return 0
  fi

  local target_dir="${repo:-$(pwd -P)}"
  local target_link="${link:-}"
  local checkout_ref=""
  local opts="-crf"
  local has_opts=false

  # Parse positional arguments (REF and/or OPTIONS in any order)
  while [[ $# -gt 0 ]]; do
    case "$1" in
      -h|--help)
        echo "Error: Option '$1' cannot be combined with other arguments." >&2
        return 1
        ;;
      -[cCrRfF]*)
        if [[ "${has_opts}" == "true" ]]; then
          echo "Error: Options flag specified multiple times." >&2
          return 1
        fi
        opts="$1"
        has_opts=true
        shift
        ;;
      -*)
        echo "Error: Unknown option '$1'." >&2
        return 1
        ;;
      *)
        if [[ -n "${checkout_ref}" ]]; then
          echo "Error: Multiple branch/commit references specified ('${checkout_ref}' and '$1')." >&2
          return 1
        fi
        checkout_ref="$1"
        shift
        ;;
    esac
  done

  if [[ ! -d "${target_dir}" ]]; then
    echo "[Error] : checkout_repo : Target directory '${target_dir}' does not exist." >&2
    return 1
  fi

  cd "${target_dir}" || return 1
  echo "[Info] : checkout_repo : repo=${target_dir}" >&2

  # 1. Clone if directory is completely empty
  if [[ -z "$(ls -A . 2>/dev/null)" ]]; then
    if [[ -z "${target_link}" ]]; then
      echo "[Error] : checkout_repo : Directory is empty, but 'link' is not set (run setenv_repo first)." >&2
      return 1
    fi
    echo "[Info] : checkout_repo : Cloning '${target_link}'..." >&2
    if ! git clone "${target_link}" .; then
      echo "[Error] : checkout_repo : Failed to clone '${target_link}'." >&2
      return 1
    fi
  fi

  # Verify we are inside a valid Git working tree before destructive reset/clean
  if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "[Error] : checkout_repo : '${target_dir}' is not a Git repository." >&2
    return 1
  fi

  # 2. Apply cleanup / reset / fetch actions according to flags
  if [[ "${opts}" =~ [cC] ]]; then
    echo "[Info] : checkout_repo : Cleaning untracked files (git clean -dfxq)..." >&2
    git clean -dfxq
  fi

  if [[ "${opts}" =~ [rR] ]]; then
    echo "[Info] : checkout_repo : Resetting working tree (git reset --hard)..." >&2
    git reset --hard
  fi

  if [[ "${opts}" =~ [fF] ]]; then
    echo "[Info] : checkout_repo : Fetching remotes (git fetch --all --prune)..." >&2
    git fetch --all --prune
  fi

  # 3. Resolve default branch if REF was not explicitly provided
  if [[ -z "${checkout_ref}" ]]; then
    if git rev-parse --verify "origin/HEAD" >/dev/null 2>&1; then
      checkout_ref="$(git symbolic-ref --short refs/remotes/origin/HEAD 2>/dev/null || echo "origin/HEAD")"
    elif git rev-parse --verify "origin/master" >/dev/null 2>&1; then
      checkout_ref="origin/master"
    elif git rev-parse --verify "origin/main" >/dev/null 2>&1; then
      checkout_ref="origin/main"
    else
      checkout_ref="HEAD"
    fi
  fi

  # 4. Verify and check out target ref, then show summary
  if git rev-parse --verify "${checkout_ref}^{commit}" >/dev/null 2>&1; then
    git checkout -f "${checkout_ref}"
    local log_fmt="${gitmsg:-%C(auto)%h %d %s (%cr) <%an>%Creset}"
    echo "[Done] : checkout_repo : Checked out '${checkout_ref}' (HEAD=$(git rev-parse --short HEAD))" >&2
    git --no-pager log -n 5 --date=iso --pretty=format:"${log_fmt}"
    echo ""
    return 0
  else
    echo "[Error] : checkout_repo : Reference '${checkout_ref}' could not be verified." >&2
    return 1
  fi
}
