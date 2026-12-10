## Why

`post-edit-log-check.sh` cannot warn in practice: `post-write-clog.sh` logs a `CODE` entry on every edit, which moves the log file's mtime and resets the edit counter. `post-log-reminder.sh` writes a `LEARNING` with `kpi` `prompt_gap` each time it warns, 4 to 6 a day, and those entries pollute the skills-retro data. Hand-logging is now only for DECISION, FOLLOWUP, LEARNING and MCP ACTION entries, so neither nag has a job.

## What Changes

- **BREAKING** Remove `hooks/post-edit-log-check.sh`, `CLOG_EDIT_THRESHOLD`, and the `setup.sh` symlink and registration for it. The hook count drops from five to four.
- `post-log-reminder.sh` still prints its warnings and keeps its throttle, but writes no log entry.

## Impact

- Affected specs: hooks
- Affected code: `hooks/post-edit-log-check.sh`, `hooks/post-log-reminder.sh`, `setup.sh`, `tests/cli/run.sh`, `README.md`, `docs/INTEGRATIONS.md`, `docs/api/index.html`, `skills/clog-sweep/SKILL.md`
