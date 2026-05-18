# Claude Code AutoCommit Plugin

每 N 轮对话后自动 git commit，为 agent 驱动的代码变更提供检查点/备份。

## 安装

```bash
git clone https://github.com/zhangwei50/claude-autocommit.git ~/.claude/plugins/autocommit-plugin
```

在 `~/.claude/settings.json` 中确保 `autocommit-plugin` 在 plugins 列表中：

```json
{
  "plugins": ["superpowers@claude-plugins-official", "autocommit-plugin"]
}
```

## 使用

在项目目录下创建状态文件即可激活：

```bash
echo '{"counter": 0, "trigger_turns": 5}' > .claude/autocommit-state.json
```

- `trigger_turns`: 每 N 轮代码变更后自动提交（默认 5）
- `counter`: 当前轮次计数，插件自动维护

启动 Claude Code 后，agent 将自动遵循 autocommit 规则。

## 行为

- agent 每轮修改代码后更新 counter
- counter 达到 threshold 时，agent 写入 commit message
- agent 停止时，Stop hook 自动执行 git commit 并重置 counter
- 无未提交变更时不触发
- 多会话共享轮次计数（文件锁保证并发安全）
