# CURRENT.md — 《仙途·墨渊》空项目生产状态

> **本文件是跨会话、跨模型和上下文压缩后的唯一工作状态入口。**  
> 本模板面向“仅有`AGENTS.md`、本文件、三份设计/生产规格与`TESTING.md`、尚未创建Godot工程”的空目录。开发AI必须先遵守`AGENTS.md`，再读取本文件确认当前状态；完成任何可合并任务后必须更新本文件。  
> 本文件只记录可验证事实、当前任务、阻塞项和下一步，不复制设计正文，不记录聊天过程或推理。

```yaml
project_id: xiantu_moyuan
state_version: 1.0
spec_set_version: 6.0
agent_rules_version: 1.0
state_mode: ACTIVE_PROJECT_STATE
last_updated: 2026-07-15
engine_target: Godot 4.7
spec_set:
  agents: "AGENTS.md"
  main: "《仙途·墨渊》完备设计与生产规格 v6.0.md"
  data: "《仙途·墨渊》游戏数据设计规格 v2.1.md"
  art: "《仙途·墨渊》美术资源Prompts清单 v2.1.md"
  testing: "TESTING.md"
project_state: BOOTSTRAPPED
current_phase: P0
current_subphase: P0_DATA_READY_TO_START
phase_gate: BOOTSTRAP_PASSED
current_task_id: TASK-P0-DATA-001
current_enabled_phase: P0
future_content_enabled: false
runtime_build_exists: false
project_godot_exists: true
production_registry_exists: true
save_compatibility_required: false
```

## 1. 启动读取顺序

1. 读取并遵守`AGENTS.md`，确认强制工作协议、范围、测试和交接规则。
2. 读取`CURRENT.md`，确认项目事实、当前任务、禁止范围和验收条件。
3. 读取《仙途·墨渊》完备设计与生产规格 v6.0的第零部分、§1–§5、§23及附录F中与当前任务相关的章节。
4. 读取《仙途·墨渊》游戏数据设计规格 v2.1中当前任务涉及的Schema、ID、数值和校验规则。
5. 仅当任务涉及视觉资源时，读取《仙途·墨渊》美术资源Prompts清单 v2.1中的对应Prompt和验收规则。
6. 读取`TESTING.md`中的当前任务—测试矩阵，确定强制套件、测试ID、证据与报告格式。
7. 扫描目录实际内容；不得把文档中的目标状态误判为已实现状态。
8. 写操作前形成任务合同并声明`required_test_suites`；完成后实际运行测试、保存报告并更新本文件。

## 2. 初始事实

| 项目 | 初始值 | 判定规则 |
|---|---|---|
| Godot工程 | 不存在 | 未发现`project.godot`即保持`false` |
| 源代码 | 不存在 | 不根据设计文档推断已有脚本 |
| 运行时数据 | 不存在 | Markdown规格不是运行时Resource/JSON/CSV |
| 美术资产 | 不存在 | 文档内描述或Prompt不是已生成资产；外部图片未登记前不得使用 |
| 音频资产 | 不存在 | 不创建伪完成状态 |
| 自动测试 | 不存在 | 未实际运行不得记录PASS |
| Playtest | 未开始 | `phase_gate=NOT_STARTED` |
| P1/P2内容 | 仅规格存在 | 禁止进入运行时内容池或批量正式生产 |

**初始化原则：**目录中只有六份活动Markdown也视为`EMPTY_DIRECTORY`；规则、状态、规格与测试文件属于生产输入，不属于游戏实现成果。

## 3. 当前唯一任务

```yaml
task_id: TASK-P0-BOOTSTRAP-001
objective: 从空目录建立可启动、可测试、可继续扩展的Godot 4.7工程骨架
requirement_ids:
  - REQ-FOUNDATION-PROJECT-001
allowed_scope:
  - create_project_godot
  - create_directory_structure
  - create_boot_scene
  - create_minimal_main_scene
  - create_core_registry_skeleton
  - create_production_registry
  - create_test_scaffold
  - create_test_report_directory
  - update_current
forbidden_scope:
  - implement_full_combat
  - generate_or_claim_final_art_assets
  - enable_p1_or_p2_content
  - invent_unregistered_gameplay_values
  - mark_unrun_tests_as_passed
required_outputs:
  - project.godot
  - res://core/boot/
  - res://core/registry/
  - res://data/schemas/
  - res://gameplay/
  - res://presentation/
  - res://content/
  - res://tools/
  - res://tests/
  - production_registry.json
  - tests/smoke/test_project_boot.gd
  - test_reports/latest/
required_test_suites:
  - SUITE-DOC-CONSISTENCY
  - SUITE-P0-BOOTSTRAP
required_test_ids:
  - TEST-BOOT-PROJECT-001
  - TEST-BOOT-MAIN-002
  - TEST-BOOT-EXIT-003
  - TEST-BOOT-REGISTRY-004
  - TEST-BOOT-PATHS-005
acceptance:
  - Godot项目可无错误打开
  - 最小主场景可启动和退出
  - 目录与依赖方向符合主设计§0.7
  - production_registry包含本任务和后续P0任务占位记录
  - `SUITE-DOC-CONSISTENCY`与`SUITE-P0-BOOTSTRAP`被实际执行并生成报告
  - 冒烟测试只是Bootstrap套件的一部分，不代替目录、Registry和文档一致性检查
  - CURRENT.md更新为工程实际状态，并记录`last_test_results.report_path`
rollback: 删除本任务新增的工程文件即可恢复空目录；六份活动Markdown不得删除
```

