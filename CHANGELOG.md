<!-- hq:begin _setup_docs/changelog_header.md.fragment -->
# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/);
the versioning scheme is the one `docs/SPEC.md` states.

## [Unreleased]
<!-- hq:end -->

### Changed

- Aligned with HQ's latest templates: `make clean` comes from HQ's quality block in place of osnova's copy; `.gitignore` ignores Claude Code's nested `.claude/.cc-writes/`; hadolint v2.16.1 in the hook and the CI install, Node 26.15.0 in the lint workflow, and the pre-commit requirements refreshed; `CLAUDE.md` carries the fleet's critical rules, among them a recommendation with its alternatives whenever Claude declines or proposes something.
- Aligned with HQ v2026.12.29: `.claude/settings.json` is HQ's short fleet skeleton plus osnova's own publishing denies, the rest coming from HQ's user-level settings; the test harness counts a missing command as a failure on bash 4 and later; `.dockerignore` excludes more key files and matches at every depth; both `.gitignore` files ignore `.pypirc`; hadolint v2.17.0, shellcheck v0.12.0.1, Node 26.15.1 and the pre-commit requirements refreshed.

### Security

- Molecule's form adds `NET_ADMIN`, and no other capability, never on the host network (HQ decision 0016): the how-to's platform block is HQ's entry, named `debian13.molecule.test` with `capabilities: [NET_ADMIN]`, and the SPEC, the threat model and the README state what the capability reaches. The `docker run` contract still adds no capability. The smoke suite boots a third container under the Molecule form, which must reach `running`.

## [2026.12.23] - 2026-12-23

### Changed

- Docs: HQ's decision records are cited by the numbers HQ regrouped them under (HQ decision 0016 for the Molecule form).

## [2026.12.19] - 2026-12-19

### Changed

- Aligned further with HQ v2026.12.29, ahead of its release: names take `_` (`make install_hooks`, `make test_shell`, the `no_ai_attribution` hook, the decision record files); the lint workflow scans for secrets before running the hooks; yamllint takes ansible-lint's rules; HQ's hadolint configuration replaces osnova's stricter one and the inline package-rule ignores; the SPEC carries no version or visibility row; the Claude settings no longer allow-list the gate, which runs bare.
- Docs: pinning by dated tag and index digest is documented; the pipeline and Makefile references match the five workflows and `make help`; the required lint check is named `lint`; the decision records take HQ's record shape.

### Security

- Molecule boots the images without `privileged`: the host's cgroup namespace, the cgroup tree read-write and tmpfs `/run`, `/run/lock`, `/tmp` (HQ decision 0016). The smoke suite boots that form instead of `--privileged`, so no privileged container runs on the publishing runner; it reaches `running` on all six images and both architectures on GitHub's runners.
- The run contract is that same form: it adds no capability and keeps Docker's default AppArmor profile, with `--tmpfs /run --tmpfs /run/lock --tmpfs /tmp` in place of `--cap-add SYS_ADMIN --security-opt apparmor=unconfined`. The earlier flags still boot the images but are no longer documented or tested. The smoke suite boots the one contract, and a second container under it to compare machine ids.

## [2026.12.12] - 2026-12-12

### Changed

- Aligned with HQ v2026.12.29, ahead of its release: the `tests` hook runs at push, so `make lint` and CI no longer skip it; Node 26.14.0 and setup-node v7.2.0 in the lint workflow; the `.claude` ignore rules add more key and credential files and Terraform state.

## [2026.12.09] - 2026-12-09

### Changed

- Brought to HQ v2026.12: the SPEC declares its types, hosting and visibility and its template deviations in HQ's form; the hygiene, hook, Makefile, gitleaks, dependabot, forge, documentation, harness and runner files take their template blocks. The lint workflow runs the hooks and secret scans, the new shell workflow the suites.
- The smoke suite moves to `tests/smoke/smoke.sh`, outside `make test`: `make smoke`, `ci.yml` and `release.yml` run it, and without an image it fails instead of skipping.
- Aligned with HQ's current standard: the Claude settings carry the fleet-skeleton denies (publishing, root-anchored class S reads, gopass, gpg decrypt, git hook and config edits); the security policy, `.gitignore`, `.editorconfig`, `.shellcheckrc`, `.claude/.gitignore`, the test harness and the runner follow HQ's templates.
- The decision records move from `docs/adr/` to `_decisions/` with an index (HQ SPEC 14), which `CLAUDE.md` points to; the SPEC's Status row names its latest approval only.

