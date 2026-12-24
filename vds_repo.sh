#!/usr/bin/env bash

# Usage: repo [--check] [--force-clean] [-h|--help]
#
# Initializes or validates a local Git repository at REPO against URL,
# optionally checks out a target branch/tag/commit (defaulting to the remote's
# HEAD branch if CHECKOUT is unset), displays the last 5 commits.
#
# Options:
#   --without-checkout - Verify repository state and print the last 5 commits without
#                        cleaning or switching branches
#   --force-clean      - Discard uncommitted changes and untracked files before checkout
#   -h, --help         - Show this help message and exit
#
# Environment variables:
#   URL           - Remote Git repository URL (required)
#   REPO          - Local target directory for the repository (required)
#
# Returns:
#   0 on success, 1 on missing parameters, remote mismatch, dirty working tree,
#   or Git failure.
repo() {
  local without_checkout=0
  local force_clean=0

  while [[ $# -gt 0 ]]; do
    case "$1" in
      --force-clean)
        force_clean=1
        shift
        ;;
      --without-checkout)
        without_checkout=1
        shift
        ;;
      -h|--help)
        sed -n '/^# Usage: repo/,/^repo()/p' "${BASH_SOURCE[0]}" | sed '$d; s/^# \{0,1\}//'
        return 0
        ;;
      *)
        echo "[Error] Unknown option for repo: '$1'" >&2
        return 1
        ;;
    esac
  done

  test -n "${URL:-}" \
    || { echo "[Error] Repository remote (URL) is not set or empty." >&2; return 1; }

  test -n "${REPO:-}" \
    || { echo "[Error] Repository directory (REPO) is not set or empty." >&2; return 1; }

  local url="${URL}"
  local repo="${REPO}"

  echo "[Info] REPO : ${repo}"
  echo "[Info] URL : ${url}"

  local gitmsg="%C(auto)%H %d%n   --> commit date: %cd, author date: %ad%n   --> %an: %s%n%Creset"

  mkdir -p "${repo}"
  cd "${repo}" \
    || { echo "[Error] Cannot create or enter repository directory: ${repo}" >&2; return 1; }

  test -z "$(ls -A .)" \
    && { git clone "${url}" "${PWD}" || return 1; }

  git remote -v 2>/dev/null | grep -Fq "${url}" \
    || { echo "[Error] Repo in '${repo}' does not match expected remote : ${url}" >&2; return 1; }

  echo "repo : ${PWD}, url : ${url}"

  local origin
  origin="$(git config --get "branch.$(git branch --show-current).remote" 2>/dev/null || git remote | head -n 1)"

  test -n "${origin}" \
    || { echo "[Error] No git remote found in repo : ${repo}" >&2; return 1; }

  git fetch --tags "${origin}" \
    || { echo "[Error] Failed to fetch refs and tags from remote : ${origin}" >&2; return 1; }

  [[ "${without_checkout}" -eq 1 ]] \
    && { git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"; return 0; }

  # Update remote HEAD pointer without interactive credential prompts
  GIT_TERMINAL_PROMPT=0 git remote set-head "${origin}" --auto >/dev/null 2>&1 || true

  local default_branch
  default_branch="$(git symbolic-ref --short "refs/remotes/${origin}/HEAD" 2>/dev/null || true)"
  # default_branch="${default_branch#${origin}/}"

  local checkout_ref="${CHECKOUT:-${default_branch}}"

  git rev-parse --verify "${checkout_ref}^{commit}" >/dev/null 2>&1 \
    || { echo "[Error] Checkout ref (${checkout_ref}) not found in repo : ${repo}" >&2; return 1; }

  # Guard against accidental loss of uncommitted changes or untracked files
  test -z "$(git status --porcelain)" || [[ "${force_clean}" -eq 1 ]] \
    || { echo "[Error] Repo : '${repo}' has uncommitted changes (use --force-clean to discard)." >&2; return 1; }

  git clean -dfxq
  git reset --hard

  git checkout -f "${checkout_ref}" \
    || { echo "[Error] Failed to checkout (${checkout_ref}) in repo : ${repo}" >&2; return 1; }

  git --no-pager log -n 5 --date=iso --pretty=format:"${gitmsg}"

  REPO="${repo}"

  return 0
}


repo_here(){
  [[ "${PWD}" != "${HOME}" ]] \
    || { echo "[Error] Home directory cannot be used as a repository." >&2; return 1; }

  REPO="${PWD}"
  repo "$@" || return 1
}


# Set PostgreSQL repository URL and verify its network availability
url_pg() {
  URL="https://github.com/postgres/postgres.git"

  local timeout_sec=15
  GIT_TERMINAL_PROMPT=0 timeout "${timeout_sec}" \
  git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime="${timeout_sec}" \
    ls-remote --exit-code "${URL}" HEAD >/dev/null 2>&1 \
      || { echo "[Error] Repository URL is unreachable : ${URL}" >&2; unset URL; return 1; }

  echo "[Info] Repository is reachable. Set URL=${URL}"
}


#repo_pg() {
#
#  URL="https://github.com/postgres/postgres.git"
#  REPO="${HOME}/pg"
#
#  repo "$@"
#}
#
#repo_pg_here(){
#
#  [[ "${PWD}" != "${HOME}" ]] \
#    || { echo "[Error] Home directory cannot be used as a repository." >&2; return 1; }
#
#  URL="https://github.com/postgres/postgres.git"
#  REPO="${PWD}"
#
#  repo "$@" || return 1
#}
