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
project_state: P0_PLAYABLE_SHELL_REMEDIATION_IMPLEMENTED_TEST_BLOCKED
current_phase: P0
current_subphase: P0_PLAYABLE_SHELL_VERIFICATION_BLOCKED
phase_gate: P0_GATE_FAILED
current_task_id: TASK-P0-PLAYABLE-SHELL-002
current_enabled_phase: P0
future_content_enabled: false
runtime_build_exists: true
project_godot_exists: true
production_registry_exists: true
save_compatibility_required: true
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
task_id: TASK-P0-PLAYABLE-SHELL-002
objective: Add the required main-menu and preparation-room entry flow, then rebuild the P0 runtime HUD and screen composition into a coherent playtest-quality shell using the strongest v1.0/v1.1 patterns without copying their monolithic architecture.
requirement_ids:
  - REQ-P0-GATE-001
  - REQ-P0-PLAYABLE-UX-001
  - REQ-P0-COMBAT-PRESENTATION-001
allowed_scope:
  - content_bootstrap_entry_flow
  - main_menu_and_preparation_room
  - presentation_ui_theme_and_components
  - p0_runtime_hud_and_screen_composition
  - dungeon_and_combat_presentation_layout
  - impacted_regression_tests
  - update_production_registry
  - update_current
forbidden_scope:
  - gameplay_balance_changes
  - save_schema_changes
  - new_gameplay_systems
  - generate_or_claim_final_art_assets
  - enable_p1_or_p2_content
  - mark_unrun_tests_as_passed
required_outputs:
  - Clickable main menu with start-game entry
  - Minimal preparation room with Yan Wugui selection and departure action
  - Readable HP, currency, weapon, room objective, map, controls, and combat feedback HUD
  - Stable 1280x720 composition with no large accidental empty bands or overlaps
  - Playable-shell regression report
  - registry/current consistency update
required_test_suites:
  - SUITE-PLAYABLE-SHELL-P0
  - impacted_p0_regressions
required_test_ids:
  - TEST-SHELL-MENU-001
  - TEST-SHELL-PREPARATION-002
  - TEST-SHELL-HUD-003
  - TEST-SHELL-LAYOUT-004
  - TEST-SHELL-SESSION-005
  - TEST-SHELL-BOOTSTRAP-006
acceptance:
  - F5 opens a usable title screen instead of entering a placeholder room directly.
  - Start game leads through a minimal preparation state into the existing P0 session.
  - Runtime HUD exposes player HP, currency, weapon, room objective, map, and controls without overlaps at 1280x720.
  - Combat remains mechanically unchanged while the presentation is visually coherent enough for a new observed Playtest.
  - Old-project patterns may be adapted, but no monolithic Main.gd or unregistered final asset may be copied.
  - Required tests must actually run and save evidence.
rollback: Revert TASK-P0-PLAYABLE-SHELL-002 changes to return to the recorded failed Playtest candidate; preserve the TASK-P0-PLAYTEST-001 failure report.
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
| 12 | `TASK-P0-SESSION-001` | P0 playable session skeleton from dungeon navigation to Boss settlement | QA blockers | `SUITE-SESSION-P0` | `DONE` |
| 13 | `TASK-P0-SAVE-001` | P0 save/load core for session state persistence | 12 | `SUITE-SAVE-CORE` | `DONE` |
| 14 | `TASK-P0-PERFORMANCE-001` | P0 performance smoke/soak runner and metrics report | 13 | `SUITE-PERFORMANCE-P0` | `DONE` |
| 15 | `TASK-P0-PLAYABLE-UX-001` | P0 human-verifiable playable UX pass before formal Playtest | 14 | `SUITE-PLAYABLE-UX-P0` | `REWORK_REQUIRED` |
| 16 | `TASK-P0-COMBAT-PRESENTATION-001` | P0 combat screen presentation pass based on v1.0/v1.1 reference strengths | 15 | `SUITE-COMBAT-PRESENTATION-P0` | `REWORK_REQUIRED` |
| 17 | `TASK-P0-PLAYTEST-001` | P0 playtest/gate scoring evidence and final P0 gate audit | 16 | `SUITE-P0-GATE` | `FAILED` |
| 18 | `TASK-P0-PLAYABLE-SHELL-002` | Main menu, preparation flow, HUD and runtime composition remediation | 17 | `SUITE-PLAYABLE-SHELL-P0` | `VERIFICATION_BLOCKED` |
| 19 | `TASK-P0-PLAYTEST-002` | Repeat observed Playtest and P0 gate scoring after shell remediation | 18 | `SUITE-P0-GATE` | `NOT_STARTED` |

