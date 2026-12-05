#!/usr/bin/env bash
# run.sh — execute every tests/*.sh and fail if any fails. The suites are
# independent (each works in its own scratch tree), so up to T_JOBS (default:
# the CPU count) run at once, each killed with its children after T_TIMEOUT
# seconds (default 600); their output is printed in name order once all have
# finished. A suite also fails when it never prints its `N passed, M failed,
# K skipped, L local-only` summary, so a script that exits early or forgets
# t_finish cannot pass by accident; the skips of every suite are totalled at the end.
set -u
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# runner settings (read from the environment, never unset by the harness):
# T_JOBS suites at a time, default the CPU count; T_TIMEOUT seconds per suite
cpus="$(getconf _NPROCESSORS_ONLN 2>/dev/null || nproc 2>/dev/null || echo 2)"
[[ "${cpus}" =~ ^[1-9][0-9]*$ ]] || cpus=2
jobs_max="${T_JOBS:-${cpus}}"
limit="${T_TIMEOUT:-600}"
for v in jobs_max limit; do
    if ! [[ "${!v}" =~ ^[1-9][0-9]*$ ]]; then
        printf 'tests: T_JOBS and T_TIMEOUT must be positive integers\n' >&2
        exit 1
    fi
done
logs="$(mktemp -d "${TMPDIR:-/tmp}/run_tests.XXXXXX")" || exit 1
trap 'rm -rf "${logs}"' EXIT
failed=0
ran=0
skipped=0
local_only=0
suites=()
for t in "${root}"/tests/*.sh; do
    [[ "$(basename "${t}")" == "run.sh" ]] && continue
    suites+=("${t}")
done
# start order (the report below stays in name order): the suites known to run longest first, so the
# last one to start is a short one and the run ends with the long pole, not after it; then the suites
# that need a pseudo-terminal, whose fixed time limit a loaded machine would overrun (T_PTY_LIMIT);
# then the rest. An unlisted or renamed suite is simply not "long": the order is never a correctness matter.
longest_first="fleet_scaffolds fleet_scaffolds_shapes fleet_audit fleet_skills jira_workspace home vault release pins backup deploy claude_layer"
order=()
for n in ${longest_first}; do
    [[ -f "${root}/tests/${n}.sh" ]] && order+=("${root}/tests/${n}.sh")
done
for t in ${suites[@]+"${suites[@]}"}; do
    case " ${order[*]-} " in *" ${t} "*) continue ;; esac
    grep -qE '(pty_run|pty_kind|ptyput)' "${t}" && order+=("${t}")
done
for t in ${suites[@]+"${suites[@]}"}; do
    case " ${order[*]-} " in *" ${t} "*) continue ;; esac
    order+=("${t}")
done

# each suite starts in a session of its own (perl's setsid, then exec), so killing its
# process group takes the suite and every child it started; no pgrep or ps needed. A
# session, not only a group: a suite left in a background group of the owner's terminal
# stops for good the moment a bash 4 or newer starts with -i there (it waits for the
# foreground it never gets). Without a controlling terminal there is nothing to wait for
kill_tree() {
    kill -KILL -- "-$1" 2>/dev/null || kill -KILL "$1" 2>/dev/null
    return 0
}

# a slot loop (bash 3.2 has no wait -n): start suites while a slot is free,
# poll the running ones every 0.2 s, kill the one past its time limit
slot_pid=(); slot_name=(); slot_start=()
for ((i = 0; i < jobs_max; i++)); do slot_pid[i]=; slot_name[i]=; slot_start[i]=; done
# the suites are outside the runner's session and process group, so an interrupt would
# leave them running: take them down with it
stop_all() {
    local p
    for p in "${slot_pid[@]}"; do [[ -n "${p}" ]] && kill_tree "${p}"; done
    exit 130
}
trap stop_all INT TERM
next=0
total=${#suites[@]}
active=0
while [[ "${next}" -lt "${total}" || "${active}" -gt 0 ]]; do
    for ((i = 0; i < jobs_max; i++)); do
        if [[ -n "${slot_pid[i]}" ]]; then
            now="$(date +%s)"
            if ! kill -0 "${slot_pid[i]}" 2>/dev/null; then
                wait "${slot_pid[i]}" 2>/dev/null
                slot_pid[i]=; active=$((active - 1))
            elif [[ $((now - slot_start[i])) -ge "${limit}" ]]; then
                kill_tree "${slot_pid[i]}"
                wait "${slot_pid[i]}" 2>/dev/null
                printf '124 %s\n' "$((now - slot_start[i]))" > "${logs}/${slot_name[i]}.rc"
                : > "${logs}/${slot_name[i]}.timeout"
                slot_pid[i]=; active=$((active - 1))
            fi
        fi
        if [[ -z "${slot_pid[i]}" && "${next}" -lt "${total}" ]]; then
            t="${order[next]}"; next=$((next + 1))
            n="$(basename "${t}" .sh)"
            # shellcheck disable=SC2016  # the wrapper's text expands in the child shell
            perl -MPOSIX -e 'POSIX::setsid() != -1 or setpgrp(0, 0); exec @ARGV' bash -c 'start="$(date +%s)"; bash "$1" > "$2" 2>&1; printf "%s %s\n" "$?" "$(( $(date +%s) - start ))" > "$3"' _ "${t}" "${logs}/${n}.out" "${logs}/${n}.rc" &
            slot_pid[i]=$!; slot_name[i]="${n}"; slot_start[i]="$(date +%s)"; active=$((active + 1))
        fi
    done
    [[ "${next}" -lt "${total}" || "${active}" -gt 0 ]] && sleep 0.2
done
for t in ${suites[@]+"${suites[@]}"}; do
    n="$(basename "${t}" .sh)"
    ran=$((ran + 1))
    rc=; secs=
    if [[ ! -f "${logs}/${n}.rc" ]] || ! read -r rc secs < "${logs}/${n}.rc" || [[ -z "${rc}" ]]; then
        printf 'FAIL  %s: no exit status recorded (the suite was killed)\n' "${n}.sh" >&2
        failed=$((failed + 1))
        continue
    fi
    printf '==> %s (%ss)\n' "${n}.sh" "${secs}"
    if [[ -f "${logs}/${n}.timeout" ]]; then
        printf 'FAIL  %s: killed after %ss, over the T_TIMEOUT limit of %ss\n' "${n}.sh" "${secs}" "${limit}" >&2
    fi
    out="$(cat "${logs}/${n}.out")"
    printf '%s\n' "${out}"
    if [[ "${rc}" -ne 0 ]]; then
        failed=$((failed + 1))
    elif ! summary="$(grep -E "^${n}\\.sh: [0-9]+ passed, [0-9]+ failed, [0-9]+ skipped, [0-9]+ local-only\$" <<<"${out}" | tail -n 1)" || [[ -z "${summary}" ]]; then
        printf 'FAIL  %s: no summary line (t_finish not reached)\n' "${n}.sh" >&2
        failed=$((failed + 1))
    else
        s="${summary% skipped, *}"; skipped=$((skipped + ${s##* }))
        s="${summary% local-only}"; local_only=$((local_only + ${s##* }))
    fi
done
[[ $((skipped + local_only)) -eq 0 ]] || printf 'tests: %d check(s) skipped, %d local-only\n' "${skipped}" "${local_only}"
if [[ "${failed}" -ne 0 ]]; then
    printf 'tests: %d suite(s) failed\n' "${failed}" >&2
    exit 1
fi
# an empty tests/ is not a passing test suite
if [[ "${ran}" -eq 0 ]]; then
    printf 'tests: no suite under tests/ (write tests/<name>.sh with the harness)\n' >&2
    exit 1
fi
printf 'tests: all suites passed\n'
