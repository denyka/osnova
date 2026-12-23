# CLAUDE.md

osnova: slim, multi-architecture base images that boot real systemd as PID 1, published unattended to GHCR.
The standards it is held to come from HQ; this file only points.

## Where things are

| Need | Location |
| --- | --- |
| What the project does and how to use it | `README.md` |
| Checks | `make lint`, `make test`; `make help` lists every target |
| Contribution rules | `CONTRIBUTING.md` |
| Security policy | `SECURITY.md` |
| The specification: every rule | `docs/SPEC.md` |
| Why a rule is what it is, and what was tried and failed | `_decisions/INDEX.md` |
| Every workflow, permission and action | `docs/reference/pipeline.md` |
| Running the images | `docs/how_to/use_the_images.md` |
| How a change to an image, the matrix or the pipeline is made | `.claude/skills/_osnova_development/SKILL.md` |

## Critical rules

- The SPEC wins over code, docs, skills, this file and any conversation. A
  SPEC change is a diff the owner approves first; its commit precedes the
  implementation. Before proposing a change, read `_decisions/INDEX.md`:
  an approach a record lists as rejected or failed comes back only with
  what changed.
- When Claude declines, rejects, amends or proposes something, it gives its
  recommendation and the alternatives, each with its trade-off; the owner
  chooses, and Claude acts on that choice.
- Never bypass pre-commit or commit signing; a red hook is fixed, not skipped.
- The gate runs bare and alone: `make lint`, `make test`,
  `bash tests/<suite>.sh`, `git commit -F <file>`, and so do `git switch`,
  `git checkout`, `git stash`, `git merge` and `git rebase`. A pipe, a
  redirect, a chain or a `cd` in front keeps it inside the sandbox, where it
  fails.
- Local changes and local commits only. Push, pull request, tag and release
  are the owner's actions.
- Commits, tags, pull requests and release notes carry no AI attribution:
  no `Co-Authored-By` trailer, no generated-by line.
- Images are built, scanned and booted locally; nothing is ever published from a developer machine. The release workflow alone pushes, tags and signs.
- Secrets never enter the repository, a log or a command argument. Class S
  paths (keys, keyrings, tokens, `.env` files, `settings.local.json`,
  Terraform state and variables) are never read, printed or copied.
- No memory: nothing is written to auto memory or to a memory file. Durable
  knowledge goes to the SPEC, a decision record, `docs/` or a skill.
- `CHANGELOG.md` gains an `[Unreleased]` line for every user-visible change.

## Model triage

| Model | Use for |
| --- | --- |
| opus or fable | architecture and cross-cutting changes |
| sonnet | features, fixes, tests, reviews |
| haiku | typo, comment and single-line lint fixes |