任务不得自动跳级。前一任务未达到验收条件时，后一任务最多进行不改变运行时的设计准备。

## 5. 当前完成、部分完成与阻塞

```yaml
completed:
  - task_id: TASK-P0-BOOTSTRAP-001
    requirement_ids:
      - REQ-FOUNDATION-PROJECT-001
    summary: 创建Godot 4.7工程骨架、启动场景、核心注册表骨架、生产注册表、测试骨架和Bootstrap测试报告
    completed_at: 2026-07-15
  - task_id: TASK-P0-DATA-001
    requirement_ids:
      - REQ-DATA-REGISTRY-001
    summary: 创建通用数据Schema、P0数据Registry清单、DataRegistry加载/校验器和SUITE-DATA-STATIC测试报告
    completed_at: 2026-07-15
  - task_id: TASK-P0-PLAYER-001
    requirement_ids:
      - REQ-PLAYER-YAN-001
    summary: 创建燕无归占位角色场景、移动/朝向/状态机骨架，并通过玩家组件、移动和启动回归测试
    completed_at: 2026-07-15
  - task_id: TASK-P0-COMBAT-001
    requirement_ids:
      - REQ-COMBAT-YAN-001
    summary: 创建燕无归三段普攻AttackData、战斗时间轴、Hitbox骨架、伤害结算骨架、受击/闪避骨架和反馈时间数据，并通过战斗核心、玩家、启动和数据回归测试
    completed_at: 2026-07-15
  - task_id: TASK-P0-ENEMY-001
    requirement_ids:
      - REQ-ENEMY-P0-001
    summary: 创建第1层三个普通敌人EnemyData、BaseEnemy场景、chase/shielder/ranged AI状态骨架、受击/死亡/掉落保护，并通过敌人组件、AI、战斗、数据和启动回归测试
    completed_at: 2026-07-15
  - task_id: TASK-P0-ROOM-001
    requirement_ids:
      - REQ-ROOM-P0-001
    summary: 创建P0单战斗房RoomData、SingleCombatRoom场景、锁门/刷怪/清房/开门状态和最小玩家清怪烟测，并通过房间、敌人、战斗、数据和启动回归测试
    completed_at: 2026-07-15
  - task_id: TASK-P0-DUNGEON-001
    requirement_ids:
      - REQ-DUNGEON-P0-001
    summary: 创建P0 5x6确定性迷宫生成器、DungeonData、可见运行时入口、START/BOSS占位、房间切换API和Seed连通/哈希/随机流隔离测试
    completed_at: 2026-07-15
  - task_id: TASK-P0-BOSS-001
    requirement_ids:
      - REQ-BOSS-P0-001
    summary: 创建P0教学Boss金甲将军数据、占位Boss场景、阶段状态、击败后层通关结算面板和Boss房运行时接入，并通过Boss、迷宫、房间、敌人、战斗、数据和启动回归测试
    completed_at: 2026-07-15
  - task_id: TASK-P0-BUILD-001
    requirement_ids:
      - REQ-BUILD-P0-001
    summary: 创建P0白板武器、燕无归5把正式武器、14件遗物、10条格局、基础灵石经济配置和Build经济评估器，并通过Build经济、Boss、迷宫、房间、敌人、战斗、数据和启动回归测试
    completed_at: 2026-07-15
  - task_id: TASK-P0-VISUAL-001
    requirement_ids:
      - REQ-VISUAL-P0-001
    summary: Created P0 placeholder visual profiles, VisualPreview scene, VFXProfile, VFXManager, registry links, and SUITE-VISUAL-P0 automated coverage; no final art or generated art asset is claimed.
    completed_at: 2026-07-15
  - task_id: TASK-P0-SESSION-001
    requirement_ids:
      - REQ-P0-SESSION-001
    summary: Added P0 playable session skeleton: keyboard dungeon navigation, room clear gating, Boss entry, settlement payload, Session test runner, and impacted regression coverage.
    completed_at: 2026-07-15
  - task_id: TASK-P0-SAVE-001
    requirement_ids:
      - REQ-P0-SAVE-001
    summary: Added P0 local session save/load core, P0 session save schema record, atomic temp promotion with backup, corrupt active save recovery, runtime session restore, and SUITE-SAVE-CORE coverage.
    completed_at: 2026-07-15
  - task_id: TASK-P0-PERFORMANCE-001
    requirement_ids:
      - REQ-P0-PERFORMANCE-001
    summary: Added P0 headless performance smoke runner, metrics extraction, startup/session/save/node-count thresholds, performance report, and impacted save/session/bootstrap regressions.
    completed_at: 2026-07-15
partial:
  - task_id: TASK-P0-PLAYABLE-SHELL-002
    requirement_ids:
      - REQ-P0-GATE-001
      - REQ-P0-PLAYABLE-UX-001
      - REQ-P0-COMBAT-PRESENTATION-001
    summary: Owner-reported graph, interaction, attack readability, dodge, corpse collision, and cleared-room revisit defects are remediated. Godot 4.7 loads the final scripts, but the final required automated rerun is blocked by the current Codex execution approval usage limit; no post-patch PASS is claimed.
    partial_at: 2026-07-15
  - task_id: TASK-P0-PLAYABLE-UX-001
    requirement_ids:
      - REQ-P0-PLAYABLE-UX-001
    summary: Automated UX assertions passed, but TASK-P0-PLAYTEST-001 observed that the first screen lacks the required main-menu/preparation flow and a usable player HUD. LOCKED status withdrawn; rework required.
    partial_at: 2026-07-15
  - task_id: TASK-P0-COMBAT-PRESENTATION-001
    requirement_ids:
      - REQ-P0-COMBAT-PRESENTATION-001
    summary: Structural layout and feedback assertions passed, but TASK-P0-PLAYTEST-001 observed that the overall combat screen remains visibly placeholder and is not playtest quality. LOCKED status withdrawn; rework required.
    partial_at: 2026-07-15
  - task_id: TASK-P0-PLAYTEST-001
    requirement_ids:
      - REQ-P0-GATE-001
    summary: First observed project-owner session and Godot runtime comparison completed. Automated regressions passed, but entry flow, HUD, and combat presentation failed; formal 3-5 player scoring was not run.
    partial_at: 2026-07-15
  - task_id: TASK-P0-QA-001
    requirement_ids:
      - REQ-P0-GATE-001
    summary: P0 QA runner executed available regressions and report/registry checks; manual Godot runtime and VisualPreview screenshots captured.
    partial_at: 2026-07-15
blocked:
  - task_id: TASK-P0-PLAYABLE-SHELL-002
    reason: Final scripts load in Godot 4.7, but the required post-patch suite rerun was blocked before execution by the current Codex approval usage limit. Automated verification and owner retest are both still required before LOCKED.
    blocked_at: 2026-07-15
  - task_id: TASK-P0-PLAYTEST-001
    reason: P0 Gate failed because the candidate opens directly into a START placeholder, lacks the required main-menu/preparation flow and usable player HUD, and is not yet presentation-ready for formal questionnaire scoring.
    blocked_at: 2026-07-15
  - task_id: TASK-P0-QA-001
    reason: P0 Gate failed the observed Playtest because the candidate lacks the required entry flow, usable HUD composition, and playtest-quality combat presentation.
    blocked_at: 2026-07-15
next_tasks:
  - task_id: TASK-P0-PLAYABLE-SHELL-002
    status: VERIFICATION_BLOCKED
    note: Rerun tools/run_playable_shell_tests.ps1 when execution permission is available, then owner should verify cardinal map doors, E-only transitions, attack telegraphs, Space/K dodge, corpse removal, and no enemy respawn on cleared-room revisit. Do not start TASK-P0-PLAYTEST-002 until these pass.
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

## 7.1 Latest Test Status

```yaml
last_test_results:
  run_id: RUN-20260715-PLAYABLE-SHELL-REMEDIATION-002
  report_path: test_reports/2026-07-15/TASK-P0-PLAYABLE-SHELL-002/test_report.md
  suites_requested:
    - SUITE-PLAYABLE-SHELL-P0
    - SUITE-COMBAT-CORE
    - SUITE-ENEMY-ROOM
    - SUITE-DUNGEON-SEED
    - SUITE-PLAYABLE-UX-P0
    - SUITE-COMBAT-PRESENTATION-P0
    - SUITE-SESSION-P0
    - SUITE-SAVE-CORE
    - SUITE-PERFORMANCE-P0
    - SUITE-P0-BOOTSTRAP
  suites_executed:
    - SUITE-PLAYABLE-SHELL-P0
  passed: 0
  failed: 0
  blocked: 1
  skipped: 0
  not_run: 59
  conclusion: BLOCKED_PERMISSION_USAGE_LIMIT
