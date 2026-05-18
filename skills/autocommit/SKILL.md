---
name: autocommit
description: Use when code files have been modified during a session — tracks conversation turns and prepares git commit checkpoints
---

# AutoCommit

After every response where you modified code (Edit, Write, or MultiEdit), update the autocommit state file so the Stop hook can create checkpoints.

## State File

Project-level file: `<git-root>/.claude/autocommit-state.json`

```json
{
  "counter": 0,
  "trigger_turns": 5
}
```

## Core Rule

**Every turn where code was modified:** Increment `counter`. When `counter >= trigger_turns`, also write a `pending_message` summarizing the changes made in these turns. The Stop hook handles the actual commit — never run `git commit` yourself for autocommit purposes.

## When NOT to update

- If no code was modified this turn (only reading, searching, or talking)
- If the project has no `.claude/autocommit-state.json` (plugin not active for this project)

## Red Flags

| Thought | Reality |
|---------|---------|
| "Let me just commit now" | Never commit manually for autocommit. Only update the state file. |
| "This turn was too small to count" | Any code change counts. Increment the counter. |
| "I'll skip the pending message" | Write a meaningful one-liner in Chinese summarizing what changed. |
