#!/usr/bin/env bash
# hq:begin _std_docker/hook_tools_hadolint.sh
hadolint_hook_tools() (
    # The hadolint hook runs the binary on PATH: the release download for Linux
    # x86-64, checked against the sha256 recorded beside its version, installed
    # into /usr/local/bin.
    set -euo pipefail
    cd "$(mktemp -d)"
    v=v2.15.1
    curl -fsSL --proto '=https' --retry 3 --retry-all-errors -o hadolint \
        "https://github.com/hadolint/hadolint/releases/download/${v}/hadolint-linux-x86_64"
    printf '%s  %s\n' c7187db94eeeeca956519a6af171adc31453941a1e777961f6e680f697c8c507 hadolint | sha256sum --check --strict
    if [ -w /usr/local/bin ]; then s=; else s=sudo; fi
    ${s} install -m 0755 hadolint /usr/local/bin/
); hadolint_hook_tools || exit 1
# hq:end
