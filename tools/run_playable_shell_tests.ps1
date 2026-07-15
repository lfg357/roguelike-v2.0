param(
    [string]$GodotExe = "C:\Users\AdminLFG\AppData\Local\Programs\Godot\Godot_v4.7-stable_win64_console.exe"
)

$ErrorActionPreference = "Stop"
$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$TaskId = "TASK-P0-PLAYABLE-SHELL-002"
$RunId = "RUN-20260715-PLAYABLE-SHELL-$TaskId"
$ReportRoot = Join-Path (Get-Location) "test_reports\2026-07-15\$TaskId"
$LatestRoot = Join-Path (Get-Location) "test_reports\latest"
$LogRoot = Join-Path $ReportRoot "logs"
$ScreenshotRoot = Join-Path $ReportRoot "screenshots"
$MetricsRoot = Join-Path $ReportRoot "metrics"
$FailuresRoot = Join-Path $ReportRoot "failures"

New-Item -ItemType Directory -Force -Path $LogRoot, $ScreenshotRoot, $MetricsRoot, $FailuresRoot, $LatestRoot | Out-Null
Get-ChildItem -LiteralPath $FailuresRoot -Filter "*.txt" -File | Remove-Item -Force

$Passed = New-Object System.Collections.Generic.List[string]
$Failed = New-Object System.Collections.Generic.List[string]
$Blocked = New-Object System.Collections.Generic.List[string]
$Skipped = New-Object System.Collections.Generic.List[string]
$NotRun = New-Object System.Collections.Generic.List[string]
$Executions = New-Object System.Collections.Generic.List[object]

function Add-Pass([string]$id) {
    if (-not $Passed.Contains($id)) { $Passed.Add($id) | Out-Null }
}

function Add-Fail([string]$id, [string]$message) {
    $Failed.Add("$id - $message") | Out-Null
    $message | Set-Content -Encoding UTF8 -Path (Join-Path $FailuresRoot "$id.txt")
}