## 4. 从零开发任务队列

| 顺序 | Task ID | 任务 | 依赖 | 最低测试套件 | 初始状态 |
|---:|---|---|---|---|---|
| 1 | `TASK-P0-BOOTSTRAP-001` | 创建Godot工程、目录、启动场景、注册表和测试骨架 | 无 | `SUITE-DOC-CONSISTENCY`、`SUITE-P0-BOOTSTRAP` | `NEXT` |
| 2 | `TASK-P0-DATA-001` | 实现通用Schema、DataRecordHeader、数据Registry和ID校验 | 1 | `SUITE-DATA-STATIC` | `NOT_STARTED` |
| 3 | `TASK-P0-PLAYER-001` | 实现燕无归占位角色、移动、朝向和状态机骨架 | 1–2 | 玩家组件/移动/启动回归 | `NOT_STARTED` |
| 4 | `TASK-P0-COMBAT-001` | 实现三段普攻、Hitbox、伤害、受击、闪避和反馈时间轴 | 3 | `SUITE-COMBAT-CORE` | `NOT_STARTED` |
| 5 | `TASK-P0-ENEMY-001` | 实现第1层基础敌人AI与统一EnemyData | 2–4 | 敌人组件/AI/战斗回归 | `NOT_STARTED` |
| 6 | `TASK-P0-ROOM-001` | 实现单房战斗闭环和清房开门 | 4–5 | `SUITE-ENEMY-ROOM` | `NOT_STARTED` |
| 7 | `TASK-P0-DUNGEON-001` | 实现5×6迷宫、房间切换、seed复现和Boss入口 | 6 | `SUITE-DUNGEON-SEED` | `NOT_STARTED` |
| 8 | `TASK-P0-BOSS-001` | 实现教学Boss和P0阶段结算 | 4–7 | `SUITE-BOSS-P0` | `NOT_STARTED` |
| 9 | `TASK-P0-BUILD-001` | 实现5把武器、14遗物、10格局和基础经济闭环 | 2–8 | `SUITE-BUILD-ECONOMY-P0` | `NOT_STARTED` |
| 10 | `TASK-P0-VISUAL-001` | 建立Profile、Preview、VFXManager并接入通过验收的P0视觉资产 | 3–9 | `SUITE-VISUAL-P0` | `NOT_STARTED` |
| 11 | `TASK-P0-QA-001` | 完成功能、回归、数据、性能和P0 Playtest闸口 | 1–10 | `SUITE-P0-GATE` | `NOT_STARTED` |

任务不得自动跳级。前一任务未达到验收条件时，后一任务最多进行不改变运行时的设计准备。

## 5. 当前完成、部分完成与阻塞

```yaml
completed:
  - task_id: TASK-P0-BOOTSTRAP-001
    requirement_ids:
      - REQ-FOUNDATION-PROJECT-001
    summary: 创建Godot 4.7工程骨架、启动场景、核心注册表骨架、生产注册表、测试骨架和Bootstrap测试报告
    completed_at: 2026-07-15
partial: []
blocked: []
next_tasks:
  - task_id: TASK-P0-DATA-001
    status: NEXT
    note: 仅登记下一任务；本轮不得自动执行
do_not_touch:
  - AGENTS.md
  - TESTING.md
  - 《仙途·墨渊》完备设计与生产规格 v6.0.md
  - 《仙途·墨渊》游戏数据设计规格 v2.1.md
  - 《仙途·墨渊》美术资源Prompts清单 v2.1.md
```

说明：`AGENTS.md`、三份设计/生产规格与`TESTING.md`已经存在，只代表`SPEC_READY/TEST_SPEC_READY`；不计入工程实现完成度。

## 6. 禁止范围

- P0闸口通过前，不得实现或启用云清子、墨尘、慕容清霜的完整P1玩法。
- 不得把40件遗物、29格局、完整标签组合或传说配方一次性灌入P0内容池。
- 不得启用异化、祖物、黑市、业力树、无尽、挑战或噩梦模式。
- 不得把AI生成概念图直接导入正式运行时。
- 不得在脚本中复制一套与数据规格冲突的“临时最终数值”。
- 不得因空项目而跳过Schema、ID、测试、状态和追踪体系。

## 7. 状态更新规则

每次任务完成或中断时必须更新：

