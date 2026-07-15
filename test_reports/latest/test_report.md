# P0 Playable Shell Test Report

test_run_id: RUN-20260715-PLAYABLE-SHELL-TASK-P0-PLAYABLE-SHELL-002
task_id: TASK-P0-PLAYABLE-SHELL-002
conclusion: PASS

## Requested And Executed

- SUITE-PLAYABLE-SHELL-P0
- SUITE-COMBAT-CORE
- SUITE-ENEMY-ROOM
- SUITE-PLAYABLE-UX-P0
- SUITE-COMBAT-PRESENTATION-P0
- SUITE-SESSION-P0
- SUITE-SAVE-CORE
- SUITE-PERFORMANCE-P0
- SUITE-P0-BOOTSTRAP


## Passed

- TEST-SHELL-MENU-001
- TEST-SHELL-PREPARATION-002
- TEST-SHELL-HUD-003
- TEST-SHELL-LAYOUT-004
- TEST-SHELL-SESSION-005
- TEST-SHELL-BOOTSTRAP-006
- TEST-SHELL-BOUNDARY-007
- TEST-SHELL-ATTACK-008
- TEST-SHELL-DOOR-MAP-009
- TEST-SHELL-START-DOORS-010
- TEST-COMBAT-ATTACKDATA-001
- TEST-COMBAT-HITBOX-002
- TEST-COMBAT-HURT-DODGE-004
- TEST-COMBAT-FEEDBACK-005
- TEST-COMBAT-DAMAGE-003
- TEST-ROOM-DATA-001
- TEST-ROOM-SCENE-002
- TEST-ROOM-LOCK-003
- TEST-ROOM-SPAWN-CLEAR-004
- TEST-ROOM-COMBAT-SMOKE-005
- TEST-UX-HUD-001
- TEST-UX-ATTACK-002
- TEST-UX-ENEMY-FEEDBACK-003
- TEST-UX-ROOM-GUIDE-004
- TEST-UX-BOSS-SETTLEMENT-005
- TEST-UX-PLAYTEST-BLOCKER-006
- TEST-PRESENTATION-ARENA-001
- TEST-PRESENTATION-SLASH-002
- TEST-PRESENTATION-IMPACT-003
- TEST-PRESENTATION-ENEMY-HP-004
- TEST-PRESENTATION-LAYOUT-005
- TEST-PRESENTATION-BLOCKER-006
- TEST-SESSION-NAV-001
- TEST-SESSION-ROOM-002
- TEST-SESSION-BOSS-003
- TEST-SESSION-SETTLEMENT-004
- TEST-SESSION-BLOCKERS-005
- TEST-SAVE-EMPTY-001
- TEST-SAVE-WRITE-002
- TEST-SAVE-READ-003
- TEST-SAVE-ATOMIC-004
- TEST-SAVE-CORRUPT-005
- TEST-SAVE-SESSION-006
- TEST-PERF-STARTUP-001
- TEST-PERF-SESSION-002
- TEST-PERF-SAVE-003
- TEST-PERF-NODECOUNT-004
- TEST-PERF-METRICS-005


## Failed



## Blocked



## Visual Evidence

- Automated layout checks cover the 1280x720 menu, preparation room, HUD regions, arena, and compact map.
- Owner playtest defects are covered by physical wall collision, real J-input damage, graph-door direction matching, and START-room door tests.
- Manual Windows/Godot inspection confirmed the START room contains the player and exactly the left/right/down doors represented by the current seeded map, without layout offset.
- Combat-room manual retest remains `OWNER_RETEST_REQUIRED`; desktop automation cannot hold movement keys long enough to traverse the room.

## Remaining Risks

- All visuals remain code-native P0 placeholders; no formal art asset is claimed.
- P0 Gate remains blocked until TASK-P0-PLAYTEST-002 performs the observed session and formal gate scoring.

## Post-Handoff Validation

- After `production_registry.json` and `CURRENT.md` were updated, `res://tests/smoke_test.gd` was run again with Godot 4.7: `TEST-BOOT-MAIN-002 PASS`, `TEST-BOOT-EXIT-003 PASS`.
