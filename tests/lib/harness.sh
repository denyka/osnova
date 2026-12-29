# hq:begin _std_shell/harness.sh
# shellcheck shell=bash
# harness.sh — shared assertions for tests/*.sh. Sourced, never executed.
# A test script sources this file, calls t_* assertions, and ends with
# t_finish, which exits 1 when any assertion failed.

[[ -n "${__T_HARNESS_LOADED:-}" ]] && return 0
readonly __T_HARNESS_LOADED=1

_T_FAILED=0
_T_PASSED=0
_T_SKIPPED=0

# Repo root derived from this file's location: tests/lib/ → repo root.
T_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
readonly T_ROOT

# A suite run from a git hook inherits the repository git exports to it
# (GIT_DIR, GIT_INDEX_FILE in a linked worktree); a scratch `git init` or
# `git commit` would then act on the real repository.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX GIT_COMMON_DIR GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES
# a caller's DRY_RUN (make release, a shell) switches the tools a suite drives; a suite sets its own
unset DRY_RUN
# command-line git config (`git -c`, exported to hooks) outranks the pins below; the other git
# switches a caller may export likewise change what a suite drives, and a suite sets its own
unset GIT_CONFIG_PARAMETERS GIT_CONFIG GIT_NAMESPACE GIT_CEILING_DIRECTORIES
# the runner setting T_JOBS is kept: it bounds the run and changes no result
# Tool messages are matched as text (git's "not allowed", bash's "no job
# control"), and a translated git or bash prints them in the owner's language:
# messages are C, the character set stays the caller's.
[[ -z "${LC_ALL:-}" ]] || export LANG="${LC_ALL}"
unset LC_ALL LANGUAGE
export LC_MESSAGES=C
# The files a suite makes have one mode whoever runs it: the commands refuse a
# group-writable configuration, which a caller's umask 002 would make.
umask 022
# Suites never read the owner's git configuration: no real signing key, no
# real identity, the same default branch everywhere. GIT_CONFIG_GLOBAL=/dev/null alone leaves git's
# default ignore file (~/.config/git/ignore) and attributes file in force, so both are pinned to
# /dev/null as well. A suite adding a key appends at index 4 and raises the count.
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
export GIT_CONFIG_COUNT=4 GIT_CONFIG_KEY_0=init.defaultBranch GIT_CONFIG_VALUE_0=main
export GIT_CONFIG_KEY_1=commit.gpgsign GIT_CONFIG_VALUE_1=false
export GIT_CONFIG_KEY_2=core.excludesFile GIT_CONFIG_VALUE_2=/dev/null
export GIT_CONFIG_KEY_3=core.attributesFile GIT_CONFIG_VALUE_3=/dev/null
export GIT_AUTHOR_NAME="test" GIT_AUTHOR_EMAIL="test@example.invalid"
export GIT_COMMITTER_NAME="test" GIT_COMMITTER_EMAIL="test@example.invalid"

# A passing check is counted and printed only under VERBOSE=1: a failure, a
# skip and the summary always print, so the gate's output is read whole.
t_ok()   { _T_PASSED=$((_T_PASSED + 1)); [[ "${VERBOSE:-}" != 1 ]] || printf 'ok    %s\n' "$*"; }
t_fail() { _T_FAILED=$((_T_FAILED + 1)); printf 'FAIL  %s\n' "$*" >&2; }

# A check whose tool is absent: counted and printed; under CI it fails.
t_skip() {
    if [[ "${CI:-}" == true ]]; then t_fail "skipped under CI: $*"; return; fi
    _T_SKIPPED=$((_T_SKIPPED + 1)); printf 'skip  %s\n' "$*"
}

t_assert_file() {
    if [[ -f "${T_ROOT}/$1" ]]; then t_ok "file exists: $1"; else t_fail "missing file: $1"; fi
}

t_assert_dir() {
    if [[ -d "${T_ROOT}/$1" ]]; then t_ok "dir exists: $1"; else t_fail "missing dir: $1"; fi
}

