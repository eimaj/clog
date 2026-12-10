## REMOVED Requirements

### Requirement: post-edit-log-check.sh
**Reason**: `post-write-clog.sh` logs every edit, so the edit counter resets each time and the warning never fires.
**Migration**: Delete the `~/.claude/hooks/post-edit-log-check.sh` symlink and its `settings.json` entries.

### Requirement: post-log-reminder.sh self-log
**Reason**: The `LEARNING` entries it wrote were noise for skills-retro.
**Migration**: None. The warning on stdout is unchanged.

## MODIFIED Requirements

### Requirement: post-log-reminder.sh warning
On PostToolUse for Bash and Agent, the hook SHALL print `WARNING: Last log entry was <N>m ago. Log actions with: clog <TYPE> "<summary>"` to stdout when today's log file is older than `reminder_threshold_seconds`, or `WARNING: No log entries today. …` when the file does not exist. A threshold of `0` SHALL disable the hook. It SHALL write nothing to the log.

#### Scenario: Stale log
- **WHEN** today's file was last modified longer ago than the threshold and no marker is fresh
- **THEN** the warning is printed on stdout and no entry is appended

#### Scenario: No file today
- **WHEN** today's file does not exist
- **THEN** the "No log entries today" warning is printed on stdout and no file is created

### Requirement: Installer coverage
`setup.sh` SHALL symlink `post-action-log.sh`, `post-log-reminder.sh`, `post-write-clog.sh` and `pre-agent-clog.sh` into `~/.claude/hooks/`, and SHALL also symlink `bin/clog` there as `clog.sh`. A `clog.sh` whose `realpath` equals that of this repo's `bin/clog` (relative link, `/private` prefix or chained symlinks included) SHALL NOT count as an existing install; a link to another clone or a regular file SHALL. `$AI_LOG_ROOT` SHALL NOT.

#### Scenario: Symlinks after wiring
- **WHEN** `setup.sh` wires Claude Code
- **THEN** `~/.claude/hooks/` contains symlinks for all four hooks and `clog.sh`

#### Scenario: Re-run after install
- **WHEN** `~/.claude/hooks/clog.sh` links to this repo's `bin/clog` and `setup.sh` runs without `--migrate`
- **THEN** it does not stop with the existing-install warning

### Requirement: Installer hook registration
`setup.sh` SHALL register all four hooks in an existing `~/.claude/settings.json` through one routine, `register_hook EVENT TOOL HOOK_PATH`, called once per (event, tool, hook), and SHALL skip registration when the file is absent. Each call is evaluated independently, so an earlier registration never blocks a later one.

#### Scenario: Fresh install with settings.json
- **WHEN** `setup.sh` wires Claude Code and `settings.json` exists with none of the hooks registered
- **THEN** under `PostToolUse` it gains `post-action-log.sh` and `post-log-reminder.sh` on Bash, `post-write-clog.sh` on Edit, Write, MultiEdit and NotebookEdit, and `post-log-reminder.sh` on Agent; under `PreToolUse` it gains `pre-agent-clog.sh` on Agent

#### Scenario: Re-run with the edit hook present
- **WHEN** `post-write-clog.sh` is already registered on the edit tools but the Agent and `pre-agent-clog.sh` registrations are missing
- **THEN** the missing registrations are added and nothing already present is duplicated