last_test_report_path: test_reports/2026-07-15/TASK-P0-PLAYABLE-SHELL-002/test_report.md
last_changed_files:
  - gameplay/characters/yan_wugui_player.gd
  - gameplay/enemies/base_enemy.gd
  - gameplay/dungeon/dungeon_generator.gd
  - content/bootstrap/main.gd
  - gameplay/dungeon/dungeon_runtime.gd
  - gameplay/rooms/room_boundary_controller.gd
  - gameplay/rooms/p0_exploration_room.gd
  - gameplay/rooms/combat_room_controller.gd
  - gameplay/rooms/SingleCombatRoom.tscn
  - presentation/ui/ink_theme.gd
  - presentation/ui/ink_backdrop.gd
  - presentation/ui/playable_shell.gd
  - presentation/ui/runtime_hud.gd
  - tests/integration/test_playable_shell_p0.gd
  - tests/integration/test_room_playability_p0.gd
  - tests/integration/test_dungeon_seed.gd
  - tests/integration/test_playable_ux_p0.gd
  - tests/integration/test_combat_presentation_p0.gd
  - tests/integration/test_combat_room.gd
  - tools/run_playable_shell_tests.ps1
  - production_registry.json
  - CURRENT.md
  - test_reports/2026-07-15/TASK-P0-PLAYABLE-SHELL-002/test_report.md
  - test_reports/2026-07-15/TASK-P0-PLAYABLE-SHELL-002/results.json
  - test_reports/2026-07-15/TASK-P0-PLAYABLE-SHELL-002/logs/godot_startup_retest.log
  - test_reports/2026-07-15/TASK-P0-PLAYABLE-SHELL-002/logs/room_playability_p0_retest_attempt.log
  - test_reports/latest/test_report.md
  - test_reports/latest/results.json
