# P0 Playable Shell Remediation Test Report

test_run_id: RUN-20260715-PLAYABLE-SHELL-REMEDIATION-002
task_id: TASK-P0-PLAYABLE-SHELL-002
conclusion: BLOCKED

## Scope

- Cardinal dungeon graph edges and matching room doors.
- E-only door interaction with visible E hints.
- Attack range, slash, impact, and enemy windup placeholders.
- Data-driven physical dodge movement and trail.
- Immediate corpse collision disable and delayed visual cleanup.
- Cleared-room persistence across leave, revisit, save, and load.

## Commands And Results

- `Godot_v4.7-stable_win64_console.exe --headless --path . --quit-after 1`: exit 0; final scripts load in Godot 4.7.
- `Godot_v4.7-stable_win64_console.exe --headless --path . --script res://tests/integration/test_room_playability_p0.gd`: executed before the final test-timing correction; failed only because the automated revisit attempted to re-enter during the existing 0.35 second transition cooldown.
- The test was corrected to wait for the real transition cooldown. The required rerun was then blocked before execution because the Codex approval system reported its current usage limit.
- The full `tools/run_playable_shell_tests.ps1` suite was not run after the final patch.

## Status Counts

- passed: 0
- failed: 0
- blocked: 1
- skipped: 0
- not_run: 59

No current test is marked PASS because the code changed after the partial test attempt.

## Evidence

- `logs/godot_startup_retest.log`
- `logs/room_playability_p0_retest_attempt.log`

## Remaining Risks

- Final automated verification and owner visual retest remain required.
- Enemy attack telegraphs are presentation placeholders; enemy damage behavior was not expanded.
- All visuals remain code-native P0 placeholders; no final art acceptance is claimed.

## Rollback

Revert the current remediation changes to commit `b32eab3945a1c290f47309607571d59bf9e84389`. Preserve unrelated user changes in `project.godot`, prior report logs, and untracked Godot import metadata.
