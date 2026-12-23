# Use the images

The images are development and test infrastructure. They run as root and
need capabilities a hardened workload would never get. Run them on trusted
development machines and CI runners, never a shared or production host
([security](../security.md)).

## Docker

```bash
docker run -d --name box \
  --cgroupns=host -v /sys/fs/cgroup:/sys/fs/cgroup:rw \
  --tmpfs /run --tmpfs /run/lock --tmpfs /tmp \
  ghcr.io/denyka/osnova/debian13:latest
docker exec box systemctl is-system-running --wait
```

The image's command is `/sbin/init`, so none is given. The wait prints
`running` when the system is up. No capability is added and Docker's
default seccomp and AppArmor profiles stay.

| Flag | Why |
| --- | --- |
| `--cgroupns=host` | systemd manages its own hierarchy; a private namespace does not boot on GitHub's runners |
| `-v /sys/fs/cgroup:/sys/fs/cgroup:rw` | systemd needs the cgroup tree writable |
| `--tmpfs /run`, `--tmpfs /run/lock`, `--tmpfs /tmp` | Docker mounts what systemd would otherwise mount itself, which Docker's default capabilities and AppArmor profile refuse; without the `/run/lock` tmpfs, debian12 and ubuntu2404 exit at boot and debian13 comes up `degraded` |

The bind mount exposes the Docker host's whole cgroup tree, writable: run
the images only on trusted machines and ephemeral CI runners. The host
must run cgroup v2; a cgroup v1 host is not supported
([SPEC 7.1](../SPEC.md)).

## What the images do at boot

- Each container generates a fresh machine id on its first boot; the image
  carries none, so two containers never share one.
- The units that touch hardware or kernel interfaces and four maintenance
  timers (`apt-daily.timer`, `apt-daily-upgrade.timer`, `dpkg-db-backup.timer`,
  `fstrim.timer`) are masked, so a clean image reaches `running` and no
  background `apt-get update` races your tooling for the dpkg lock
  ([images](../reference/images.md)).
- The Ubuntu images carry no `ubuntu` user: uid 1000 is free for the users
  your tooling creates.

The pull path is `ghcr.io/denyka/osnova/<image>:<tag>`; the image names
are in [images](../reference/images.md).

## Molecule

Molecule's docker driver boots the images under the `docker run` contract
plus `NET_ADMIN`, never `privileged` ([SPEC 7.2](../SPEC.md)). The block is
the platform entry of HQ's Molecule configuration (HQ decision 0016):

```yaml
platforms:
  - name: debian13.molecule.test
    image: ghcr.io/denyka/osnova/debian13:<YYYY.MM.DD>@sha256:<index digest>
    pre_build_image: true
    command: /sbin/init
    cgroupns_mode: host
    capabilities: [NET_ADMIN]
    volumes:
      - /sys/fs/cgroup:/sys/fs/cgroup:rw
    tmpfs:
      - /run
      - /run/lock
      - /tmp
```

`command: /sbin/init` stays: the driver replaces the image's command
otherwise. Every mount is needed, as for `docker run`. `NET_ADMIN` is
Molecule's addition, so that a role loading nftables rules runs in any
scenario, and no other capability is added. Never pair it with
`network_mode: host`: on Docker's bridge it reaches only the container's own
interfaces, routes and netfilter tables. A platform is named
`<distro>.molecule.test`, a full host name under the reserved `.test`
domain, so a role that names the host after its inventory name runs
unchanged. Pin the image by dated
tag and index digest (see [Pinning](#pinning)); the digests are in each
release's notes.

## Podman

Podman detects an init image and runs it in systemd mode with no flags:

```bash
podman run -d ghcr.io/denyka/osnova/debian13:latest
```

CI never exercises Podman. To check an image locally, load it from Docker
and run the smoke suite, which boots under Podman only when
`podman image exists` is true:

```bash
docker save ghcr.io/denyka/osnova/debian13:latest | podman load
make smoke IMAGE=ghcr.io/denyka/osnova/debian13:latest
```

## The apt cache

The `deb` images ship without package lists. Run `apt-get update` before
the first `apt-get install`. The `el` images carry `dnf` and `microdnf`,
neither of which needs such a step.

## Pinning

| Pin | Form | Lasts |
| --- | --- | --- |
| Latest | `debian13:latest` | moves on every release |
| Dated tag | `debian13:2026.10.19` | ninety days, and in any case while it is one of the five newest releases |
| Digest | `debian13@sha256:<digest>` | as long as the dated tag it came from exists |
| Dated tag and digest | `debian13:2026.10.19@sha256:<digest>` | as the dated tag; the pull refuses anything but that index, and the tag says how old it is |

Retention deletes a dated tag once it is older than ninety days and five
newer releases exist ([tags](../reference/tags.md)). To pin for longer,
mirror the image into a registry you control. The digest is the
multi-architecture index digest; it is listed in the release notes and in `record.json` ([verify a release](verify_a_release.md)).