last_known_good_build: b32eab3945a1c290f47309607571d59bf9e84389; final remediation scripts load in Godot 4.7, but no post-patch full-suite PASS exists.
known_issues:
  - TASK-P0-PLAYABLE-SHELL-002 cannot be LOCKED until the final automated suite rerun and owner retest pass.
  - Codex execution approval usage limit blocked the final Godot test rerun; this is a tooling blocker, not a recorded engine failure.
  - Formal P0 questionnaire scoring remains NOT_RUN until TASK-P0-PLAYABLE-SHELL-002 owner retest passes.
  - Combat and room visuals remain code-native P0 placeholders; no final art acceptance is claimed.
technical_debt:
  - Earlier room/session tests used direct clear and navigation helpers, which masked broken physical input; TEST-SHELL-BOUNDARY/ATTACK/DOOR-MAP/START-DOORS now cover the playable path.
  - Godot can emit SCRIPT ERROR while a SceneTree test still exits 0; the current task runner now rejects logs containing engine errors.
  - v1.0/v1.1 provide useful title-screen, ink-theme, HUD, map and objective-panel patterns, but their monolithic Main.gd architecture must not be copied.
  - Combat presentation remains code-native placeholder rendering; no final art/UI asset is claimed.
  - Performance test runner uses a fixed run id for this task; future test tooling should add timestamp granularity.
  - Performance coverage is headless smoke/short-soak only; release-grade profiling remains future work.
  - Save Core is local-only and P0 schema-only; cloud sync, accounts, release migration framework, and save UI remain outside current scope.
  - Final art acceptance remains outside this placeholder session result.
