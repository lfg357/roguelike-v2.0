# AGENTS.md — 《仙途·墨渊》开发代理强制规则

> **适用范围：仓库根目录及其全部子目录。**  
> **规则版本：v1.0**  
> **定位：稳定、低频修改的开发AI工作协议。**  
> 当前任务、进度、阻塞和测试结果不得写死在本文件中，统一由`CURRENT.md`维护。

```yaml
project_id: xiantu_moyuan
rule_version: 1.0
spec_set_version: 6.0
current_state_file: "CURRENT.md"
main_spec: "《仙途·墨渊》完备设计与生产规格 v6.0.md"
data_spec: "《仙途·墨渊》游戏数据设计规格 v2.1.md"
art_prompt_spec: "《仙途·墨渊》美术资源Prompts清单 v2.1.md"
testing_spec: "TESTING.md"
engine_target: "Godot 4.7"
```

---

## 1. 规则优先级与权威来源

本文件规定**开发AI必须如何工作**，不定义当前任务和具体玩法数值。

| 信息领域 | 唯一权威来源 |
|---|---|
| 开发AI的读取、执行、测试、交接和停止规则 | `AGENTS.md` |
| 当前工程事实、当前任务、允许范围、阻塞和下一步 | `CURRENT.md` |
| 玩法目标、系统关系、技术架构、阶段范围和验收意图 | 主设计v6.0 |
| Schema、字段、公式、具体数值、内容池和模拟阈值 | 数据规格v2.1 |
| 美术Prompt、参考图规则、输出格式和资源生产流程 | 美术Prompt v2.1 |
| 测试套件、触发条件、证据、报告和通过标准 | `TESTING.md` |
| 已实现事实 | 当前工程文件、构建日志和实际测试结果 |

冲突处理：

1. 先按领域选择权威来源，不得用一个文件覆盖另一个文件负责的领域。
2. 文档与工程事实不一致时，登记`SPEC_DRIFT`、`DATA_DRIFT`、`ASSET_DRIFT`或`IMPLEMENTATION_DRIFT`。
3. 版本不匹配、要求无法归类或两个权威来源直接矛盾时，停止写操作并标记`BLOCKED_SPEC_CONFLICT`。
4. 不得根据聊天记忆、历史摘要或模型推测覆盖仓库中的活动文件。

---

## 2. 强制启动与上下文恢复流程

开始任何任务前，必须按顺序执行：

```text
READ AGENTS.md
→ READ CURRENT.md
→ VERIFY ACTIVE FILES AND VERSIONS
→ SCAN PROJECT ACTUAL STATE
→ READ CURRENT TASK RELATED DESIGN SECTIONS
→ READ RELATED DATA / ART RECORDS
→ READ TESTING TASK MATRIX
→ DECLARE TASK CONTRACT
→ WRITE ONLY AFTER CONTRACT IS COMPLETE
```

具体要求：

1. 报告或记录已读取的`rule_version`、`state_version`、`project_state`和`current_task_id`。
2. 核对`CURRENT.md.spec_set`列出的活动文件全部存在且版本匹配。
3. 扫描目录实际状态，不把设计文档中的目标、示例或Prompt误判为已有实现。
4. 只读取当前任务需要的章节；不得因为文档内容完整而自动扩大任务范围。
5. 新模型、新对话、上下文压缩或中断恢复后，重新执行本流程，不依赖之前的口头状态。

---

## 3. 当前任务唯一来源

- 只能执行`CURRENT.md.current_task_id`指向的当前任务。
- 不得自行从路线图中选择“更合理”或“更有价值”的后续任务。
- 当前任务未通过验收时，不得自动启动下一任务。
- `CURRENT.md`没有合法当前任务、任务字段不完整或与工程事实冲突时，先修复状态或报告阻塞，不得猜测执行。
- P1/P2已有完整规格，不代表当前允许实现；阶段启用严格以`CURRENT.md`为准。

---

## 4. 写操作前的任务合同

创建、修改或删除任何工程文件前，必须明确以下合同：

```yaml
task_id: string
requirement_ids: []
objective: string
allowed_scope: []
forbidden_scope: []
dependencies: []
affected_files: []
data_ids: []
prompt_ids: []
asset_ids: []
required_test_suites: []
test_ids: []
acceptance: []
rollback: string
```

规则：

- `allowed_scope`之外默认禁止修改。
- 发现必须扩大范围时，先登记原因并更新任务合同；不得静默扩张。
- 删除、批量重命名、Schema变化、存档变化和大规模架构调整必须提供明确回滚方案。
- 不得用“顺便优化”“顺手重构”绕过任务范围。

---

## 5. 阶段、内容与架构限制

当前阶段和闸口以`CURRENT.md`为准。

P0闸口未通过前：

- 不得正式启用P1或P2内容。
- 不得把P1/P2数据加入运行时掉落池、商店池、事件池或默认解锁。
- 不得批量制作未来阶段正式运行时资产。
- 可以建立明确需要且成本低的扩展接口，但不得提前实现未来玩法。

通用架构规则：

