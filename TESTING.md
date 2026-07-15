# TESTING.md — 《仙途·墨渊》统一测试与质量保障规格

> **文档版本：v1.0**  
> **适用模式：空工程从零开发，覆盖P0/P1/P2**  
> **职责：定义测试分类、测试ID、目录、触发条件、强制测试套件、通过标准、证据格式、失败处理和阶段闸口执行方法。**  
> 本文件负责“怎么测、何时测、以什么证据判定通过”；`AGENTS.md`负责强制开发工作协议；主设计负责“为什么测和体验目标”；数据规格负责“公式、数值与模拟阈值”；美术Prompt清单负责“资产输出和视觉验收要求”；`CURRENT.md`负责“本轮实际执行结果与下一任务”。

---

## 0. 文档Manifest与联动合同

```yaml
project_id: xiantu_moyuan
spec_type: testing_and_quality
spec_version: 1.0
spec_set_version: 6.0
main_spec: "《仙途·墨渊》完备设计与生产规格 v6.0.md"
data_spec: "《仙途·墨渊》游戏数据设计规格 v2.1.md"
art_prompt_spec: "《仙途·墨渊》美术资源Prompts清单 v2.1.md"
agent_rules: "AGENTS.md"
agent_rules_version: 1.0
current_state: "CURRENT.md"
engine_target: "Godot 4.7"
project_start_mode: "CLEAN_START"
initial_test_state: "NOT_CREATED"
```

### 0.1 权威来源

| 信息 | 唯一权威来源 |
|---|---|
| 开发AI的强制读取、执行、测试、交接与停止规则 | `AGENTS.md` |
| 游戏体验目标、阶段闸口、功能目的 | 主设计v6.0 |
| 公式、字段、具体数值、模拟阈值 | 数据规格v2.1 |
| 视觉输出、Alpha、锚点、分层与资源验收 | Prompt清单v2.1与主设计视觉章节 |
| 测试分类、执行条件、证据、报告和失败策略 | **本文件** |
| 当前实际执行了什么、是否通过、阻塞和下一任务 | `CURRENT.md`与测试报告 |
| 工程真实行为 | 实际构建、日志、截图、性能采样和Playtest记录 |

发生冲突时：

1. 测试阈值引用了数值时，以数据规格为准。
2. 测试阈值引用了体验闸口时，以主设计为准。
3. 测试执行方式、证据和报告格式，以本文件为准。
4. 文档写着“应通过”不等于实际通过；只有测试证据可以更新`CURRENT.md`。

### 0.2 AI强制测试协议

任何AI任务在写操作前必须：

```text
读取AGENTS强制规则
→读取CURRENT当前任务
→读取主设计需求与验收
→读取数据/美术相关规格
→读取本文件的任务测试矩阵
→声明required_test_suites与test_ids
→实施
→实际执行测试
→保存证据和报告
→更新CURRENT
```

禁止：

- 只说“理论上可运行”或“代码看起来正确”。
- 未运行测试却填写`PASS`。
- 为通过测试而删除测试、降低阈值、扩大容差或写死特殊返回值。
- 只执行冒烟测试就宣称功能、性能、数值或美术完成。
- 用截图代替可自动验证的数值测试；也不能用自动测试替代必须人工判断的手感和视觉测试。

---

## 1. 测试体系总览

### 1.1 测试层级

| 层级 | 名称 | 主要回答的问题 | 典型执行频率 |
|---|---|---|---|
| T0 | 文档与静态一致性 | 文件、版本、ID、Schema和引用是否自洽 | 每次规格/数据修改 |
| T1 | 单元测试 | 单个公式、函数、状态转换是否正确 | 每次代码修改 |
| T2 | 组件/数据测试 | Registry、数据加载、单个实体或资源组件是否正确 | 每个模块完成时 |
| T3 | 集成测试 | 战斗、动画、Hitbox、VFX、掉落、UI等是否正确联动 | 每个系统接入时 |
| T4 | 端到端/Session测试 | 从启动到结算、保存和继续是否闭环 | 每个里程碑 |
| T5 | 非功能测试 | 性能、内存、泄漏、兼容、可访问性和稳定性是否达标 | 阶段中后期与发布前 |
| T6 | Playtest | 手感、理解度、难度、构筑乐趣和重玩意愿是否成立 | 阶段闸口 |

