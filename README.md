# clog

Logs every meaningful action, decision, and learning from a coding session to a daily JSONL file.

clog is for people who work with AI coding tools (Claude Code, Codex, Cursor, OpenCode) and want the reasoning behind a session to survive `/clear`, autocompaction, and crashes.

> [!IMPORTANT]
> It is a personal tool written with Claude Code, provided as is (see [LICENSE](LICENSE)), with no support and no promise of stability. Please read the code before you rely on it.

## What it does

`clog` appends one JSON line to a daily `.jsonl` file each time you or an agent logs something. The log is append-only, plain text, and readable with `jq`, `grep`, or `tail -f`.

Scripts first, AI second. `clog` and its hooks are plain bash and run without a model. An agent logs by calling the CLI through its shell tool, so logging costs no tokens beyond the command itself. Tools that are not agents can use the local REST API instead (`POST /entries`, `GET /entries`; see [HTTP API](#http-api)).

```json
{"time":"14:32:01","type":"DECISION","summary":"use yq with grep/sed fallback — avoids mandatory dep","repo":"my-repo","session":"abc123"}
{"time":"14:45:00","type":"LEARNING","summary":"rapid-fire edit chain — checkpoint deferred at each pause","family":"interactive","kpi":"failure"}
{"time":"14:50:22","type":"LEARNING","summary":"skill misfire","family":"unknown","kpi":"failure","validation":"unknown_family"}
```

- Nine entry types: `ACTION`, `DECISION`, `CODE`, `PR`, `COMMIT`, `REPO`, `FOLLOWUP`, `LEARNING`, `LESSON`.
- `--family` and `--kpi` values that are not in your config are flagged with a `validation` field. Entries are never rejected.
- Five Claude Code hooks log commits, pushes and PRs, file edits, and subagent dispatches, and warn when the log goes stale.
- Retro skills turn the log into reports and proposed edits to your `CLAUDE.md` and skills.
- An optional local HTTP API (`clog serve`) lets a web page or another tool write and read entries.

Full references: [docs/SCHEMA.md](docs/SCHEMA.md) (JSONL fields), [config/rules.md](config/rules.md) (types, `--family` and `--kpi` rubrics), and [docs/api/index.html](docs/api/index.html) (CLI and HTTP reference, exit codes). The behavioral contract is the OpenSpec baselines in [openspec/specs/](openspec/specs/).

## Install

Requires `bash`, `jq`, and `git`. `yq` is optional.

```bash
git clone https://github.com/eimaj/clog.git ~/clog
cd ~/clog
./setup.sh
```

The installer detects your AI coding tools, writes `~/.config/clog/config.yaml`, symlinks the hooks and skills, and registers the hooks in Claude Code's `settings.json` (`PostToolUse` and `PreToolUse`). It also offers to append `persona/PERSONA.md` (the Ledger persona, which flags unlogged state changes inline) to `~/.claude/CLAUDE.md`. Re-running it is safe: it adds only the hooks that are missing, and registers nothing if `settings.json` is invalid JSON.

| Flag | Effect |
| --- | --- |
| `--dry-run` | Show planned changes without executing |
| `--migrate` | Required when an earlier install exists: a `~/.claude/hooks/clog.sh` that is not a link to this repo's `bin/clog`, or `CLOG_BIN` set |
| `--force` | Overwrite an existing `config.yaml` without asking |

`--migrate` renames the old `clog.sh`, any real-file copies of the five hooks, and a regular file at `~/.local/bin/clog` to `*.pre-clog-pkg.bak`, symlinks `bin/clog` in their place, and prompts for a log root (default `~/clog-logs`). It never deletes or moves your existing logs. Review the generated config afterward and add any custom `--family` values your agents use.

## Quick start

These are shell commands, not Claude Code slash commands. Run them in a terminal, or let an agent run them through its shell tool.

```bash
clog ACTION "dispatch orchestrator for phase 2 planning"
clog DECISION "use yq with grep/sed fallback — avoids mandatory dep"
clog CODE "add session fallback chain in bin/clog" --file bin/clog
clog LEARNING "rapid-fire chain skipped all checkpoints" --family interactive --kpi failure
clog FOLLOWUP "investigate whether Cursor exposes hooks API"
clog ACTION "cut release 26.15" --tags release,web
clog ACTION "deploy to staging" --repo my-repo --agent orchestrator --echo
clog ACTION "deployed hotfix" --date 2026-01-02 --time 14:05:09
```

`--repo` and the session are auto-detected. `--tags` adds to the defaults from `CLOG_DEFAULT_TAGS` or `~/.config/clog/tags.local`. `--echo` prints the written line. `--date` and `--time` backfill another day and time, and the entry also gets `logged_at` set to now. `clog --help` lists every flag.

## Retro skills

Install into Claude Code and invoke by name.

| Skill | Output |
| --- | --- |
| `clog` | Logs one entry, and is the reference for types and flags used by the other skills |
| `clog-sweep` | Finds unlogged state changes in the current session. Backfill mode logs them with paired LEARNINGs. Audit-only mode reports gaps |
| `clog-sweep-sessions` | `clog-sweep` for named session ids on any day, including closed panes. Returns one JSON result per session |
| `clog-day` | Daily markdown report grouped by type |
| `clog-week` | Weekly report: velocity, top decisions, learnings by cluster |
| `clog-lessons` | Clusters LEARNING entries by family and kpi, proposes skill edits as diffs, never applies them |
| `clog-replay` | Rebuilds a prompt from past log entries |
| `clog-search` | Searches logs by date, keyword, repo, or type and writes a markdown report |

A typical Friday flow: `clog-sweep` (audit), `clog-sweep` (backfill), `clog-lessons`, `clog-week`.

## Hooks and tool support

Only Claude Code exposes hooks. The other tools get the skills.

| Hook | Trigger |
| --- | --- |
| `post-action-log` | Logs commits, pushes, and PRs |
| `post-log-reminder` | Warns when the log is stale, on Bash and Agent calls, and writes a `LEARNING` tagged `hook-post-log` |
| `post-edit-log-check` | Warns when edits pile up without a new entry |
| `post-write-clog` | Logs a `CODE` entry per file edit |
| `pre-agent-clog` | Logs an `ACTION` entry per subagent dispatch with a description |

| Tool | Hooks | Skills |
| --- | --- | --- |
| Claude Code | Yes, registered by `setup.sh` when `~/.claude/settings.json` exists | Yes |
| Codex, Cursor, OpenCode | No hooks API | Yes |

See [docs/INTEGRATIONS.md](docs/INTEGRATIONS.md) for tool-specific details.

## HTTP API

`clog serve` starts a local HTTP service. Every write spawns `bin/clog --echo`, so validation and config precedence stay in the CLI. It needs Node on PATH (the test suite needs Node 24). `bin/clog` itself needs only bash and `jq`.

```bash
npm install
npm run build
clog serve              # http://127.0.0.1:4848
clog serve --port 0     # free port; the real one is printed
```

The server prints `clog API listening on http://127.0.0.1:<port>` and `clog API token: <token>`. The token is random per launch (set `CLOG_API_TOKEN` to choose one). Send it as `Authorization: Bearer <token>` on `/config` and `/entries`. Open `/demo` for a page that writes and lists entries, or `/docs` for the reference.

| Route | Success | Notes |
| --- | --- | --- |
| `GET /health` | `{ ok, version, clogBin }` | |
| `GET /config` | `{ configPath, logRoot, logSubdir, families, kpis }` | 503 `disabled` under `CLOG_DISABLE=1`, 503 `no_config` until a config exists |
| `POST /entries` | 201 `{ entry, file, warning? }` | Body `{ type, summary, agent?, repo?, session?, model?, file?, family?, kpi?, date?, tags?: string[] }`. Needs `Content-Type: application/json`. Max 64 KiB |
| `GET /entries` | `{ date, file, entries, skipped }` | Query `date`, `type`, `repo`, `session`, `agent`, `tag`, `tail` (1 to 10000). Default day is today |
| `GET /demo`, `GET /docs` | HTML | |

Errors are `{ "error": { "code", "message" } }`. When the CLI rejects an entry, `message` is its stderr line. The server listens on `127.0.0.1` only, answers 403 `forbidden_host` unless `Host` is `127.0.0.1` or `localhost`, and allows CORS only from `http://localhost` and `http://127.0.0.1` origins. Any local page that knows the token can read and write.

To mount the API in another Hono app, use `createClogRouter({ clogBin?, token?, spawnTimeoutMs? })` from `src/server/app.ts`, for example `app.route('/clog', createClogRouter({ token }))`. The router carries no Host, CORS, or body-limit guards. The mounting app owns those. Every error code and status is in [docs/api/index.html](docs/api/index.html).

## Configuration

`setup.sh` writes `~/.config/clog/config.yaml`. To write it by hand, copy `config/config.yaml.example`.

| Field | Default | Description |
| --- | --- | --- |
| `log_root` | `~/clog-logs` | Directory for daily JSONL files |
| `log_subdir` | `claude` | Subdirectory under `log_root` |
| `auto_commit.enabled` | `false` | Commit the log directory to a git repo after each entry |
| `auto_commit.repo_root` | `""` | Git repo that contains `log_root`. Use a dedicated notes repo, not a project repo |
| `auto_commit.message` | `docs(clog): auto-commit logs` | Commit message, used verbatim |
| `reports_root` | `~/clog-logs/reports` | Output root for retro skill reports |
| `reminder_threshold_seconds` | `900` | Seconds of inactivity before the staleness warning (`0` is off) |
| `families` | `general, skills, tooling, interactive` | Valid values for `--family` |
| `kpis` | `token_waste, failure, prompt_gap, effective, format_issue` | Valid values for `--kpi` |
| `cli_path` | `""` | Path to `clog`, written by `setup.sh` and exported as `CLOG_CLI_PATH`. No shipped code reads it |

A non-empty environment variable beats the config file, which beats the built-in default. Each config field has an override: `CLOG_LOG_ROOT`, `CLOG_LOG_SUBDIR`, `CLOG_REPORTS_ROOT`, `CLOG_REMINDER_THRESHOLD`, `CLOG_AUTO_COMMIT_ENABLED`, `CLOG_AUTO_COMMIT_REPO`, `CLOG_AUTO_COMMIT_MSG`, `CLOG_FAMILIES`, `CLOG_KPIS`, `CLOG_CLI_PATH`. These variables have no config key:

| Variable | Default | Description |
| --- | --- | --- |
| `CLOG_CONFIG` | `~/.config/clog/config.yaml` | Config file path. `XDG_CONFIG_HOME` is not consulted. Point it at a per-project or shared config |
| `CLOG_DISABLE` | unset | Set to `1` to silence all logging, for CI and automation |
| `CLOG_BIN` | unset | Path to `clog`. Hooks use it when `clog` is not on PATH, before the repo's `bin/clog`. `post-write-clog.sh` ignores it |
| `CLOG_EDIT_THRESHOLD` | `3` | Edit count at which `post-edit-log-check.sh` warns when no new entry has appeared. `0` disables it |
| `CLOG_DEFAULT_TAGS` | unset | Comma-separated tags added to every entry before `--tags`. Beats the tags file |
| `CLOG_TAGS_FILE` | `~/.config/clog/tags.local` | One comma-separated line of default tags, read when `CLOG_DEFAULT_TAGS` is empty. Machine-local |
| `CLOG_API_TOKEN` | random per launch | Bearer token for `clog serve` |

To share config across machines, keep `~/.config/clog/config.yaml` in your dotfiles and symlink it. The file is gitignored in this repo.

## Related tools

- [dev-prompter](https://github.com/eimaj/dev-prompter): the /dev, /dev-sa and /dev-tab skills, which turn a request into a structured prompt and run it inline, in a subagent, or in a new pane.
- [conductor](https://github.com/eimaj/conductor): personal-assistant and project-manager skills for Claude Code that open, track, and close work across sessions.

## Contributing

Run the full suite (lint, typecheck, node tests, bash CLI harness) with Node 24:

```bash
npm install
npm run check
```

`npm run check:cli` runs only the bash harness (see [tests/cli/README.md](tests/cli/README.md)). Every test uses a scratch config and never touches your real log root. `clog serve` runs `dist/`, so run `npm run build` after editing `src/`. Propose a behavior change as an `openspec/changes/<name>/` delta before changing code.

| Path | Contents |
| --- | --- |
| `bin/clog` | The CLI (bash and `jq`) |
| `lib/` | Config and JSONL helpers |
| `hooks/` | The five Claude Code hooks |
| `skills/` | The eight skills |
| `src/server/` | The HTTP API (Hono) |
| `config/` | `config.yaml.example`, `rules.md` |
| `docs/` | `SCHEMA.md`, `INTEGRATIONS.md`, `api/` |
| `openspec/` | Behavioral specs and change proposals |
| `tests/` | `cli/` bash harness, node tests |
| `persona/`, `setup.sh` | Ledger persona fragment, installer |

## License

MIT. See [LICENSE](LICENSE).