```text
last_updated
project_state
current_phase/current_subphase/phase_gate
current_task_id
completed/partial/blocked
next_tasks
do_not_touch
last_changed_files
last_test_results
last_test_report_path
last_known_good_build
handoff
```

状态值必须来自文件扫描、构建输出或测试结果。未验证内容使用`UNKNOWN`或`NOT_RUN`，不得推测为完成。

## 7.1 初始测试状态

```yaml
last_test_results:
  run_id: RUN-20260715-BOOTSTRAP-TASK-P0-BOOTSTRAP-001
  report_path: test_reports/2026-07-15/TASK-P0-BOOTSTRAP-001/test_report.md
  suites_requested:
    - SUITE-DOC-CONSISTENCY
    - SUITE-P0-BOOTSTRAP
  suites_executed:
    - SUITE-DOC-CONSISTENCY
    - SUITE-P0-BOOTSTRAP
  passed: 6
  failed: 0
  blocked: 0
  skipped: 0
  not_run: 0
  conclusion: PASS
last_test_report_path: test_reports/2026-07-15/TASK-P0-BOOTSTRAP-001/test_report.md
last_changed_files:
  - project.godot
  - production_registry.json
  - core/boot/boot_manager.gd
  - core/registry/project_registry.gd
  - content/bootstrap/Main.tscn
  - content/bootstrap/main.gd
  - data/schemas/data_record_header.schema.json
  - presentation/ui/icon_placeholder.svg
  - tests/smoke/test_project_boot.gd
  - tests/smoke_test.gd
  - tools/run_bootstrap_tests.ps1
  - test_reports/2026-07-15/TASK-P0-BOOTSTRAP-001/test_report.md
  - test_reports/2026-07-15/TASK-P0-BOOTSTRAP-001/results.json
last_known_good_build: NOT_EXPORTED; Godot 4.7 headless bootstrap smoke passed on 2026-07-15
known_issues:
  - gh CLI is not installed; GitHub PR creation via gh is unavailable in this environment.
  - No exported runtime build exists yet.
technical_debt:
  - Bootstrap test runner uses a fixed run id for this initial task; future test tooling should add timestamp granularity.
```

文档生成或修改本身不等于工程测试通过；首次开发AI应先执行文档一致性检查，再创建工程并执行Bootstrap套件。

## 8. 交接模板

```yaml
handoff:
  timestamp: 2026-07-15
  task_id: TASK-P0-BOOTSTRAP-001
  result: PASS
  summary: Bootstrap工程骨架已创建并通过文档一致性与Godot启动冒烟测试
  changed_files:
    - project.godot
    - production_registry.json
    - core/boot/boot_manager.gd
    - core/registry/project_registry.gd
    - content/bootstrap/Main.tscn
    - content/bootstrap/main.gd
    - data/schemas/data_record_header.schema.json
    - presentation/ui/icon_placeholder.svg
    - tests/smoke/test_project_boot.gd
    - tests/smoke_test.gd
    - tools/run_bootstrap_tests.ps1
    - test_reports/2026-07-15/TASK-P0-BOOTSTRAP-001/test_report.md
    - test_reports/2026-07-15/TASK-P0-BOOTSTRAP-001/results.json
  tests:
    run_id: RUN-20260715-BOOTSTRAP-TASK-P0-BOOTSTRAP-001
    report_path: test_reports/2026-07-15/TASK-P0-BOOTSTRAP-001/test_report.md
    suites_requested: [SUITE-DOC-CONSISTENCY, SUITE-P0-BOOTSTRAP]
    suites_executed: [SUITE-DOC-CONSISTENCY, SUITE-P0-BOOTSTRAP]
    passed:
      - SUITE-DOC-CONSISTENCY
      - TEST-BOOT-PROJECT-001
      - TEST-BOOT-MAIN-002
      - TEST-BOOT-PATHS-005
      - TEST-BOOT-REGISTRY-004
      - TEST-BOOT-EXIT-003
    failed: []
    blocked: []
    skipped: []
    not_run: []
  new_risks:
    - GitHub PR creation unavailable because gh CLI is not installed.
  blockers: []
  next_task_id: TASK-P0-DATA-001
  resume_instructions: 读取AGENTS、CURRENT、主设计§0、数据规格DataRecordHeader/Registry章节和TESTING中的SUITE-DATA-STATIC后，执行TASK-P0-DATA-001；不得自动启用P1/P2
```

## 9. 新会话恢复协议

新模型、新对话或上下文压缩后必须：

1. 重新读取`AGENTS.md`，并报告已读取的`rule_version`、`state_version`、`project_state`和`current_task_id`。
2. 扫描目录，核对本文件事实；如不一致，先更新差异，不直接实施后续任务。
3. 只读取当前任务关联章节，不凭历史聊天补全。
4. 读取`TESTING.md`并明确复述任务目标、允许范围、禁止范围、强制测试套件和验收项。
5. 继续最近一个未完成任务；不得自行选择“看起来更有趣”的后续系统。
