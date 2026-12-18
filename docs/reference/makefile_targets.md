# Makefile targets

`make` or `make help` prints the list. Source: `Makefile`.

## Quality

| Target | Help | Tunables |
| --- | --- | --- |
| `install_hooks` | Install the git hooks (the hook types the pre-commit config names) | `PRE_COMMIT_BIN` |
| `lint` | Run every linter (pre-commit on all files; the suites run in make test) | `PRE_COMMIT_BIN` |
| `format` | Auto-fix whitespace, end-of-file and the types' formatting | `PRE_COMMIT_BIN` |
| `test` | Run the tests of every type the repository declares | |
| `clean` | Remove throwaway scratch and editor leftovers | |

`help` (Show this help) sits outside every group and is the default goal.
`test` runs `test_shell`, which runs `tests/run.sh` (every suite under
`tests/` but the smoke suite); `test_shell` has no help string, so
`make help` does not list it. The smoke suite needs a built image and runs
through `make smoke` ([SPEC 11](../SPEC.md)).

## Images

| Target | Help | Tunables |
| --- | --- | --- |
| `build` | Resolve the bases, then bake every target for this host's architecture, loaded locally | |
| `smoke` | Boot IMAGE=<ref> under both run contracts and assert the systemd contract | `IMAGE` |
| `scan` | Trivy IMAGE=<ref> with the pipeline's settings: fixable HIGH and CRITICAL fail | `IMAGE` |
| `digests` | Print the live base digests the next build would use | |

`scan` scans the local image only (`--image-src docker`), never the
registry. `IMAGE` defaults to `ghcr.io/denyka/osnova/debian13:latest`.
`make build` loads that tag for the host's architecture. Nothing in the
Makefile publishes ([SPEC 14](../SPEC.md)).
