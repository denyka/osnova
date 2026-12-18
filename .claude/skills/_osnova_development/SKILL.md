---
name: _osnova_development
description: Use when changing an image, the matrix, a Dockerfile, the bake file, a tool under tools/, a suite under tests/ or a workflow in osnova.
---

# osnova development

The SPEC wins ([SPEC 2](../../../docs/SPEC.md)). Read the section that covers
the change before editing:

| Change | SPEC section |
| --- | --- |
| Images, matrix, Dockerfiles, labels | 6 |
| Run contract, smoke suite | 7 |
| Release workflow, retention, permissions | 8 |
| The watch | 9 |
| Suites | 12 |

A SPEC change is a diff the owner approves first.

## Procedure

1. Write the failing check first, in the suite that owns the rule
   (`tests/matrix.sh`, `dockerfiles.sh`, `workflows.sh`, `tools.sh`, `smoke.sh`).
2. Make the change.
3. An image change is proven on this host: `make build`, then
   `make smoke IMAGE=ghcr.io/denyka/osnova/<name>:latest`, which boots the
   documented contract and the Molecule form. Docker Desktop has no
   AppArmor; the pull request's `ci.yml` proves both forms on an AppArmor
   host (SPEC 7.1).
4. `make lint`, then `make test`, each run bare.
5. Run the four HQ checks from HQ's `.claude/tools/`:
   - `check_templates.sh .` reports four `declared:` lines, the SPEC 14
     rows (`makefile_release`, `workflow_docker`, `makefile_docker`,
     `workflow_release_docker`). Anything else is drift.
   - `check_conventions.sh .`, `audit_project.sh .` and
     `audit_security.sh .` report clean. Any finding is new.
6. Add a line under `[Unreleased]` in `CHANGELOG.md` for a user-visible change.

## Hard rules

Nothing is published from a developer machine
([SPEC 13 and 14](../../../docs/SPEC.md)); the invariants every change must
keep are in [SPEC 2](../../../docs/SPEC.md) and its section 15. A SPEC
change is approved by the owner first.

## Pages

- [Use the images](../../../docs/how_to/use_the_images.md)
- [Verify a release](../../../docs/how_to/verify_a_release.md)
- [Add a distro](../../../docs/how_to/add_a_distro.md)
- [Run a release](../../../docs/how_to/run_a_release.md)
- [Pipeline](../../../docs/reference/pipeline.md)
- [Images](../../../docs/reference/images.md)
