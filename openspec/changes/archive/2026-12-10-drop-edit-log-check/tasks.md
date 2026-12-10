# Tasks

## 1. Hooks

- [x] 1.1 Delete `hooks/post-edit-log-check.sh` and its `setup.sh`, README, docs, skill and test references.
- [x] 1.2 Remove the self-log from `hooks/post-log-reminder.sh` and update its tests and docs.

## 2. Verify

- [x] 2.1 `npm run check:cli` passes.
- [x] 2.2 `openspec validate drop-edit-log-check --strict` passes.

## Workflow follow-up

- Archive this change after merge (not in this PR).
- At archive, change "The five Claude Code hooks" to "The four Claude Code hooks" in the Purpose line of `openspec/specs/hooks/spec.md`; the delta cannot change Purpose.
