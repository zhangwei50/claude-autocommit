# Claude Code AutoCommit Plugin

[English](#english) | [中文](#中文)

---

## English

Auto git commit after every N conversation turns during Claude Code sessions. Provides checkpoint/backup safety for agent-driven code changes.

### Install

```bash
git clone https://github.com/zhangwei50/claude-autocommit.git ~/.claude/plugins/autocommit-plugin
```

Ensure `autocommit-plugin` is in the plugins list in `~/.claude/settings.json`:

```json
{
  "plugins": ["superpowers@claude-plugins-official", "autocommit-plugin"]
}
```

### Usage

Create a state file in your project to activate:

```bash
echo '{"counter": 0, "trigger_turns": 5}' > .claude/autocommit-state.json
```

- `trigger_turns`: auto-commit after every N turns with code changes (default 5)
- `counter`: turn counter, maintained automatically by the plugin

### Behavior

- Agent increments `counter` after each turn that modifies code
- When `counter` reaches `trigger_turns`, agent writes a `pending_message`
- On agent stop, the Stop hook executes `git commit` and resets `counter`
- No commit when there are no uncommitted changes
- Multi-session safe via file locking (`flock`)

### Milestone Commits

When a task phase is complete, agent sets `force_commit: true` + `pending_message` in the state file. The Stop hook commits immediately regardless of the counter.

Commit message format:
```
📌 [Milestone] <phase name>: <summary>

Changes since last commit:
- <change 1>
- <change 2>
```

Trigger signals — user says:
- "this phase is done" / "this module is complete" / "this feature is finished" / "milestone reached"
- "这个阶段完成了" / "这个功能做好了" / "这个需求完成了" / "这一步结束了" / "阶段性任务完成"
- Or agent detects all tasks in a checklist are marked done

---

## 中文

每 N 轮对话后自动 git commit，为 agent 驱动的代码变更提供检查点/备份。

### 安装

```bash
git clone https://github.com/zhangwei50/claude-autocommit.git ~/.claude/plugins/autocommit-plugin
```

在 `~/.claude/settings.json` 中确保 `autocommit-plugin` 在 plugins 列表中：

```json
{
  "plugins": ["superpowers@claude-plugins-official", "autocommit-plugin"]
}
```

### 使用

在项目目录下创建状态文件即可激活：

```bash
echo '{"counter": 0, "trigger_turns": 5}' > .claude/autocommit-state.json
```

- `trigger_turns`: 每 N 轮代码变更后自动提交（默认 5）
- `counter`: 当前轮次计数，插件自动维护

### 行为

- agent 每轮修改代码后更新 counter
- counter 达到 threshold 时，agent 写入 commit message
- agent 停止时，Stop hook 自动执行 git commit 并重置 counter
- 无未提交变更时不触发
- 多会话共享轮次计数（文件锁保证并发安全）

### 阶段提交

当阶段性任务完成时，agent 在状态文件中设置 `force_commit: true` + `pending_message`，Stop hook 无视轮次计数直接提交。

提交消息格式：
```
📌【阶段提交】<阶段名称>: <完成内容简述>

自上次提交以来的改动:
- <改动1>
- <改动2>
```

触发信号 — 用户说出：
- "这个阶段完成了" / "这个功能做好了" / "这个需求完成了"
- "这一步结束了" / "阶段性任务完成"
- 或 agent 检测到任务清单全部打勾
