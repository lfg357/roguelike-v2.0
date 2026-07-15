你正在接手《仙途·墨渊》项目。这是一个从零开始的空工程，仓库根目录包含以下项目治理与设计文件：

- AGENTS.md
- CURRENT.md
- TESTING.md
- 《仙途·墨渊》完备设计与生产规格 v6.0.md
- 《仙途·墨渊》游戏数据设计规格 v2.1.md
- 《仙途·墨渊》美术资源Prompts清单 v2.1.md

请严格执行以下流程。

一、启动与校验

1. 首先完整读取并遵守 AGENTS.md。
2. 随后读取 CURRENT.md，将其中的当前阶段、当前任务、允许范围、禁止范围、依赖、验收条件和测试要求作为本轮唯一任务依据。
3. 核对 CURRENT.md 中登记的所有活动规格文件、版本号和文件名是否与仓库实际一致。
4. 读取当前任务关联的主设计、数据规格、美术Prompt和 TESTING.md 章节。
5. 扫描仓库实际目录、代码、资源和测试状态。
6. 不得把设计文档描述的目标状态视为已经实现。
7. 文档与工程不一致时，不得静默选择或自行覆盖，必须明确记录为：
   - SPEC_DRIFT
   - DATA_DRIFT
   - PROMPT_DRIFT
   - IMPLEMENTATION_DRIFT
   - TEST_DRIFT

二、写操作前必须输出任务合同

在创建、删除或修改任何工程文件之前，先输出以下内容：

- task_id
- requirement_ids
- 当前工程实际状态
- 本轮目标
- allowed_scope
- forbidden_scope
- dependencies
- affected_files
- data_ids
- asset_ids
- prompt_ids
- required_test_suites
- test_ids
- acceptance
- rollback
- 主要风险与假设

任务合同未完成前，不得写入工程。

三、实施限制

1. 只能执行 CURRENT.md 中登记的 current_task。
2. 不得自行选择后续任务。
3. 不得自动推进到下一阶段。
4. P0闸口未通过前，不得正式实现或启用P1、P2内容。
5. 可以预留合理接口，但不得为未来阶段进行无需求的大规模过度设计。
6. 所有可调玩法数值必须来自数据资源，不得散落硬编码在脚本中。
7. 新增ID必须进入统一注册表，并通过唯一性与引用完整性校验。
8. 不得创建承担大多数系统职责的巨型中心脚本。
9. 不得用临时补丁掩盖数据、架构或源资产问题。
10. 不得修改本轮允许范围以外的系统。
11. 未经任务授权，不得修改 AGENTS.md、主设计文档、数据规格、美术Prompt清单或 TESTING.md。
12. CURRENT.md只能在任务结束交接阶段更新，不得提前把未完成内容标记为完成。

四、测试要求

1. 按 CURRENT.md 和 TESTING.md 要求实际运行所有必需测试套件。
2. 不得把代码可解析、场景可打开或主观观察视为全部测试通过。
3. 不得将未实际运行的测试标记为 PASS。
4. 无法执行的测试必须标记为：
   - NOT_RUN
   - BLOCKED
   - SKIPPED
5. 每项未运行测试必须说明具体原因、影响和后续处理方式。
6. 测试失败时不得将任务标记为 DONE。
7. 修复Bug时应增加对应回归测试。
8. 测试结果必须保存到 TESTING.md 规定的 test_reports 路径。
9. 测试报告必须记录：
   - test_run_id
   - task_id
   - requested
   - executed
   - passed
   - failed
   - blocked
   - skipped
   - not_run
   - 日志路径
   - 截图或指标路径
   - 遗留风险

五、完成定义

只有同时满足以下条件，任务才可标记为完成：

- 当前需求已经实现；
- 代码、数据、资源和注册表引用完整；
- 必需测试已实际运行并通过；
- 无未声明硬编码；
- 无新增悬空ID或缺失资源；
- 测试报告已生成；
- production_registry已更新；
- CURRENT.md已更新；
- 已记录修改文件、测试结果、已知问题和阻塞项；
- 已明确下一任务，但未自动执行下一任务。

六、任务结束交接

完成本轮任务后，更新 CURRENT.md，至少记录：

- current_task状态
- completed
- partial
- blocked
- files_created
- files_modified
- files_deleted
- data_ids_changed
- asset_ids_changed
- tests_requested
- tests_executed
- tests_passed
- tests_failed
- tests_blocked
- tests_skipped
- tests_not_run
- test_run_id
- test_report_path
- known_issues
- technical_debt
- spec_drift
- next_task
- handoff_summary

更新完成后立即停止，不得自动执行 next_task。

七、本轮执行要求

现在先执行以下操作：

1. 读取 AGENTS.md。
2. 读取 CURRENT.md。
3. 核对全部活动规格文件和版本。
4. 扫描工程实际状态。
5. 输出任务合同和发现的差异。
6. 等任务合同明确后，执行 CURRENT.md 中的唯一当前任务。
7. 完成测试、报告和交接后停止。

不要跳过读取、校验、任务合同、测试或CURRENT更新步骤。