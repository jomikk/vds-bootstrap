source vds_postgres.sh

# Usage: setenv_repo_test
#
# Runs an isolated test suite for 'setenv_repo' inside a temporary tmpfs
# directory (/dev/shm or /tmp), verifying all input equivalence classes:
#   - Multiple arguments (2 and 3 existing directories -> must fail)
#   - No arguments and empty string "" (must default to current directory)
#   - Existing and partially non-existent absolute paths
#   - Existing and partially non-existent relative paths (including '..' and leading '~')
setenv_repo_test() {
  # Use Linux in-memory tmpfs (/dev/shm) by default for fast, zero-disk-wear tests; fall back to /tmp
  local tmp_base="/dev/shm"
  [[ -d "${tmp_base}" && -w "${tmp_base}" ]] || tmp_base="/tmp"

  local sandbox
  sandbox="$(mktemp -d "${tmp_base}/setenv_repo_test.XXXXXX")"
  local orig_pwd
  orig_pwd="$(pwd -P)"

  local passed=0
  local failed=0

  # Helper to assert expected return code and resulting 'repo' value
  _assert_repo() {
    local desc="$1"
    local expected_rc="$2"
    local expected_repo="$3"
    shift 3

    local actual_rc=0
    unset repo
    setenv_repo "$@" >/dev/null 2>&1 || actual_rc=$?

    if [[ "${actual_rc}" -ne "${expected_rc}" ]]; then
      printf "[FAIL] %-55s (rc=%d, expected=%d)\n" "${desc}" "${actual_rc}" "${expected_rc}" >&2
      ((failed++))
      return
    fi

    if [[ "${expected_rc}" -eq 0 ]]; then
      if [[ "${repo:-}" != "${expected_repo}" || ! -d "${repo}" ]]; then
        printf "[FAIL] %-55s (repo='%s', expected='%s')\n" "${desc}" "${repo:-}" "${expected_repo}" >&2
        ((failed++))
        return
      fi
    fi

    printf "[OK]   %s\n" "${desc}"
    ((passed++))
  }

  echo "[Info] : setenv_repo_test : Running setenv_repo tests in tmpfs sandbox: ${sandbox}"

  # Prepare test directories inside tmpfs
  local d1="${sandbox}/dir1"
  local d2="${sandbox}/dir2"
  local d3="${sandbox}/dir3"
  local workdir="${sandbox}/workspace"
  mkdir -p "${workdir}"

  # 1. Multiple arguments class (gradually creating 1, 2, and 3 directories)
  mkdir -p "${d1}"
  _assert_repo "Multiple args (2 args, 1st exists)" 1 "" "${d1}" "${d2}"

  mkdir -p "${d2}"
  _assert_repo "Multiple args (2 args, both exist)" 1 "" "${d1}" "${d2}"

  mkdir -p "${d3}"
  _assert_repo "Multiple args (3 args, all three exist)" 1 "" "${d1}" "${d2}" "${d3}"

  # 2. No arguments & empty argument class
  cd "${workdir}"
  _assert_repo "No arguments (defaults to current pwd)" 0 "${workdir}"
  _assert_repo "Empty string argument \"\" (defaults to pwd)" 0 "${workdir}"

  # 3. Absolute paths (existing and partially non-existent)
  local abs_existing="${sandbox}/abs_existing"
  mkdir -p "${abs_existing}"
  _assert_repo "Absolute existing path" 0 "${abs_existing}" "${abs_existing}"

  local abs_partial="${abs_existing}/sub1/sub2/new_repo"
  _assert_repo "Absolute partially non-existent path" 0 "${abs_partial}" "${abs_partial}"

  # 4. Relative paths (existing, partially non-existent, and with '..')
  cd "${workdir}"
  mkdir -p "${workdir}/rel_existing"
  _assert_repo "Relative existing path" 0 "${workdir}/rel_existing" "rel_existing"

  _assert_repo "Relative partially non-existent path" 0 "${workdir}/rel_existing/a/b/c" "./rel_existing/a/b/c"

  _assert_repo "Relative path with parent traversal (..)" 0 "${sandbox}/sibling_repo" "../sibling_repo"

  # 5. Quoted tilde expansion (~) inside temporary HOME
  local orig_home="${HOME}"
  export HOME="${sandbox}/fake_home"
  mkdir -p "${HOME}"
  _assert_repo "Quoted leading tilde (~) path" 0 "${HOME}/projects/my_repo" "~/projects/my_repo"
  export HOME="${orig_home}"

  # Cleanup sandbox and restore working directory
  cd "${orig_pwd}"
  rm -rf "${sandbox}"

  echo "--------------------------------------------------------------------------------"
  echo "[Summary] Passed: ${passed}, Failed: ${failed}"
  [[ "${failed}" -eq 0 ]]
}


setenv_repo_test