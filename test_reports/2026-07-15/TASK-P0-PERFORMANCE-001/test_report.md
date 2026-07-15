# P0 Performance Test Report

test_run_id: RUN-20260715-PERFORMANCE-TASK-P0-PERFORMANCE-001
task_id: TASK-P0-PERFORMANCE-001
conclusion: PASS

## Requested

- SUITE-PERFORMANCE-P0
- save_session_bootstrap_regression

## Executed

- SUITE-PERFORMANCE-P0
- SUITE-SAVE-CORE
- SUITE-SESSION-P0
- SUITE-P0-BOOTSTRAP

## Metrics

Path: test_reports/2026-07-15/TASK-P0-PERFORMANCE-001/metrics/performance_metrics.json

{"avg_process_frame_ms":6.81058333333333,"p95_process_frame_ms":6.908,"peak_node_count":77,"save_load_iterations":30,"save_load_loop_ms":160.178,"session_path_ms":69.817,"startup_ms":63.149}

## Passed

- TEST-PERF-STARTUP-001
- TEST-PERF-SESSION-002
- TEST-PERF-SAVE-003
- TEST-PERF-NODECOUNT-004
- TEST-PERF-METRICS-005
- TEST-SAVE-EMPTY-001
- TEST-SAVE-WRITE-002
- TEST-SAVE-READ-003
- TEST-SAVE-ATOMIC-004
- TEST-SAVE-CORRUPT-005
- TEST-SAVE-SESSION-006
- TEST-SESSION-NAV-001
- TEST-SESSION-ROOM-002
- TEST-SESSION-BOSS-003
- TEST-SESSION-SETTLEMENT-004
- TEST-SESSION-BLOCKERS-005
- TEST-PERF-BOOTSTRAP-006


## Failed



## Blocked



## Skipped



## Not Run



## Risks

- This is a P0 headless performance smoke/short soak runner, not a release-grade profiler pass.
- P0 Gate remains blocked until Playtest/gate scoring exists and passes.
