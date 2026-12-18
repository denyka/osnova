# 0002. The reduced run contract and the Molecule form

- Status: Accepted (2026-10-19), revised 2026-12-18
- SPEC: §4.2, §7

## Context

Booting systemd in Docker is commonly done with `--privileged`. A spike on a cgroup v2 host (Docker Desktop, no AppArmor) tried the smaller settings:

| Setting | Result |
| --- | --- |
| Private cgroup namespace (Docker's default) | Exits at once |
| Host cgroup namespace, cgroup mount read-write, no added capability | Boots `degraded` on Debian |
| The same with `SYS_ADMIN` | `running` |
| `--privileged` | `running`, with far more exposure |

On 2026-10-20 Docker's proposed `--security-opt writable-cgroups=true`, which would let systemd boot in a private cgroup namespace without the host mount, was tried on Docker 29.8.2: the client refuses the option.

On 2026-10-21 the first gate run on GitHub's Ubuntu runners did not boot the contract: PID 1 exited before the first unit. Docker's default AppArmor profile denies every `mount`, whatever the capability set, and systemd mounts a tmpfs on `/run` at boot; refusing `mount` through a seccomp profile reproduced the exit locally. With `/run` alone pre-mounted by Docker, systemd started but `systemd-sysusers` and `systemd-tmpfiles-setup` failed their own mount sandboxing and the system was `degraded`. A profile of the project's own would have to be installed on every host before the first run.

On 2026-12-18 HQ's Molecule form (HQ decision 0018) was measured on the six images:

| Form | Docker Desktop, arm64, no AppArmor | GitHub `ubuntu-24.04` and `ubuntu-24.04-arm`, AppArmor on |
| --- | --- | --- |
| Host namespace, cgroup tree read-write, tmpfs `/run`, `/run/lock`, `/tmp`, default capabilities and AppArmor | all six `running` | all six `running`, both architectures (probe PR #20) |
| The same without the tmpfs `/run/lock` | debian12 and ubuntu2404 exit, debian13 `degraded` (`run-lock.mount` failed), the others `running` | not run |

systemd 252 and 255 exit when they cannot mount `/run/lock`, which needs `CAP_SYS_ADMIN`; 257 marks the mount failed and continues `degraded`. With Docker mounting all three filesystems, systemd mounts nothing that the default AppArmor profile refuses.

## Decision

- The documented contract is `--cgroupns=host`, the read-write cgroup mount, `--cap-add SYS_ADMIN` and `--security-opt apparmor=unconfined` ([SPEC 7.1](../docs/SPEC.md)). `apparmor=unconfined` lifts the profile and nothing else; a host without AppArmor ignores it.
- Molecule boots the images in the Molecule form ([SPEC 7.2](../docs/SPEC.md)): the host's cgroup namespace, the cgroup tree read-write, tmpfs `/run`, `/run/lock` and `/tmp`, never `privileged`.
- The smoke suite boots both on every pull request and every release build, on both architectures.

## Rejected or failed

- Private cgroup namespace (2026-10-19): the container exits at once on the spike host; on GitHub's runners it cannot create `/init.scope` (HQ decision 0018).
- Host namespace without a capability or tmpfs mounts (2026-10-19): Debian boots `degraded`, which the smoke suite treats as a failure.
- `--privileged` as the documented form (2026-10-19): roughly host root for a need that one capability meets.
- `--security-opt writable-cgroups=true` (2026-10-20): refused by Docker 29.8.2; re-tried when a Docker release documents it.
- `--tmpfs /run` alone instead of `apparmor=unconfined` (2026-10-21): `degraded` on GitHub's runners.
- A project AppArmor profile (2026-10-21): it would have to be installed on every host first.
- `--privileged` as the Molecule compatibility form (2026-10-19 to 2026-12-18): every capability and host device and no seccomp, for a driver that boots without it, and a privileged boot on the runner that then publishes. Replaced by the Molecule form.

## Consequences

- Neither form is isolation; [security](../docs/security.md) states each exposure. Both write the host's cgroup tree.
- The contract is stated for cgroup v2 hosts.
- The documented contract is no longer the least that boots: the Molecule form holds fewer privileges. Making it the one documented contract is a separate SPEC change.
- The Molecule platform block is in [use the images](../docs/how_to/use_the_images.md), pinned by dated tag and digest.
