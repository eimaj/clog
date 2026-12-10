#!/usr/bin/env bash
# post-log-reminder.sh — warn if no log entries have been written recently.
# PostToolUse hook on Bash and Agent; warns only, writes no log entry; exit 0 always.

# Resolve symlinks so SCRIPT_DIR points to the real install location
SOURCE="${BASH_SOURCE[0]}"
while [ -L "$SOURCE" ]; do
  DIR="$(cd -P "$(dirname "$SOURCE")" && pwd)"
  SOURCE="$(readlink "$SOURCE")"
  [[ $SOURCE != /* ]] && SOURCE="$DIR/$SOURCE"
done
SCRIPT_DIR="$(cd -P "$(dirname "$SOURCE")" && pwd)"

# Load config silently — this is a hook
# shellcheck source=../lib/config.sh
. "${SCRIPT_DIR}/../lib/config.sh"
load_config --hook || exit 0

# No-op if disabled
[[ "${CLOG_DISABLE:-}" == "1" ]] && exit 0

THRESHOLD="${CLOG_REMINDER_THRESHOLD:-900}"

# 0 threshold disables reminder
[[ "$THRESHOLD" == "0" ]] && exit 0

LOG_FILE="${CLOG_LOG_ROOT}/${CLOG_LOG_SUBDIR}/$(date +%Y%m%d).jsonl"
MARKER="${TMPDIR:-/tmp}/clog-reminder-warned"
NOW=$(date +%s)

# Check marker — avoid spamming warnings within the threshold window
if [[ -f "$MARKER" ]]; then
  MARKER_AGE=$(( NOW - $(stat -c %Y "$MARKER" 2>/dev/null || stat -f %m "$MARKER" 2>/dev/null || echo "$NOW") ))
  if [[ $MARKER_AGE -lt $THRESHOLD ]]; then
    exit 0
  fi
fi

if [[ ! -f "$LOG_FILE" ]]; then
  touch "$MARKER"
  echo "WARNING: No log entries today. Log actions with: clog <TYPE> \"<summary>\""
  exit 0
fi

LOG_MTIME=$(stat -c %Y "$LOG_FILE" 2>/dev/null || stat -f %m "$LOG_FILE" 2>/dev/null || echo "$NOW")
ELAPSED=$(( NOW - LOG_MTIME ))

if [[ $ELAPSED -gt $THRESHOLD ]]; then
  MINS=$(( ELAPSED / 60 ))
  touch "$MARKER"
  echo "WARNING: Last log entry was ${MINS}m ago. Log actions with: clog <TYPE> \"<summary>\""
fi

exit 0