- 可调玩法数据必须进入Resource、JSON、CSV或等价数据源，不得散落为脚本常量。
- 不创建承担战斗、地图、UI、数据和VFX多重职责的巨型中心脚本。
- 遵守主设计规定的`presentation → gameplay → core/data`依赖方向。
- `data`不得依赖场景；表现层不得决定伤害、掉落和随机结果。
- 所有跨系统引用使用稳定ID并进入统一注册表。
- 关键随机流程必须支持Seed复现。
- 未获授权不得引入新的第三方插件、运行时依赖或在线服务。

---

## 6. 数据与美术生产限制

### 6.1 数据

- 具体数值和公式以数据规格为准。
- 数据记录必须包含阶段、状态、需求、测试和引用元数据。
- 新增或修改数据后必须执行Schema、ID唯一性、引用完整性、范围和相关公式测试。
- 不得为了让测试通过而在代码中复制另一套“临时最终数值”。

### 6.2 美术

- Prompt存在不等于资产存在；生成结果存在不等于运行时资产通过。
- 缺少批准参考图时，连续动作任务必须标记`BLOCKED_REFERENCE_MISSING`。
- 概念图不能直接作为正式角色序列帧、VFX或UI资源。
- 正式资产必须经过对应的Alpha、画布、锚点、连续性、Godot Preview、可读性和性能测试。
- 图像生成模型或代码代理不得自行宣布人工视觉验收通过。

---

## 7. 测试强制规则

- 每个任务必须运行`CURRENT.md`与`TESTING.md`要求的全部强制测试套件。
- 未实际执行的测试不得标记`PASS`。
- “代码可解析”“场景能打开”“理论上正确”均不等于任务通过。
- 冒烟测试只证明最短关键路径可运行，不替代单元、数据、集成、回归、性能、视觉或Playtest。
- 测试失败时，任务状态不能标记完成；必须修复、回滚或登记为`BLOCKED`。
- 无法执行的测试必须标记`NOT_RUN`或`BLOCKED`，并写明原因、风险和补测条件。
- 修复已确认Bug时，应增加回归测试；无法自动化时必须登记人工回归步骤。
- 不得删除测试、降低阈值、扩大容差、跳过失败用例或硬编码特殊结果来制造通过。
- 测试证据必须保存到`TESTING.md`规定的报告目录。

---

## 8. 完成定义

只有同时满足以下条件，任务才能标记`DONE/LOCKED`：

- 当前需求在允许范围内完成。
- 数据、代码、场景、资源和ID引用不存在未声明悬空。
- 可调数值没有新增未登记硬编码。
- 强制测试套件实际运行并通过。
- 测试报告、日志和必要证据已保存。
- `production_registry`已更新。
- `CURRENT.md`已更新为工程真实状态。
- 已知问题、技术债和未执行测试已明确登记。
- 下一任务只被登记，不被自动执行。

以下情况禁止标记完成：

- 只有代码，没有测试。
- 只有Markdown数据，没有运行时数据和校验。
- 只有Prompt或生成图，没有对应验收。
- 测试失败、未执行或报告缺失。
- `CURRENT.md`尚未同步。
- 阶段范围被未授权扩大。

---

## 9. `CURRENT.md`强制更新

每个任务完成、中断、回滚或确认阻塞时，必须更新至少以下内容：

```text
last_updated
project_state
current_phase
current_subphase
phase_gate
current_task_id
completed
partial
blocked
next_tasks
do_not_touch
last_changed_files
last_test_results
last_test_report_path
last_known_good_build
known_issues
handoff
```

要求：

- 只记录可验证事实和简明交接，不记录私有推理、冗长聊天过程或未经证实的结论。
- `CURRENT.md`只保存测试摘要和报告路径，不复制完整日志。
- 状态与工程不一致时，优先校正状态并记录漂移原因。
- 本文件`AGENTS.md`不重复保存当前任务ID、当前完成列表或当次测试结果。

---

## 10. 强制交接与停止条件

任务结束前必须输出或记录：

- 实际完成内容。
- 修改文件清单。
- 实际执行的测试套件和测试ID。
- 通过、失败、阻塞、跳过和未运行项。
- 测试报告路径。
- 已知问题、新风险和技术债。
- 回滚状态或最后已知良好构建。
- `CURRENT.md`中的下一任务。

完成交接后必须停止，不得自动执行下一任务。

---

## 11. 文件修改与规则维护

- `AGENTS.md`是稳定规则文件，只在工作协议本身变化时修改。
- 当前任务推进不得修改`AGENTS.md`中的规则版本或权威关系。
- 修改本文件属于治理变更，必须同步更新主设计Manifest、`CURRENT.md.spec_set`、`TESTING.md`文档一致性测试和启动包README。
- 工具专用规则文件可存在，但只能引用本文件，不得复制并分叉完整规则。

薄适配示例：

```markdown
开始工作前必须读取仓库根目录的AGENTS.md和CURRENT.md。
AGENTS.md是强制开发协议；CURRENT.md是当前任务和状态的唯一来源。
```
