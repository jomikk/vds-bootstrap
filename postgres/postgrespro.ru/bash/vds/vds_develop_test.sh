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

  # 6. Directory creation failure cases (must return 1)
  local regular_file="${sandbox}/not_a_dir"
  touch "${regular_file}"
  _assert_repo "Error: path component is a regular file" 1 "" "${regular_file}/sub_repo"
  _assert_repo "Error: uncreatable system path (/proc)" 1 "" "/proc/setenv_repo_forbidden"

  # Cleanup sandbox and restore working directory
  cd "${orig_pwd}"
  rm -rf "${sandbox}"

  echo "--------------------------------------------------------------------------------"
  echo "[Summary] Passed: ${passed}, Failed: ${failed}"
  [[ "${failed}" -eq 0 ]]
}



# Usage: setenv_pg_test
#
# Runs an isolated test suite for 'setenv_pg' inside a temporary tmpfs
# directory (/dev/shm or /tmp), verifying all input equivalence classes:
#   - Default invocation (no args -> VPATH build inside current directory)
#   - Positional repo path (existing, non-existent, relative, with leading '~')
#   - Short and long named flags (-B/--build, -I/--install, -D/--data)
#   - Standard PostgreSQL layout (--default) and partial overrides on top of --default
#   - Environment export verification for child processes (bash -c)
#   - Error handling (missing flag values, unknown flags, misplaced positional path)
setenv_pg_test() {
  # Use Linux in-memory tmpfs (/dev/shm) by default for fast, zero-disk-wear tests; fall back to /tmp
  local tmp_base="/dev/shm"
  [[ -d "${tmp_base}" && -w "${tmp_base}" ]] || tmp_base="/tmp"

  local sandbox
  sandbox="$(mktemp -d "${tmp_base}/setenv_pg_test.XXXXXX")"
  local orig_pwd
  orig_pwd="$(pwd -P)"
  local orig_home="${HOME}"

  local passed=0
  local failed=0

  # Helper to assert expected return code and all 7 exported environment variables
  _assert_pg() {
    local desc="$1"
    local expected_rc="$2"
    local exp_home="$3"
    local exp_repo="$4"
    local exp_build="$5"
    local exp_install="$6"
    local exp_data="$7"
    shift 7

    local actual_rc=0
    unset home repo build install data log conf
    setenv_pg "$@" >/dev/null 2>&1 || actual_rc=$?

    if [[ "${actual_rc}" -ne "${expected_rc}" ]]; then
      printf "[FAIL] %-58s (rc=%d, expected=%d)\n" "${desc}" "${actual_rc}" "${expected_rc}" >&2
      ((failed++))
      return
    fi

    if [[ "${expected_rc}" -eq 0 ]]; then
      local exp_log="${exp_data}/postgresql.log"
      local exp_conf="${exp_data}/postgresql.conf"

      if [[ "${home:-}" != "${exp_home}" || \
            "${repo:-}" != "${exp_repo}" || \
            "${build:-}" != "${exp_build}" || \
            "${install:-}" != "${exp_install}" || \
            "${data:-}" != "${exp_data}" || \
            "${log:-}" != "${exp_log}" || \
            "${conf:-}" != "${exp_conf}" ]]; then
        printf "[FAIL] %-58s (path mismatch)\n" "${desc}" >&2
        printf "       got:      home=%s | repo=%s | build=%s | install=%s | data=%s\n" \
          "${home:-}" "${repo:-}" "${build:-}" "${install:-}" "${data:-}" >&2
        printf "       expected: home=%s | repo=%s | build=%s | install=%s | data=%s\n" \
          "${exp_home}" "${exp_repo}" "${exp_build}" "${exp_install}" "${exp_data}" >&2
        ((failed++))
        return
      fi

      # Verify variables are actually exported to child processes
      local child_check
      child_check="$(bash -c 'printf "%s|%s|%s|%s|%s|%s|%s" "$home" "$repo" "$build" "$install" "$data" "$log" "$conf"')"
      local exp_child="${exp_home}|${exp_repo}|${exp_build}|${exp_install}|${exp_data}|${exp_log}|${exp_conf}"
      if [[ "${child_check}" != "${exp_child}" ]]; then
        printf "[FAIL] %-58s (variables not exported to child)\n" "${desc}" >&2
        ((failed++))
        return
      fi
    fi

    printf "[OK]   %s\n" "${desc}"
    ((passed++))
  }

  echo "[Info] Running setenv_pg tests in tmpfs sandbox: ${sandbox}"

  local workdir="${sandbox}/work"
  mkdir -p "${workdir}"
  cd "${workdir}"

  # 1. Default VPATH mode (no arguments)
  _assert_pg "No arguments (default VPATH in current dir)" 0 \
    "${workdir}" \
    "${workdir}" \
    "${workdir}/build" \
    "${workdir}/build/install" \
    "${workdir}/build/install/data"

  # 2. Positional repo argument (relative & non-existent)
  _assert_pg "Positional relative non-existent repo path" 0 \
    "${workdir}" \
    "${workdir}/pg_src" \
    "${workdir}/pg_src/build" \
    "${workdir}/pg_src/build/install" \
    "${workdir}/pg_src/build/install/data" \
    "./pg_src"

  # 3. Short flags (-B, -I, -D) cascading dependencies
  _assert_pg "Custom -B only (install & data follow build)" 0 \
    "${workdir}" \
    "${workdir}/r1" \
    "${sandbox}/custom_build" \
    "${sandbox}/custom_build/install" \
    "${sandbox}/custom_build/install/data" \
    "${workdir}/r1" -B "${sandbox}/custom_build"

  _assert_pg "Custom -B and -I (data follows install)" 0 \
    "${workdir}" \
    "${workdir}/r2" \
    "${sandbox}/b2" \
    "${sandbox}/i2" \
    "${sandbox}/i2/data" \
    "${workdir}/r2" -B "${sandbox}/b2" -I "${sandbox}/i2"

  _assert_pg "All custom short flags (-B, -I, -D)" 0 \
    "${workdir}" \
    "${workdir}/r3" \
    "${sandbox}/b3" \
    "${sandbox}/i3" \
    "${sandbox}/d3" \
    "${workdir}/r3" -B "${sandbox}/b3" -I "${sandbox}/i3" -D "${sandbox}/d3"

  # 4. Long flags (--build=, --install=, --data=) with relative paths
  _assert_pg "All custom long flags (--build=, --install=, --data=)" 0 \
    "${workdir}" \
    "${workdir}/r4" \
    "${workdir}/rel_b4" \
    "${workdir}/rel_i4" \
    "${workdir}/rel_d4" \
    "r4" --build="rel_b4" --install="rel_i4" --data="rel_d4"

  # 5. Standard PostgreSQL layout (--default) and overrides
  _assert_pg "Flag --default (in-tree build, /usr/local/pgsql)" 0 \
    "${workdir}" \
    "${workdir}/r_def" \
    "${workdir}/r_def" \
    "/usr/local/pgsql" \
    "/usr/local/pgsql/data" \
    "${workdir}/r_def" --default

  _assert_pg "Flag --default with custom -D override" 0 \
    "${workdir}" \
    "${workdir}/r_def2" \
    "${workdir}/r_def2" \
    "/usr/local/pgsql" \
    "${sandbox}/custom_pgdata" \
    "${workdir}/r_def2" --default -D "${sandbox}/custom_pgdata"

  # 6. Quoted tilde expansion (~) in flags
  export HOME="${sandbox}/fake_home"
  mkdir -p "${HOME}"
  _assert_pg "Quoted tilde (~) in positional repo and -B flag" 0 \
    "${workdir}" \
    "${HOME}/repo_tilde" \
    "${HOME}/build_tilde" \
    "${HOME}/build_tilde/install" \
    "${HOME}/build_tilde/install/data" \
    "~/repo_tilde" -B "~/build_tilde"
  export HOME="${orig_home}"

  # 7. Error handling cases (must return 1)
  _assert_pg "Error: unknown option (--unknown)" 1 "" "" "" "" "" --unknown
  _assert_pg "Error: missing value for -B" 1 "" "" "" "" "" -B
  _assert_pg "Error: empty value for --install=" 1 "" "" "" "" "" --install=
  _assert_pg "Error: misplaced positional arg after flag" 1 "" "" "" "" "" -B "${sandbox}/b" "${workdir}/late_repo"

  # Cleanup sandbox and restore original working directory
  cd "${orig_pwd}"
  rm -rf "${sandbox}"

  echo "--------------------------------------------------------------------------------"
  echo "[Summary] Passed: ${passed}, Failed: ${failed}"
  [[ "${failed}" -eq 0 ]]
}


setenv_repo_test
setenv_pg_test