# A missing target fails both grep assertions: absence is not cleanliness.
t_assert_grep() {
    if [[ ! -f "${T_ROOT}/$2" ]]; then t_fail "missing file: $2"; return; fi
    if grep -qE -- "$1" "${T_ROOT}/$2"; then
        t_ok "$2 matches /$1/"
    else
        t_fail "$2 does not match /$1/"
    fi
}

t_assert_not_grep() {
    if [[ ! -f "${T_ROOT}/$2" ]]; then t_fail "missing file: $2"; return; fi
    if grep -qE -- "$1" "${T_ROOT}/$2"; then
        t_fail "$2 must not match /$1/"
    else
        t_ok "$2 clean of /$1/"
    fi
}

t_assert_eq() {
    if [[ "$1" == "$2" ]]; then t_ok "$3"; else t_fail "$3 (expected '$1', got '$2')"; fi
}

# t_assert_nonempty VALUE LABEL: a comparison of two values that came out of a
# probe proves nothing when both are empty; the probe's value is asserted first.
t_assert_nonempty() {
    if [[ -n "$1" ]]; then t_ok "$2"; else t_fail "$2 (empty: the probe found nothing to compare)"; fi
}

# A command the suite's own shell cannot find (a helper this harness no longer
# has, a tool absent from PATH) fails the suite instead of passing unseen
# (bash 4 and later; bash 3.2 ignores it). Bash runs the handler in a process
# of its own, where a count is lost: it signals the suite's shell, which counts.
command_not_found_handle() { printf '%s: command not found\n' "$1" >&2; kill -USR1 "$$"; return 127; }
trap 't_fail "a command was not found"' USR1

# t_scratch VAR [NAME]: a scratch directory under TMPDIR (macOS places a bare
# `mktemp -d` outside it), its path in VAR, removed on exit. A suite that
# cannot make one stops here, failed, never going on with an empty path.
# Call it as `declare VAR; t_scratch VAR`: shellcheck cannot see printf -v.
_T_SCRATCH=()
t_scratch() {
    # a private name: a local named like the caller's VAR would take the value
    local _t_dir
    if ! _t_dir="$(mktemp -d "${TMPDIR:-/tmp}/${2:-$(basename "$0" .sh)}.XXXXXX")" || ! _t_dir="$(cd "${_t_dir}" && pwd)"; then
        t_fail "cannot create a scratch directory under ${TMPDIR:-/tmp}"
        exit 1
    fi
    _T_SCRATCH+=("${_t_dir}")
    printf -v "$1" '%s' "${_t_dir}"
}

t_finish() {
    # a suite that ran no check proved nothing
    [[ $((_T_PASSED + _T_SKIPPED)) -gt 0 ]] || t_fail "no check ran"
    printf '%s: %d passed, %d failed, %d skipped\n' "$(basename "$0")" "${_T_PASSED}" "${_T_FAILED}" "${_T_SKIPPED}"
    [[ "${_T_FAILED}" -eq 0 ]]
}

# Every `git ls-files` loop runs zero times when git cannot read the tree
# (no .git, dubious ownership): such a run is hollow, never green. T_ALLOW_NO_GIT=1
# excuses only a tree that has no .git at all (a scratch copy), never a clone git refuses.
if [[ "${T_ALLOW_NO_GIT:-}" != 1 || -e "${T_ROOT}/.git" ]] && [[ -z "$(git -C "${T_ROOT}" ls-files 2>/dev/null | head -n 1)" ]]; then
    t_fail "git lists no tracked file under ${T_ROOT} (not a clone, or safe.directory refuses it)"
fi

# The harness owns the exit handler: it removes every t_scratch, and a suite
# that never reaches t_finish still fails when it recorded a failure.
_t_exit() {
    [[ "${#_T_SCRATCH[@]}" -eq 0 ]] || rm -rf "${_T_SCRATCH[@]}"
    [[ "${_T_FAILED}" -eq 0 ]] || exit 1
}
trap _t_exit EXIT
# hq:end
