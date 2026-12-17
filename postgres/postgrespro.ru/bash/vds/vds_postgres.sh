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

  mkdir -p "${repo}"
  echo "[Done] : setenv_repo : repo=${repo}" >&2
  return 0
}





