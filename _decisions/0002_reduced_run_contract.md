# 0002. The reduced run contract

- Status: Accepted (2026-10-19), revised 2026-12-18 and 2026-12-23
- SPEC: §4.1, §4.2, §7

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

On 2026-12-18 HQ's Molecule form (HQ decision 0016) was measured on the six images:

| Form | Docker Desktop, arm64, no AppArmor | GitHub `ubuntu-24.04` and `ubuntu-24.04-arm`, AppArmor on |
| --- | --- | --- |
| Host namespace, cgroup tree read-write, tmpfs `/run`, `/run/lock`, `/tmp`, default capabilities and AppArmor | all six `running` | all six `running`, both architectures (probe PR #20) |
| The same without the tmpfs `/run/lock` | debian12 and ubuntu2404 exit, debian13 `degraded` (`run-lock.mount` failed), the others `running` | not run |

systemd 252 and 255 exit when they cannot mount `/run/lock`, which needs `CAP_SYS_ADMIN`; 257 marks the mount failed and continues `degraded`. With Docker mounting all three filesystems, systemd mounts nothing that the default AppArmor profile refuses.

On 2026-12-22 HQ decision 0016 added `CAP_NET_ADMIN` to every Molecule platform, and no other capability, never on the host network: the ansible repository's firewall role loads nftables rules, and Molecule replaces a scenario's `platforms` list, so one scenario cannot add it alone. On 2026-12-23 HQ named every platform `<distro>.molecule.test`. osnova's how-to still gave a block named `instance` without the capability and called it the contract verbatim, and the SPEC and the threat model said Molecule added no capability (the ansible repository's request, 2026-12-23). The capability also changes what systemd starts: units gated on `ConditionCapability=CAP_NET_ADMIN` no longer skip themselves, and HQ 0016 listed the boot under it as not yet verified.

## Decision

- The run contract is HQ's Molecule form without its capability: `--cgroupns=host`, the read-write cgroup mount and tmpfs `/run`, `/run/lock` and `/tmp`, with Docker's default capabilities, seccomp and AppArmor profiles ([SPEC 7.1](../docs/SPEC.md)). It adds no capability; `privileged` is never documented.
- Molecule's form is that contract plus `capabilities: [NET_ADMIN]` and no other capability, never on the host network, each platform named `<distro>.molecule.test`, as HQ's Molecule configuration carries it ([SPEC 7.2](../docs/SPEC.md), HQ decision 0016). On Docker's bridge the capability reaches the container's own interfaces, routes and netfilter tables, never the Docker host's.
- The smoke suite boots the contract on every pull request and every release build, on both architectures, boots a second container under it to compare machine ids, and boots a third under the Molecule form, which must reach `running` as well.

## Rejected or failed

- Private cgroup namespace (2026-10-19): the container exits at once on the spike host; on GitHub's runners it cannot create `/init.scope` (HQ decision 0016).
- Host namespace without a capability or tmpfs mounts (2026-10-19): Debian boots `degraded`, which the smoke suite treats as a failure.
- `--privileged` as the documented form (2026-10-19): roughly host root for a need that one capability meets.
- `--security-opt writable-cgroups=true` (2026-10-20): refused by Docker 29.8.2; re-tried when a Docker release documents it.
- `--tmpfs /run` alone instead of `apparmor=unconfined` (2026-10-21): `degraded` on GitHub's runners.
- A project AppArmor profile (2026-10-21): it would have to be installed on every host first.
- `--privileged` as the Molecule compatibility form (2026-10-19 to 2026-12-18): every capability and host device and no seccomp, for a driver that boots without it, and a privileged boot on the runner that then publishes. Replaced by the Molecule form.
- `--cap-add SYS_ADMIN` with `--security-opt apparmor=unconfined` as the documented contract (2026-10-21 to 2026-12-18): it booted, but added a capability and lifted the AppArmor profile so that systemd could mount `/run` itself; with Docker mounting the three tmpfs filesystems neither is needed, as the 2026-12-18 measurements show. Replaced by the Molecule form.
- One documented form for `docker run` and Molecule alike (2026-12-18 to 2026-12-23): HQ's Molecule form adds `NET_ADMIN`, so "the same contract" understated what a Molecule container holds. Replaced by the contract and the Molecule form beside it.
- Leaving osnova at no capability and calling `NET_ADMIN` the ansible repository's addition (2026-12-23): true of who asked for it, false of what the documented block runs under.
- `NET_ADMIN` in the `docker run` contract too (2026-12-23): nothing in the images needs it; it is the Molecule configuration's, for roles that load netfilter rules.

## Consequences

- The contract is not isolation: the container writes the host's whole cgroup tree. [Security](../docs/security.md) states the exposure.
- The contract is stated for cgroup v2 hosts.
- `docker run` takes three `--tmpfs` flags; the earlier flags still boot the images but are no longer documented or tested.
- The `docker run` command and the Molecule platform block are in [use the images](../docs/how_to/use_the_images.md), the block pinned by dated tag and digest; the block follows HQ's platform entry, so a change to HQ's form changes it.
- osnova's gate proves the Molecule form boots; whether `nft` loads a ruleset under it is the ansible repository's firewall scenario to show.
