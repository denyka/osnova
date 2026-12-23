#!/usr/bin/env bash
# hq:begin _std_docker/hook_tools_hadolint.sh
hadolint_hook_tools() (
    # The hadolint hook runs the binary on PATH: the release download for Linux
    # x86-64, checked against the sha256 recorded beside its version, installed
    # into /usr/local/bin.
    # One && chain: the call below is tested, so bash ignores errexit in here.
    set -uo pipefail
    v=v2.16.1
    d="$(mktemp -d)" && cd "${d}" &&
        curl -fsSL --proto '=https' --retry 3 --retry-all-errors -o hadolint \
            "https://github.com/hadolint/hadolint/releases/download/${v}/hadolint-linux-x86_64" &&
        printf '%s  %s\n' a61d39d96e6567f80066a978f37374116392ebae7024f1e09130eb1c96402244 hadolint | sha256sum --check --strict &&
        { if [ -w /usr/local/bin ]; then s=; else s=sudo; fi; } &&
        ${s} install -m 0755 hadolint /usr/local/bin/
); hadolint_hook_tools || exit 1
# hq:end