冒烟测试属于T2/T4的最小子集，只证明关键路径没有立即失效，不替代其他层级。

### 1.2 测试类型

```text
DOC_CONSISTENCY
SMOKE
UNIT
DATA_VALIDATION
COMPONENT
INTEGRATION
FUNCTIONAL
REGRESSION
DETERMINISM
SAVE_MIGRATION
SIMULATION
VISUAL_QA
PERFORMANCE
STRESS
SOAK
LEAK
COMPATIBILITY
EXPORT
ACCESSIBILITY
PLAYTEST
```

### 1.3 风险优先级

| 优先级 | 含义 | 处理规则 |
|---|---|---|
| P0/Critical | 崩溃、存档损坏、无限循环、无法启动、错误扣血/重复奖励 | 阻断合并和阶段闸口 |
| P1/High | 核心功能错误、严重性能下降、主要资源不可读 | 阻断当前任务完成 |
| P2/Medium | 边缘流程、局部视觉、低频兼容问题 | 可带明确缺陷进入后续修复队列 |
| P3/Low | 文案、轻微布局、非阻断表现瑕疵 | 登记后排期 |

---

## 2. 测试目录与产物

空工程初始化时建立：

```text
res://tests/
├── unit/
│   ├── core/
│   ├── combat/
│   ├── dungeon/
│   └── progression/
├── data/
├── component/
├── integration/
├── smoke/
├── regression/
├── deterministic/
├── save/
├── performance/
├── soak/
├── visual/
├── compatibility/
├── fixtures/
└── helpers/

test_reports/
├── latest/
└── <YYYY-MM-DD>/<TASK-ID>/
    ├── test_report.md
    ├── results.json
    ├── logs/
    ├── screenshots/
    ├── metrics/
    └── failures/
```

规则：

- 自动测试代码进入`res://tests/`；报告与大体积证据进入`test_reports/`，不打包进发布资源。
- 固定输入、Seed、伪数据和占位资源进入`fixtures/`。
- 所有失败必须保留最小复现输入、Seed、日志和相关资源ID。
- `latest`可以指向最近一次报告，但历史报告不得静默覆盖。

---

## 3. 测试ID与记录结构

### 3.1 ID规范

| 类型 | 格式 | 示例 |
|---|---|---|
| 测试用例 | `TEST-<SYSTEM>-<OBJECT>-<NNN>` | `TEST-COMBAT-YAN-ATTACK3-001` |
| 测试套件 | `SUITE-<PHASE|DOMAIN>-<NAME>` | `SUITE-P0-BOOTSTRAP` |
| 回归用例 | `REG-<BUG-ID>` | `REG-BUG-0042` |
| Playtest轮次 | `PT-<PHASE>-<ITERATION>` | `PT-P0-002` |
| 性能场景 | `PERF-<SCENARIO>` | `PERF-MAX-VFX-P0` |

### 3.2 `TestCaseRecord`

```text
TestCaseRecord {
  test_id: string,
  suite_ids: string[],
  phase: P0 | P1 | P2,
  type: enum,
  priority: P0 | P1 | P2 | P3,
  requirement_ids: string[],
  task_ids: string[],
  data_ids: string[],
  asset_ids: string[],
  code_modules: string[],
  preconditions: string[],
  steps: string[],
  expected: string[],
  timeout_seconds: float?,
  deterministic_seed: string?,
  automation: AUTO | SEMI_AUTO | MANUAL,
  trigger: string[],
  status: NOT_CREATED | READY | PASS | FAIL | BLOCKED | SKIPPED,
  evidence_paths: string[],
  last_run: datetime?,
  notes: string?
}
```

`SKIPPED`必须填写原因和批准者；阶段闸口所需的P0/P1测试不得无理由跳过。

---

## 4. 强制测试套件