## [2026.12.03] - 2026-12-03

### Added

- Images: the `deb` images install `dbus`, the system bus that `hostnamectl`, `timedatectl` and `localectl` talk to; the `el` images install `dnf`, the package manager's full command line beside `microdnf` (SPEC 6.2).
- Images: the smoke suite asserts `dnf --version` on `el`, and on `deb` that the system bus answers `busctl` and `hostnamectl` (SPEC 7.4); its `el` service install runs through `dnf`.

### Changed

- Aligned with HQ 1.6: the lint workflow is HQ's current template, on the pinned `ubuntu-24.04` runner, so the section 14 runner deviation is gone; it also audits the hashed pre-commit requirements with Trivy and checks every action pin against the commit its tag names.
- The zizmor and no-AI-attribution hooks, the pre-commit Dependabot entry, HQ's current hygiene, Makefile quality block, test harness and runner.
- The composite build action holds every value it writes to `GITHUB_ENV` to a strict single-line form.
- The pull request gate's layer cache has one scope per UTC day: the base digest alone keyed the upgrade layer, so the gate scanned packages upstream had since fixed and failed where a release passed.
- The smoke suite without an image is a local-only skip, not a pass; the suites take their scratch from the harness.
- The Makefile release block is declared a deviation (SPEC 14): releases stay unattended.
- Pins: `docker/login-action` 4.8.0, `sigstore/cosign-installer` 4.1.4, markdownlint-cli 0.50.1, Trivy 0.76.2, the pip group; this takes in Dependabot's #11 and #12.

## [2026.10.23] - 2026-10-23

### Changed

- The lint workflow is HQ's template verbatim again: the hadolint step comes from the template, so the section 14 row that declared the added step is gone.
- The base resolved at build, the inline package-rule ignores, the root init image and its Trivy exemption are declared as HQ's upstream-tracking class (SPEC 1) instead of four deviations; the statement `# init image: PID 1 runs as root` stands above each `FROM scratch`, and the dead `DL3005` ignore is dropped.

## [2026.10.21] - 2026-10-21

### Added

- The six-image matrix and the family Dockerfiles for AlmaLinux, Debian and Ubuntu.
- The bake file as the one build definition, local and CI.
- The base resolver, the release record and the retention tools.
- The smoke suite and the static suites.
- The shared build action and the `ci.yml`, `release.yml` and `watch.yml` workflows.
- The documentation set and the Claude layer.
- A `changes` job in `ci.yml` that skips `verify` at job level on a documentation-only change, in place of a workflow path filter.
- Images: the smoke suite asserts a fresh machine id per container, different between two containers, and no `ubuntu` user.
- Pipeline: a `prepare` job that resolves the bases once, with their per-architecture digests, and refuses an existing dated tag.
- Pipeline: a GitHub artifact attestation on every published index, and cosign verification of every signature right after signing and again before `latest` moves.
- Pipeline: `record.json` signed as a blob into `record.json.sigstore.json` and released immutably; the watch verifies it before trusting it.
- Pipeline: OCI annotations on every index, so the registry page shows title, description, source, revision and version.
- Pipeline: the registry login happens inside the shared action after the boot, in publish mode only.
- Pipeline: BuildKit, the SBOM generator and Trivy are pinned (images by digest, Trivy by `.github/trivy.sha256`), and runners are pinned to `ubuntu-24.04` and `ubuntu-24.04-arm`.
- Pipeline: the watch is two jobs, scan and dispatch, re-enables both scheduled workflows on every run and does not dispatch while a release run is queued or in progress.
- Pipeline: retention by age, ninety days with a floor of five releases, and deletion of orphaned dated tags no release names.
- Pipeline: `tools/retain.sh` takes the list of tags the GitHub releases name (`--released`), refuses a list that names no dated tag, and prints a summary line of kept, deleted and skipped versions.
- Pipeline: the `release-failed` issue names the failing steps beside the failed jobs, and the shared action logs out of the registry right after the config-digest assertion.
- Pipeline: `prepare` fixes the `created` timestamp once, so a re-run of the failed jobs reproduces byte-identical indexes.
- Pipeline: retention skips only the client errors 400, 404, 409, 410 and 422 and stops on 401, 403, 408, 429 and any other failed delete.
- Pipeline: artifacts that carry the digests and the record between jobs are kept seven days, the re-run window.
- Tests: the smoke suite prints one line on the Docker host, the container's status and its last log lines when a boot fails, the command's output when `python3` or `sudo` fails, and the caller, capabilities and shadow lookup state when `sudo` fails.
- Tests: `tests/layout.sh` asserts every path of SPEC 5; `tests/ci_changes.sh` covers the changes classifier; the workflow, tools and Dockerfile suites hold the rules of this release.