function Invoke-GodotTest([string]$suite, [string]$script, [string]$logName, [string[]]$passIds) {
    $logPath = Join-Path $LogRoot $logName
    if (-not (Test-Path -LiteralPath $GodotExe)) {
        $Blocked.Add("$suite - Godot executable not found at $GodotExe") | Out-Null
        return
    }
    $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    $output = & $GodotExe --headless --path . --script $script 2>&1
    $exitCode = $LASTEXITCODE
    $ErrorActionPreference = $previousErrorActionPreference
    $stopwatch.Stop()
    $output | Set-Content -Encoding UTF8 -Path $logPath
    $outputText = $output -join "`n"
    $Executions.Add([ordered]@{
        suite = $suite
        command = "$GodotExe --headless --path . --script $script"
        exit_code = $exitCode
        duration_ms = $stopwatch.ElapsedMilliseconds
        log_path = $logPath.Replace((Get-Location).Path + "\", "").Replace("\", "/")
    }) | Out-Null
    if ($exitCode -eq 0 -and $outputText -notmatch "SCRIPT ERROR:|ERROR:") {
        foreach ($id in $passIds) { Add-Pass $id }
    } else {
        Add-Fail $suite "Godot test $script exited with code $exitCode or emitted an engine error. See $logPath"
    }
}

Invoke-GodotTest "SUITE-PLAYABLE-SHELL-P0" "res://tests/integration/test_playable_shell_p0.gd" "playable_shell_p0.log" @("TEST-SHELL-MENU-001", "TEST-SHELL-PREPARATION-002", "TEST-SHELL-HUD-003", "TEST-SHELL-LAYOUT-004", "TEST-SHELL-SESSION-005", "TEST-SHELL-BOOTSTRAP-006")
Invoke-GodotTest "SUITE-PLAYABLE-SHELL-P0" "res://tests/integration/test_room_playability_p0.gd" "room_playability_p0.log" @("TEST-SHELL-BOUNDARY-007", "TEST-SHELL-ATTACK-008", "TEST-SHELL-DOOR-MAP-009", "TEST-SHELL-START-DOORS-010", "TEST-SHELL-CARDINAL-GRAPH-011", "TEST-SHELL-INTERACT-012", "TEST-SHELL-ATTACK-VFX-013", "TEST-SHELL-DODGE-014", "TEST-SHELL-CLEARED-REVISIT-015", "TEST-SHELL-DEATH-CLEANUP-016")
Invoke-GodotTest "SUITE-DUNGEON-SEED" "res://tests/integration/test_dungeon_seed.gd" "dungeon_seed.log" @("TEST-DUNGEON-DATA-001", "TEST-DUNGEON-CONNECTIVITY-002", "TEST-DUNGEON-DETERMINISM-003", "TEST-DUNGEON-RNG-ISOLATION-004", "TEST-DUNGEON-RUNTIME-ENTRY-005")
Invoke-GodotTest "SUITE-COMBAT-CORE" "res://tests/component/test_combat_controller.gd" "combat_controller.log" @("TEST-COMBAT-ATTACKDATA-001", "TEST-COMBAT-HITBOX-002", "TEST-COMBAT-HURT-DODGE-004")
Invoke-GodotTest "SUITE-COMBAT-CORE" "res://tests/unit/combat/test_attack_data.gd" "attack_data.log" @("TEST-COMBAT-ATTACKDATA-001", "TEST-COMBAT-HITBOX-002", "TEST-COMBAT-FEEDBACK-005")
Invoke-GodotTest "SUITE-COMBAT-CORE" "res://tests/unit/combat/test_damage_calculator.gd" "damage_calculator.log" @("TEST-COMBAT-DAMAGE-003", "TEST-COMBAT-FEEDBACK-005")
Invoke-GodotTest "SUITE-ENEMY-ROOM" "res://tests/integration/test_combat_room.gd" "combat_room.log" @("TEST-ROOM-DATA-001", "TEST-ROOM-SCENE-002", "TEST-ROOM-LOCK-003", "TEST-ROOM-SPAWN-CLEAR-004", "TEST-ROOM-COMBAT-SMOKE-005")
Invoke-GodotTest "SUITE-PLAYABLE-UX-P0" "res://tests/integration/test_playable_ux_p0.gd" "playable_ux_p0.log" @("TEST-UX-HUD-001", "TEST-UX-ATTACK-002", "TEST-UX-ENEMY-FEEDBACK-003", "TEST-UX-ROOM-GUIDE-004", "TEST-UX-BOSS-SETTLEMENT-005", "TEST-UX-PLAYTEST-BLOCKER-006")
Invoke-GodotTest "SUITE-COMBAT-PRESENTATION-P0" "res://tests/integration/test_combat_presentation_p0.gd" "combat_presentation_p0.log" @("TEST-PRESENTATION-ARENA-001", "TEST-PRESENTATION-SLASH-002", "TEST-PRESENTATION-IMPACT-003", "TEST-PRESENTATION-ENEMY-HP-004", "TEST-PRESENTATION-LAYOUT-005", "TEST-PRESENTATION-BLOCKER-006")
Invoke-GodotTest "SUITE-SESSION-P0" "res://tests/integration/test_session_p0.gd" "session_p0.log" @("TEST-SESSION-NAV-001", "TEST-SESSION-ROOM-002", "TEST-SESSION-BOSS-003", "TEST-SESSION-SETTLEMENT-004", "TEST-SESSION-BLOCKERS-005")
Invoke-GodotTest "SUITE-SAVE-CORE" "res://tests/save/test_save_core.gd" "save_core.log" @("TEST-SAVE-EMPTY-001", "TEST-SAVE-WRITE-002", "TEST-SAVE-READ-003", "TEST-SAVE-ATOMIC-004", "TEST-SAVE-CORRUPT-005", "TEST-SAVE-SESSION-006")
Invoke-GodotTest "SUITE-PERFORMANCE-P0" "res://tests/performance/test_performance_p0.gd" "performance_p0.log" @("TEST-PERF-STARTUP-001", "TEST-PERF-SESSION-002", "TEST-PERF-SAVE-003", "TEST-PERF-NODECOUNT-004", "TEST-PERF-METRICS-005")
Invoke-GodotTest "SUITE-P0-BOOTSTRAP" "res://tests/smoke_test.gd" "bootstrap.log" @("TEST-SHELL-BOOTSTRAP-006")

$Conclusion = if ($Failed.Count -eq 0 -and $Blocked.Count -eq 0) { "PASS" } elseif ($Failed.Count -gt 0) { "FAIL" } else { "BLOCKED" }
$SuiteNames = @("SUITE-PLAYABLE-SHELL-P0", "SUITE-COMBAT-CORE", "SUITE-ENEMY-ROOM", "SUITE-DUNGEON-SEED", "SUITE-PLAYABLE-UX-P0", "SUITE-COMBAT-PRESENTATION-P0", "SUITE-SESSION-P0", "SUITE-SAVE-CORE", "SUITE-PERFORMANCE-P0", "SUITE-P0-BOOTSTRAP")
$ExecutedSuites = @()
$ExecutionRecords = @()
foreach ($execution in $Executions) {
    $ExecutedSuites += [string]$execution.suite
    $ExecutionRecords += $execution
}

$Results = [ordered]@{
    test_run_id = $RunId
    task_id = $TaskId
    spec_set_version = "6.0"
    suites_requested = $SuiteNames
    suites_executed = $ExecutedSuites
    tests_total = $Passed.Count + $Failed.Count + $Blocked.Count + $Skipped.Count + $NotRun.Count
    passed = $Passed.Count
    failed = $Failed.Count
    blocked = $Blocked.Count
    skipped = $Skipped.Count
    not_run = $NotRun.Count
    report_path = "test_reports/2026-07-15/$TaskId/test_report.md"
    conclusion = $Conclusion
    executions = $ExecutionRecords
    passed_ids = @($Passed)
    failed_ids = @($Failed)
    blocked_ids = @($Blocked)
    skipped_ids = @($Skipped)
    not_run_ids = @($NotRun)
}
$Results | ConvertTo-Json -Depth 8 | Set-Content -Encoding UTF8 -Path (Join-Path $ReportRoot "results.json")

$Report = @"
# P0 Playable Shell Test Report

test_run_id: $RunId
task_id: $TaskId
conclusion: $Conclusion

## Requested And Executed

$($SuiteNames | ForEach-Object { "- $_" } | Out-String)

## Passed

$($Passed | ForEach-Object { "- $_" } | Out-String)

## Failed

$($Failed | ForEach-Object { "- $_" } | Out-String)

## Blocked

$($Blocked | ForEach-Object { "- $_" } | Out-String)

## Visual Evidence

- Automated layout checks cover the 1280x720 menu, preparation room, HUD regions, arena, and compact map.
- Owner playtest defects are covered by cardinal graph edges, E-only door interaction, visible attack telegraphs, physical dodge, death cleanup, and cleared-room revisit tests.
- Human visual inspection is recorded separately after the automated run; it cannot be declared PASS by this script.

## Remaining Risks

- All visuals remain code-native P0 placeholders; no formal art asset is claimed.
- P0 Gate remains blocked until TASK-P0-PLAYTEST-002 performs the observed session and formal gate scoring.
"@
$Report | Set-Content -Encoding UTF8 -Path (Join-Path $ReportRoot "test_report.md")
Copy-Item -Force -LiteralPath (Join-Path $ReportRoot "test_report.md") -Destination (Join-Path $LatestRoot "test_report.md")
Copy-Item -Force -LiteralPath (Join-Path $ReportRoot "results.json") -Destination (Join-Path $LatestRoot "results.json")

if ($Conclusion -eq "PASS") { exit 0 }
if ($Conclusion -eq "FAIL") { exit 1 }
exit 2