| Suite ID | 内容 | 初始阶段 |
|---|---|---|
| `SUITE-DOC-CONSISTENCY` | 六份活动文档存在、版本匹配、Manifest互相引用、无旧版路径漂移 | Bootstrap |
| `SUITE-P0-BOOTSTRAP` | 工程可打开、主场景可启动退出、目录和Registry存在 | P0 Bootstrap |
| `SUITE-DATA-STATIC` | Schema、ID唯一、引用、范围、阶段隔离、内容池 | P0 Data起 |
| `SUITE-COMBAT-CORE` | 属性、伤害、攻击时间轴、Hitbox、受击、闪避、死亡 | P0 Combat |
| `SUITE-ENEMY-ROOM` | AI、房间锁门/开门、生成和清理 | P0 Enemy/Room |
| `SUITE-DUNGEON-SEED` | 迷宫连通性、Seed复现、随机流隔离 | P0 Dungeon |
| `SUITE-BOSS-P0` | Boss阶段、技能前摇、奖励和结算 | P0 Boss |
| `SUITE-BUILD-ECONOMY-P0` | 武器、遗物、格局、掉落、商店和经济模拟 | P0 Build |
| `SUITE-VISUAL-P0` | 角色、VFX、UI、环境的Alpha、锚点、可读性和装载 | P0 Visual |
| `SUITE-SAVE-CORE` | 新存档、保存、读取、中断继续、损坏回退 | P0 Session后 |
| `SUITE-PERFORMANCE-P0` | 最大P0场景、帧时间、内存、对象池和30分钟浸泡 | P0 QA |
| `SUITE-SESSION-P0` | 启动→角色→迷宫→Boss→结算→保存的端到端流程 | P0 QA |
| `SUITE-P0-GATE` | 上述P0套件+P0 Playtest | P0闸口 |
| `SUITE-P1-CONTENT` | 四角色、20武器、25敌人、40遗物、五层完整回归 | P1 |
| `SUITE-P1-GATE` | P1自动化、性能、兼容、模拟与Playtest | P1闸口 |
| `SUITE-P2-META` | 异化、祖物、业力树、黑市、挑战、无尽、存档迁移 | P2 |
| `SUITE-P2-GATE` | P2长期进度、无尽稳定、挑战公平和留存Playtest | P2闸口 |

---

## 5. 从零任务—测试矩阵

| Task ID | 最低强制套件 | 关键证据 |
|---|---|---|
| `TASK-P0-BOOTSTRAP-001` | `SUITE-DOC-CONSISTENCY`, `SUITE-P0-BOOTSTRAP` | 工程启动日志、目录扫描、Manifest报告 |
| `TASK-P0-DATA-001` | `SUITE-DATA-STATIC` | Schema/ID/引用/阶段隔离结果 |
| `TASK-P0-PLAYER-001` | 玩家组件单元+移动功能测试+启动回归 | 位移轨迹、状态转换、输入日志 |
| `TASK-P0-COMBAT-001` | `SUITE-COMBAT-CORE` | 公式结果、AttackData时间线、命中次数 |
| `TASK-P0-ENEMY-001` | 敌人组件+AI功能+战斗回归 | AI状态、攻击前摇、死亡/掉落 |
| `TASK-P0-ROOM-001` | `SUITE-ENEMY-ROOM` | 锁门/刷怪/清房/开门端到端记录 |
| `TASK-P0-DUNGEON-001` | `SUITE-DUNGEON-SEED` | 1000 Seed连通率、同Seed哈希一致 |
| `TASK-P0-BOSS-001` | `SUITE-BOSS-P0` | 阶段转换、技能权重、结算证据 |
| `TASK-P0-BUILD-001` | `SUITE-BUILD-ECONOMY-P0` | 经济模拟、Build可行率、循环检测 |
| `TASK-P0-VISUAL-001` | `SUITE-VISUAL-P0` +相关功能/性能回归 | Preview截图、Alpha/锚点报告、帧时间 |
| `TASK-P0-QA-001` | `SUITE-SESSION-P0`, `SUITE-SAVE-CORE`, `SUITE-PERFORMANCE-P0`, `SUITE-P0-GATE` | 完整报告包和Playtest记录 |

任务合同可增加专项测试，但不得低于本表。

---

## 6. T0：文档、Schema与数据静态测试

### 6.1 文档一致性

`SUITE-DOC-CONSISTENCY`至少检查：

- `AGENTS.md`、`CURRENT.md`、主设计v6.0、数据v2.1、Prompt v2.1、`TESTING.md`均存在。
- 六份文件的`project_id/spec_set_version`一致；`AGENTS.md.rule_version`与各Manifest引用一致。
- 文件名和Manifest互相引用无缺失；启动读取顺序均以`AGENTS.md`为首。
- `CURRENT.md.current_task_id`存在于任务队列。
- 当前阶段未启用P1/P2。
- 活动规格不引用已废弃的旧工程路径、旧版本为当前权威源。