```

## 8. Handoff

```yaml
handoff:
  timestamp: 2026-07-15
  task_id: TASK-P0-PLAYABLE-SHELL-002
  result: PARTIAL_TEST_BLOCKED
  summary: Cardinal graph edges, E-only door interaction, visible E hints, player attack range/slash placeholders, enemy windup telegraphs, physical data-driven dodge, nonblocking corpse cleanup, and cleared-room persistence are implemented. Godot 4.7 final script loading passes; the required final test rerun is blocked by the current Codex approval usage limit.
  changed_files:
    - gameplay/characters/yan_wugui_player.gd
    - gameplay/enemies/base_enemy.gd
    - gameplay/dungeon/dungeon_generator.gd
    - content/bootstrap/main.gd
    - gameplay/dungeon/dungeon_runtime.gd
    - gameplay/rooms/room_boundary_controller.gd
    - gameplay/rooms/p0_exploration_room.gd
    - gameplay/rooms/combat_room_controller.gd
    - gameplay/rooms/SingleCombatRoom.tscn
    - presentation/ui/ink_theme.gd
    - presentation/ui/ink_backdrop.gd
    - presentation/ui/playable_shell.gd
    - presentation/ui/runtime_hud.gd
    - tests/integration/test_playable_shell_p0.gd
    - tests/integration/test_room_playability_p0.gd
    - tests/integration/test_dungeon_seed.gd
    - tests/integration/test_playable_ux_p0.gd
    - tests/integration/test_combat_presentation_p0.gd
    - tests/integration/test_combat_room.gd
    - tools/run_playable_shell_tests.ps1
    - production_registry.json
    - CURRENT.md
    - test_reports/2026-07-15/TASK-P0-PLAYABLE-SHELL-002/test_report.md
    - test_reports/2026-07-15/TASK-P0-PLAYABLE-SHELL-002/results.json
    - test_reports/latest/test_report.md
    - test_reports/latest/results.json
  tests:
    run_id: RUN-20260715-PLAYABLE-SHELL-REMEDIATION-002
    report_path: test_reports/2026-07-15/TASK-P0-PLAYABLE-SHELL-002/test_report.md
    suites_requested: [SUITE-PLAYABLE-SHELL-P0, SUITE-COMBAT-CORE, SUITE-ENEMY-ROOM, SUITE-DUNGEON-SEED, SUITE-PLAYABLE-UX-P0, SUITE-COMBAT-PRESENTATION-P0, SUITE-SESSION-P0, SUITE-SAVE-CORE, SUITE-PERFORMANCE-P0, SUITE-P0-BOOTSTRAP]
    passed: 0
    failed: 0
    blocked: 1
    skipped: 0
    not_run: 59
  blockers:
    - Final automated suite rerun is blocked by the current Codex execution approval usage limit.
    - Owner retest must verify cardinal doors, E-only transitions, attack telegraphs, physical dodge, corpse removal, and cleared-room revisit persistence.
    - Formal 3-5 player scoring remains deferred until this owner retest passes.
  next_task_id: TASK-P0-PLAYABLE-SHELL-002
  resume_instructions: Continue only TASK-P0-PLAYABLE-SHELL-002 verification. Run tools/run_playable_shell_tests.ps1 when permission is available, then perform the focused owner retest. Do not start TASK-P0-PLAYTEST-002 yet.
```

## 9. 新会话恢复协议

新模型、新对话或上下文压缩后必须：

1. 重新读取`AGENTS.md`，并报告已读取的`rule_version`、`state_version`、`project_state`和`current_task_id`。
2. 扫描目录，核对本文件事实；如不一致，先更新差异，不直接实施后续任务。
3. 只读取当前任务关联章节，不凭历史聊天补全。
4. 读取`TESTING.md`并明确复述任务目标、允许范围、禁止范围、强制测试套件和验收项。
5. 继续最近一个未完成任务；不得自行选择“看起来更有趣”的后续系统。
