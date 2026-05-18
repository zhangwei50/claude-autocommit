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

## Milestone Commits

When a task phase is complete — either the user tells you ("这个阶段完成了") or you detect it from context (checklist items all done, task marker reached) — trigger an immediate commit regardless of the counter.

**How:** Set `force_commit` to `true` and write `pending_message` using this format:

```
📌【阶段提交】<阶段名称>: <完成内容简述>

自上次提交以来的改动:
- <改动1>
- <改动2>
```

The Stop hook will commit immediately (bypassing counter) and reset state. After the commit, counter restarts from 0.

**Detection signals:**
- User says "搞定" / "完成了" / "这个阶段结束了" / "提交吧"
- All tasks in a TaskCreate checklist are marked done
- A plan/spec phase is clearly wrapped up

## Red Flags

| Thought | Reality |
|---------|---------|
| "Let me just commit now" | Never commit manually. Set `force_commit: true` + `pending_message`, let the hook handle it. |
| "This turn was too small to count" | Any code change counts. Increment the counter. |
| "I'll skip the pending message" | Write a meaningful one-liner in Chinese summarizing what changed. |
| "Is this really a milestone?" | If unsure, lean toward yes — a milestone commit is better than a missed one. |