### 6.2 数据静态校验

以数据规格§16和§34.2为阈值来源，至少检查：

- Schema字段与类型。
- ID唯一、大小写和别名。
- 所有跨记录引用存在。
- 数值范围、概率、时间轴和硬上限。
- P1/P2阶段隔离。
- 内容池非空、保底可达、权重合法。
- 触发图无无限循环。
- `test_ids`在记录进入`TESTING/LOCKED`前非空。

失败时输出：记录ID、字段、实际值、期望范围、引用链和修复建议。

---

## 7. T1/T2：单元与组件测试

### 7.1 核心公式

首批必须覆盖：

```text
属性聚合与软/硬上限
Armor与元素抗性
暴击与多段独立判定
治疗、吸血和护盾顺序
韧性、破势与恢复
状态积累、持续和抗性
掉落权重、保底和价格
五行格局与标签匹配
```

使用边界值、零值、负值、最大值和非法值；非法输入必须明确拒绝或归一，不得产生NaN/Infinity。

### 7.2 玩家与敌人组件

- 状态机只允许合法转换。
- 移动不依赖渲染帧率。
- 无敌帧、冷却和输入缓存使用时间而非动画帧号。
- 死亡后禁止继续攻击、掉落重复生成或信号重复触发。
- 对象回收后状态、Timer和信号必须清理。

---

## 8. T3：战斗与系统集成测试

### 8.1 攻击链

每个`AttackData`至少有：

```text
输入/AI决策
→进入动作状态
→Startup无伤害
→Release/Active启用正确判定
→每目标命中次数符合HitMode
→伤害、韧性、击退和状态正确
→VFX/音频/顿帧在允许误差内
→Recovery和取消窗口正确
→回到合法状态
```

必须覆盖：高攻速、低帧率、同屏多目标、目标提前死亡、攻击者死亡、闪避取消、暂停/恢复和对象池复用。

### 8.2 系统联动

- 击杀→掉落→拾取→背包/五行盘→属性重算。
- 房间进入→锁门→刷怪→清房→开门。
- Boss阶段→不可攻击窗口→奖励→层间结算。
- UI显示值与Registry最终值一致。
- 替换美术资源不改变判定时间和数值。

---

## 9. T4：确定性、Session与存档

### 9.1 Seed确定性

随机流至少拆分：

```text
layout_rng
combat_rng
reward_rng
event_rng
cosmetic_rng
```

相同Seed与相同输入序列必须产生一致的迷宫、房间池、掉落和事件；装饰随机不得改变玩法结果。

最低自动样本：

- P0连通性：1000个Seed，START到BOSS可达率100%。
- 同Seed哈希：至少100个Seed重复执行3次，玩法结果一致。
- 随机流隔离：额外播放VFX或多一次装饰随机不改变奖励结果。

### 9.2 Session端到端

P0候选版必须验证：

```text
启动
→进入主菜单/最小入口
→选择燕无归
→开始一局
→完成战斗房
→获取并装配构筑内容
→进入Boss
→结算
→保存
→退出
→重新启动并读取
```

### 9.3 存档

从空项目开始即测试：

- 无存档首次启动。
- 正常保存和读取。
- 写入中断时使用临时文件/原子替换，不损坏上一有效存档。
- 未知字段和旧Schema的明确处理。
- 损坏存档回退、备份和用户提示。
- 已发布版本后新增跨版本迁移、重复奖励和ID映射测试。

---

## 10. T5：性能、压力、浸泡、泄漏与兼容

### 10.1 性能指标

具体预算以主设计§23、§31为准。报告至少记录：

```text
average_fps
1_percent_low_fps
p50/p95/p99_frame_time_ms
peak_frame_time_ms
memory_start/peak/end
node_count_start/peak/end
active_vfx/particles/projectiles
object_pool_hit_rate
loading_time
```

不能只报告平均FPS。

### 10.2 压力场景

- 最大同屏敌人、弹体、召唤物、领域、伤害数字和VFX。
- 多种Boss预警与环境危险叠加。
- 连续触发对象池借出/归还。
- 低档质量下核心轮廓和预警仍可读。

