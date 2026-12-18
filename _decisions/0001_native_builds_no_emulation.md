# 0001. Native builds, no emulation

- Status: Accepted (2026-10-19)
- SPEC: §3, §15

## Context

The images ship for `linux/amd64` and `linux/arm64`. One runner can build both through QEMU, but the images boot systemd, and the build and the smoke suite must run the real thing.

## Decision

Every build and every test runs on a runner of the architecture it targets: `ubuntu-24.04` for amd64, `ubuntu-24.04-arm` for arm64. Emulation is refused anywhere ([SPEC 3](../docs/SPEC.md), principle 5; invariant in SPEC 15).

## Rejected or failed

- Emulated arm64 build on an amd64 runner (2026-10-19): emulated systemd does not initialise its cgroup hierarchy, so `systemctl is-system-running` never answers and the smoke suite cannot prove the contract.
- Build under emulation, test natively (2026-10-19): two mechanisms, and the image that was built is not the image that was tested.

## Consequences

- Two build jobs per run, one per architecture, each taking every image in turn.
- The release depends on GitHub's hosted arm64 runners being available.
- `tests/workflows.sh` refuses `qemu`, `DOCKER_DEFAULT_PLATFORM` and a foreign platform on a runner.
