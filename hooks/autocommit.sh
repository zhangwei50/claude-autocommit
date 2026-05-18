#!/usr/bin/env bash
set -euo pipefail

MODE="${1:-}"

# Find the nearest git root from current working directory
find_git_root() {
  local dir="$PWD"
  while [ "$dir" != "/" ]; do
    if [ -d "$dir/.git" ]; then
      echo "$dir"
      return 0
    fi
    dir="$(dirname "$dir")"
  done
  return 1
}

# JSON string escape for safe embedding in hook output
escape_for_json() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//\"/\\\"}"
  s="${s//$'\n'/\\n}"
  s="${s//$'\r'/\\r}"
  s="${s//$'\t'/\\t}"
  printf '%s' "$s"
}

# ============================================================
# Mode: session-start
# Inject SKILL.md content into agent context
# ============================================================
if [ "$MODE" = "session-start" ]; then
  SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
  PLUGIN_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
  SKILL_MD="${PLUGIN_ROOT}/skills/autocommit/SKILL.md"

  if [ -f "$SKILL_MD" ]; then
    SKILL_CONTENT=$(cat "$SKILL_MD")
    SKILL_ESCAPED=$(escape_for_json "$SKILL_CONTENT")
    CONTEXT="<EXTREMELY_IMPORTANT>\n**AutoCommit plugin is active.** Below is the full autocommit skill. Follow it exactly.\n\n${SKILL_ESCAPED}\n</EXTREMELY_IMPORTANT>"

    if [ -n "${CLAUDE_PLUGIN_ROOT:-}" ] && [ -z "${COPILOT_CLI:-}" ]; then
      printf '{\n  "hookSpecificOutput": {\n    "hookEventName": "SessionStart",\n    "additionalContext": "%s"\n  }\n}\n' "$CONTEXT"
    else
      printf '{\n  "additionalContext": "%s"\n}\n' "$CONTEXT"
    fi
  fi
  exit 0
fi

# ============================================================
# Mode: stop
# Check if commit threshold is met, commit if so
# ============================================================
if [ "$MODE" = "stop" ]; then
  GIT_ROOT=$(find_git_root) || exit 0
  STATE_FILE="${GIT_ROOT}/.claude/autocommit-state.json"
  LOCK_FILE="${GIT_ROOT}/.claude/autocommit.lock"

  [ -f "$STATE_FILE" ] || exit 0

  cd "$GIT_ROOT"

  # No uncommitted changes? Skip
  if [ -z "$(git status --porcelain)" ]; then
    exit 0
  fi

  # Try non-blocking lock (concurrent safe)
  exec 200>"$LOCK_FILE"
  if ! flock -n 200; then
    exit 0
  fi

  FORCE=$(python3 -c "import json,sys; d=json.load(open('$STATE_FILE')); print(d.get('force_commit', False))")

  # Milestone commit: bypass counter, commit immediately
  if [ "$FORCE" = "True" ]; then
    COMMIT_MSG=$(python3 -c "import json,sys; d=json.load(open('$STATE_FILE')); print(d.get('pending_message', '📌【阶段提交】阶段性任务完成'))")
    git add -A
    git commit -m "$COMMIT_MSG" || true
    python3 -c "
import json
state = json.load(open('$STATE_FILE'))
state['counter'] = 0
state['force_commit'] = False
state.pop('pending_message', None)
json.dump(state, open('$STATE_FILE', 'w'), indent=2)
"
    exit 0
  fi

  COUNTER=$(python3 -c "import json,sys; d=json.load(open('$STATE_FILE')); print(d.get('counter', 0))")
  TRIGGER=$(python3 -c "import json,sys; d=json.load(open('$STATE_FILE')); print(d.get('trigger_turns', 5))")

  if [ "$COUNTER" -lt "$TRIGGER" ]; then
    exit 0
  fi

  COMMIT_MSG=$(python3 -c "import json,sys; d=json.load(open('$STATE_FILE')); print(d.get('pending_message', 'auto: checkpoint'))")

  git add -A
  git commit -m "$COMMIT_MSG" || true

  # Reset counter and clear pending message
  python3 -c "
import json
state = json.load(open('$STATE_FILE'))
state['counter'] = 0
state.pop('pending_message', None)
json.dump(state, open('$STATE_FILE', 'w'), indent=2)
"

  exit 0
fi