### 10.3 浸泡与泄漏

P0最低：

- 普通运行30分钟。
- 高频战斗20分钟。
- 房间进入退出100次。
- VFX生成回收10000次。
- 保存读取100次。

前后比较节点、信号、Timer、AudioStreamPlayer、对象池借出数和内存。允许受控缓存达到平台后稳定；持续单调增长视为失败。

### 10.4 兼容、输入与导出

- Windows目标构建可启动。
- 1280×720逻辑画布在16:9、16:10、4:3和超宽屏不拉伸角色。
- 键鼠与手柄映射；移动端进入对应阶段后增加触控。
- 失焦/恢复、暂停、窗口调整和输入设备热切换。
- Debug与Release导出均检查资源缺失和大小写路径问题。

---

## 11. 视觉、VFX、UI与可访问性测试

### 11.1 自动视觉审计

以主设计§32和Prompt v2.1为来源：

- 图像尺寸、真实Alpha、颜色模式和安全边。
- 绿/蓝幕、黑底伪透明、边缘污染和透明内容触边。
- 帧边界、空帧、重复帧和Atlas元数据。
- 脚点、包围盒、头/胸/骨盆/手/武器尖的异常漂移。
- Profile、PackedScene、材质、对象池和生命周期引用。

### 11.2 人工视觉验收

每项正式资源至少在：透明棋盘、浅色、深色、真实战斗背景、0.25×/0.5×/1×/2×速度、逐帧、三种宽高比和质量档位下验证。

人工判断：

- 身份与透视一致。
- 动作语义和重心连续。
- VFX不遮挡角色、血条和预警。
- 五行与强度层级易辨识。
- UI小尺寸可读，不能只依赖颜色传达关键信息。

### 11.3 美术状态与测试门

```text
GENERATED        → 只需生成记录，不代表通过
APPROVED_CONCEPT → 身份/风格人工通过
APPROVED_SOURCE  → 模型表或关键姿态通过
POSTPROCESSED    → Alpha/画布/锚点静态测试通过
GODOT_PREVIEW    → 装载与逐帧预览通过
INTEGRATED       → 功能和性能集成测试通过
LOCKED           → 阶段视觉套件与回归通过
```

---

## 12. 数值模拟与经济测试

具体公式和阈值以数据规格§16、§32为准。本文件规定执行和证据：

- 固定随机种子和配置快照。
- 报告样本量、均值、中位数、P5/P95、失败比例和异常案例。
- 保存模拟器版本、数据哈希和输入内容池版本。
- 模拟只能筛查，不替代真人操作验证。

P0最低：基础DPS、Boss TTK、房间时长、单层掉落、商店可购性和Build可行率。

P1/P2按数据规格扩大组合量，并执行递归触发图、无尽溢出和挑战词缀可通关性测试。

---

## 13. 回归测试

### 13.1 建立规则

- 每个已确认Bug在修复时必须新增一个最小回归测试或明确说明无法自动化的原因。
- 回归用例引用Bug ID、修复提交、原始复现Seed和预期行为。
- Bug关闭前必须先观察测试失败，再实施修复并观察其通过，避免无效测试。

### 13.2 回归包

| 触发 | 必跑范围 |
|---|---|
| C0文案 | 文档/资源基础检查 |
| C1局部代码或数值 | 相关单元+组件+直接集成+已有回归 |
| C2 Schema/接口/装载 | 全部相关套件+存档+端到端 |
| C3核心机制/阶段范围 | 全量回归+模拟+专项Playtest |

---

## 14. Playtest与阶段闸口

主设计§22定义玩家问卷、权重和P0/P1/P2体验阈值；本文件规定执行证据：

- 测试版本哈希、数据快照、设备和控制方式。
- 玩家画像、人数、是否首次接触。
- 未经提示的完整录像或时间戳记录。
- 原始问卷数据、访谈摘要和观察事件。
- 闸口计算表和未通过项。

Playtest不能在存在P0/Critical自动测试失败时用于“抵消”工程缺陷。自动化全部通过也不能替代Playtest。

---

## 15. 测试触发与完成规则

### 15.1 每次任务

任务结束前至少执行：

