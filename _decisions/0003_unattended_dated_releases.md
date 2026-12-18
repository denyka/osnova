# 0003. Unattended dated releases

- Status: Accepted (2026-10-19)
- SPEC: §8.1, §8.2, §8.7, §14

## Context

A base image has no interface with breaking changes. Its value is freshness: upstream patches applied and a known state recorded. The project has one owner and no collaborators.

## Decision

Releases are calendar-versioned by build date (`vYYYY.MM.DD`, image tag `YYYY.MM.DD`) and run unattended: monthly, on the daily watch's dispatch, or by hand ([SPEC 8.1, 8.2](../docs/SPEC.md)). Every gate runs on every release; a failure publishes nothing and opens an issue.

## Rejected or failed

- Semantic versioning with manual tags (2026-10-19): nothing in a base image is an interface, and a human in the loop makes patches late.
- Scheduled rebuilds without gates (2026-10-19): an unreviewed image would publish with known fixable findings or a broken boot.
- Drift reported as issues for the owner to act on (2026-10-19): it turns every upstream patch into manual work.

## Consequences

- A release is a date; one per UTC day, a second fails in `prepare` on purpose.
- Old images accumulate known vulnerabilities, so retention keeps `latest`, every dated tag younger than ninety days and never fewer than the five newest a release names ([SPEC 8.7](../docs/SPEC.md)). A count alone was the first design; the watch rebuilds on every base move, so five releases can be days apart, and age is what a consumer can plan around. A pin older than that stops resolving; the git tag, release and `record.json` stay.
- A publish that fails part way leaves dated tags no release names; retention deletes them ([SPEC 8.6](../docs/SPEC.md)).
- Release notes are generated from the signed record, not written in the changelog: a departure from HQ declared in [SPEC 14](../docs/SPEC.md).
