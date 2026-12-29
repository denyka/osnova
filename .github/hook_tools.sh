#!/usr/bin/env bash
# hq:begin _std_docker/hook_tools_hadolint.sh
hadolint_hook_tools() (
    # The hadolint hook runs the binary on PATH: the release download for Linux
    # x86-64, checked against the sha256 recorded beside its version, installed
    # into /usr/local/bin.
    # One && chain: the call below is tested, so bash ignores errexit in here.
    set -uo pipefail
    v=v2.17.0
    d="$(mktemp -d)" && cd "${d}" &&
        curl -fsSL --proto '=https' --retry 3 --retry-all-errors -o hadolint \
            "https://github.com/hadolint/hadolint/releases/download/${v}/hadolint-linux-x86_64" &&
        printf '%s  %s\n' f6b18723466c74b16396a3d9a7018a7822592978a7246ddb6f4e2de1357706b3 hadolint | sha256sum --check --strict &&
        { if [ -w /usr/local/bin ]; then s=; else s=sudo; fi; } &&
        ${s} install -m 0755 hadolint /usr/local/bin/
); hadolint_hook_tools || exit 1
# hq:end