### Changed

- Images: `/etc/machine-id` is empty and `/var/lib/dbus/machine-id` removed, so systemd generates a fresh machine id on every first boot.
- Images: four maintenance timers are masked (`apt-daily.timer`, `apt-daily-upgrade.timer`, `dpkg-db-backup.timer`, `fstrim.timer`), twelve units in all, identical in every family.
- Images: the final stage sets `PATH` and `HOME` and nothing else; build-time variables are `ARG`s of the build stage.
- Images: the `ubuntu` user (uid 1000) is removed from the Ubuntu images.
- Images: locale catalogues are stripped, and every `copyright` file under `/usr/share/doc` is kept.
- Pipeline: cosign signs in the legacy tag form with `--new-bundle-format=false --use-signing-config=false`; cosign 3 verifies it unchanged.
- Pipeline: Trivy runs once per image as JSON and fails only on findings with a fix; the Trivy action is gone, Trivy is downloaded and checked against `.github/trivy.sha256`.
- Pipeline: the exemption file is `.trivyignore.yaml`, scoped to the Dockerfiles, replacing `.trivyignore`.
- Pipeline: a delete GHCR refuses with a client error is reported and skipped, except the transient 408 and 429, which stop the run.
- Pipeline: retention keeps every dated tag younger than ninety days and the five newest named by a release, in place of the five newest alone.
- Pipeline: `promote` verifies the signed index before it moves `latest`; each job states its own permissions.
- Documentation: the run, verify and tag pages follow SPEC revision 2026-10-20.
- Documentation: the pull-request rule and the required checks come from the forge module with the rest of the ruleset; the owner's hand-set list is immutable releases, private vulnerability reporting and the package settings (SPEC revision 2026-10-21).
- Run contract: the documented form adds `--security-opt apparmor=unconfined`; Docker's default AppArmor profile denies every mount and systemd mounts `/run` at boot, so the contract did not boot on a Debian or Ubuntu host. The README, the how-to, the security page, ADR 0002 and the smoke suite carry it (SPEC revision 2026-10-21).

### Fixed

- Pipeline: the push by digest clears the bake file's tag per target and gives the output the untagged name; buildx refuses to push a tagged ref by digest, which failed the first release run in `build` after every image had been scanned and booted.
- Images: the `el` family sets `/etc/shadow` to mode 0600, so `sudo` works on a host whose AppArmor confines `unix_chkpwd`, as Ubuntu 24.04 and the gate's runners do; pam_unix reads the shadow entry through that helper since its CVE-2024-10041 fix and the profile cannot read a 0000 file (SPEC revision 2026-10-21).
- Pipeline: `lint.yml` installs hadolint, pinned and verified against `.github/tools.sha256`, where a Dockerfile exists; the hadolint hook failed every pull request for want of the binary (SPEC revision 2026-10-21).
- Pipeline: the verify checks are two plain jobs named for their platform; a matrix job skipped on a documentation-only pull request never expanded, so its required checks stayed pending and the pull request could not merge (SPEC revision 2026-10-21).
- Pipeline: a failed publish leaves signed, verified dated tags and no `latest`; its orphans are deleted by retention instead of lingering.
- Pipeline: an unreachable registry or an unreadable record fails the watch instead of reading as no drift.
- Pipeline: the watch compares the per-architecture base digests, so an architecture the project does not build no longer triggers a release.
- Documentation: the stale statement that `latest` moves in the publish job, and the `scan` row of the Makefile reference, now match the code.