1. `SUITE-DOC-CONSISTENCY`或相关静态检查。
2. 当前任务矩阵要求的套件。
3. 受影响模块的回归测试。
4. 最小启动冒烟测试。

### 15.2 合并前

- 无P0/P1未处理失败。
- 测试报告存在且可追溯。
- `CURRENT.md.last_test_results`更新。
- 新数据/资产ID均有引用与测试。
- 跳过项具有理由、风险和补测任务。

### 15.3 阶段闸口

- P0：`SUITE-P0-GATE`。
- P1：`SUITE-P1-GATE`。
- P2：`SUITE-P2-GATE`。

只有阶段套件、性能、存档、回归和Playtest均达到主设计阈值，才能更新`phase_gate`。

---

## 16. 失败、阻塞与不稳定测试

### 16.1 失败分类

```text
PRODUCT_DEFECT
TEST_DEFECT
SPEC_CONFLICT
ENVIRONMENT_FAILURE
MISSING_ASSET
FLAKY
NOT_IMPLEMENTED
```

失败后必须：

- 保留证据。
- 缩小到最小复现。
- 标明影响范围和优先级。
- 更新`CURRENT.blocked/partial`。
- 禁止把`FAIL`改成`SKIPPED`隐藏问题。

### 16.2 Flaky测试

- 任何不稳定测试先标记`FLAKY`并保留失败率。
- 隔离不代表忽略；必须创建修复任务。
- 涉及核心战斗、存档或阶段闸口的Flaky测试仍阻断完成。
- 不允许以重复运行直到偶然通过作为成功判定。

---

## 17. 测试报告格式

每次任务至少生成：

```yaml
test_run_id: RUN-YYYYMMDD-HHMM-<TASK-ID>
task_id: string
spec_set_version: 6.0
git_commit: string | null
build_id: string | null
data_snapshot: string | null
suites_requested: []
suites_executed: []
tests_total: 0
passed: 0
failed: 0
blocked: 0
skipped: 0
duration_seconds: 0
environment: {}
report_path: string
```

`test_report.md`正文必须包含：

- 任务和影响范围。
- 执行命令或操作步骤。
- 通过、失败、阻塞和跳过明细。
- 性能/模拟统计。
- 截图、日志和Seed路径。
- 新风险和回滚建议。
- 是否允许更新任务状态。

### 17.1 `CURRENT.md`最小同步字段

```yaml
last_test_results:
  run_id: null
  report_path: null
  suites_requested: []
  suites_executed: []
  passed: 0
  failed: 0
  blocked: 0
  skipped: 0
  conclusion: NOT_RUN
```

不在`CURRENT.md`复制详细日志；只记录摘要与报告路径。

---

## 18. 空项目初始测试计划

在只有六份活动Markdown、尚无Godot工程时：

### 第一步：规格一致性

执行`SUITE-DOC-CONSISTENCY`，检查六份文件和版本引用。初始可通过纯文件脚本完成。

### 第二步：工程Bootstrap

创建项目和测试骨架后执行`SUITE-P0-BOOTSTRAP`：

```text
TEST-BOOT-PROJECT-001  project.godot存在且可解析
TEST-BOOT-MAIN-002     主场景存在且可启动
TEST-BOOT-EXIT-003     运行10秒后可正常退出
TEST-BOOT-REGISTRY-004 production_registry可解析
TEST-BOOT-PATHS-005    必需目录存在且依赖方向无明显违规
```

### 第三步：更新状态

只有上述测试实际通过后，`CURRENT.md`才能：

```text
project_state: BOOTSTRAPPED
project_godot_exists: true
production_registry_exists: true
current_task_id: TASK-P0-DATA-001
```

若Godot可执行环境不可用，任务结果只能是`BLOCKED_ENVIRONMENT`，不能假定冒烟测试通过。

---

## 19. AI交接检查表

任务完成回复前确认：

- [ ] 已读取`AGENTS.md`、`CURRENT.md`和本文件。
- [ ] 已列出`required_test_suites/test_ids`。
- [ ] 已实际执行，而非只生成测试代码。
- [ ] 失败和未执行项没有隐藏。
- [ ] 报告路径可访问。
- [ ] `CURRENT.md`已同步。
- [ ] 未因测试失败而越级做下一任务。

---

# 文档结束
