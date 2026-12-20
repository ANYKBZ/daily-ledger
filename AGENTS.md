# 收支本项目指令

## 子代理调用

在本项目中调用 `spawn_agent` 时，按子代理的职责显式设置 `model` 和 `reasoning_effort`。

| 角色 | 职责 | `model` | `reasoning_effort` |
| --- | --- | --- | --- |
| `planner` | 分析需求、拆解任务、制定计划 | `gpt-6.3-astra` | `ultra` |
| `worker` | 实施改动、运行测试 | `gpt-6.3-astra` | `high` |
| `reviewer` | 审查改动、检查回归风险和测试覆盖 | `gpt-6.3-astra` | `ultra` |

指定上述参数时，设置 `fork_turns="none"`，并在 `message` 中写明角色、任务目标、必要上下文和验收标准。
