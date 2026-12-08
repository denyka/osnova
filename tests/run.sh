#!/usr/bin/env bash
# hq:begin _std_shell/run.sh
# run.sh [path...] — run the suites under tests/ in parallel (T_JOBS at a time, default the CPU
# count) and fail when one fails or never prints its summary line. Given paths (the pre-push hook
# passes the pushed files) and a tests/paths map, only the suites those paths touch run: each map
# line is an extended regex over a path and the suites it touches (each a tests/<name>.sh, else the
# run fails), `all` for every suite. A changed
# suite runs itself; a path nothing matches runs nothing. Without paths or a map, every suite runs.
set -u
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${root}" || exit 1

all=()
for t in tests/*.sh; do
    [[ "${t}" == tests/run.sh ]] || all+=("$(basename "${t}" .sh)")
done
if [[ ${#all[@]} -eq 0 ]]; then
    printf 'tests: no suite under tests/ (write tests/<name>.sh with the harness)\n' >&2
    exit 1
fi
suites=("${all[@]}")
if [[ $# -gt 0 && -f tests/paths ]]; then
    picked="$(
        for p in "$@"; do
            [[ "${p}" =~ ^tests/([a-z0-9_]+)\.sh$ && "${p}" != tests/run.sh && -f "${p}" ]] && echo "${BASH_REMATCH[1]}"
            while read -r -a f; do
                [[ ${#f[@]} -lt 2 || "${f[0]}" == \#* ]] && continue
                [[ "${p}" =~ ${f[0]} ]] && printf '%s\n' "${f[@]:1}"
            done <tests/paths
        done | sort -u
    )"
    if ! grep -qx all <<<"${picked}"; then
        suites=()
        for n in ${picked}; do
            [[ -f "tests/${n}.sh" ]] || { printf 'tests: tests/paths names %s, which has no tests/%s.sh\n' "${n}" "${n}" >&2; exit 1; }
            suites+=("${n}")
        done
    fi
fi
if [[ ${#suites[@]} -eq 0 ]]; then
    printf 'tests: no suite covers the changed paths\n'
    exit 0
fi

jobs_max="${T_JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)}"
logs="$(mktemp -d "${TMPDIR:-/tmp}/run_tests.XXXXXX")" || exit 1
trap 'rm -rf "${logs}"' EXIT
# shellcheck disable=SC2016  # expanded by the child shell
printf '%s\n' "${suites[@]}" | xargs -P "${jobs_max}" -I{} bash -c \
    's=$(date +%s); bash "tests/$1.sh" </dev/null >"$2/$1.out" 2>&1; echo "$? $(( $(date +%s) - s ))" >"$2/$1.rc"' _ {} "${logs}"

failed=0
for n in "${suites[@]}"; do
    rc=1 secs='?'
    [[ -f "${logs}/${n}.rc" ]] && read -r rc secs <"${logs}/${n}.rc"
    printf '==> %s.sh (%ss)\n' "${n}" "${secs}"
    cat "${logs}/${n}.out" 2>/dev/null
    if [[ "${rc}" -ne 0 ]]; then
        failed=$((failed + 1))
    elif ! grep -qE "^${n}\\.sh: [0-9]+ passed, [0-9]+ failed, [0-9]+ skipped\$" "${logs}/${n}.out"; then
        printf 'FAIL  %s.sh: no summary line (t_finish not reached)\n' "${n}" >&2
        failed=$((failed + 1))
    fi
done
if [[ "${failed}" -ne 0 ]]; then
    printf 'tests: %d suite(s) failed\n' "${failed}" >&2
    exit 1
fi
printf 'tests: %d suite(s) passed\n' "${#suites[@]}"
# hq:end
