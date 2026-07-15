param(
    [string]$GodotExe = "C:\Users\AdminLFG\AppData\Local\Programs\Godot\Godot_v4.7-stable_win64_console.exe"
)

$ErrorActionPreference = "Stop"
$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$TaskId = "TASK-P0-BOSS-001"
$RunId = "RUN-20260715-BOSS-$TaskId"
$ReportRoot = Join-Path (Get-Location) "test_reports\2026-07-15\$TaskId"
$LatestRoot = Join-Path (Get-Location) "test_reports\latest"
$LogRoot = Join-Path $ReportRoot "logs"
$ScreenshotsRoot = Join-Path $ReportRoot "screenshots"
$MetricsRoot = Join-Path $ReportRoot "metrics"
$FailuresRoot = Join-Path $ReportRoot "failures"

New-Item -ItemType Directory -Force -Path $LogRoot, $ScreenshotsRoot, $MetricsRoot, $FailuresRoot, $LatestRoot | Out-Null

$Passed = New-Object System.Collections.Generic.List[string]
$Failed = New-Object System.Collections.Generic.List[string]
$Blocked = New-Object System.Collections.Generic.List[string]
$Skipped = New-Object System.Collections.Generic.List[string]
$NotRun = New-Object System.Collections.Generic.List[string]

function Add-Pass([string]$id) { if (-not $Passed.Contains($id)) { $Passed.Add($id) | Out-Null } }
function Add-Fail([string]$id, [string]$message) {
    $Failed.Add("$id - $message") | Out-Null
    $message | Set-Content -Encoding UTF8 -Path (Join-Path $FailuresRoot "$id.txt")
}
function Invoke-GodotTest([string]$suite, [string]$script, [string]$logName, [string[]]$passIds) {
    $logPath = Join-Path $LogRoot $logName
    if (Test-Path -LiteralPath $GodotExe) {
        $previousErrorActionPreference = $ErrorActionPreference
        $ErrorActionPreference = "Continue"
        & $GodotExe --headless --path . --script $script *> $logPath
        $ErrorActionPreference = $previousErrorActionPreference
        if ($LASTEXITCODE -eq 0) {
            foreach ($id in $passIds) { Add-Pass $id }
        } else {
            Add-Fail $suite "Godot test $script exited with code $LASTEXITCODE. See $logPath"
        }
    } else {
        $Blocked.Add("$suite - Godot executable not found at $GodotExe") | Out-Null
    }
}

Invoke-GodotTest "SUITE-BOSS-P0" "res://tests/integration/test_boss_p0.gd" "boss_p0.log" @("TEST-BOSS-DATA-001", "TEST-BOSS-SCENE-002", "TEST-BOSS-PHASE-003", "TEST-BOSS-DEFEAT-SETTLEMENT-004", "TEST-BOSS-RUNTIME-ENTRY-005")
Invoke-GodotTest "SUITE-DUNGEON-SEED" "res://tests/integration/test_dungeon_seed.gd" "dungeon_seed_regression.log" @("TEST-DUNGEON-DATA-001", "TEST-DUNGEON-CONNECTIVITY-002", "TEST-DUNGEON-DETERMINISM-003", "TEST-DUNGEON-RNG-ISOLATION-004", "TEST-DUNGEON-RUNTIME-ENTRY-005")
Invoke-GodotTest "SUITE-ENEMY-ROOM" "res://tests/integration/test_combat_room.gd" "combat_room_regression.log" @("TEST-ROOM-DATA-001", "TEST-ROOM-SCENE-002", "TEST-ROOM-LOCK-003", "TEST-ROOM-SPAWN-CLEAR-004", "TEST-ROOM-COMBAT-SMOKE-005")
Invoke-GodotTest "SUITE-ENEMY-COMPONENT-P0" "res://tests/component/test_enemy_component.gd" "enemy_component_regression.log" @("TEST-ENEMY-DATA-001", "TEST-ENEMY-COMPONENT-002", "TEST-ENEMY-HURT-DEATH-004", "TEST-ENEMY-DROP-005")
Invoke-GodotTest "SUITE-ENEMY-AI-P0" "res://tests/component/test_enemy_ai.gd" "enemy_ai_regression.log" @("TEST-ENEMY-AI-003")
Invoke-GodotTest "SUITE-COMBAT-CORE" "res://tests/unit/combat/test_attack_data.gd" "combat_attack_data_regression.log" @("TEST-COMBAT-ATTACKDATA-001", "TEST-COMBAT-HITBOX-002", "TEST-COMBAT-FEEDBACK-005")
Invoke-GodotTest "SUITE-COMBAT-CORE" "res://tests/unit/combat/test_damage_calculator.gd" "combat_damage_regression.log" @("TEST-COMBAT-DAMAGE-003", "TEST-COMBAT-FEEDBACK-005")
Invoke-GodotTest "SUITE-COMBAT-CORE" "res://tests/component/test_combat_controller.gd" "combat_controller_regression.log" @("TEST-COMBAT-ATTACKDATA-001", "TEST-COMBAT-HITBOX-002", "TEST-COMBAT-HURT-DODGE-004")
Invoke-GodotTest "SUITE-DATA-STATIC" "res://tests/data/test_data_static.gd" "data_static_regression.log" @("TEST-DATA-SCHEMA-001", "TEST-DATA-ID-002", "TEST-DATA-REFERENCES-003", "TEST-DATA-PHASE-004", "TEST-DATA-REGISTRY-005")
Invoke-GodotTest "SUITE-P0-BOOTSTRAP" "res://tests/smoke_test.gd" "bootstrap_regression.log" @("TEST-BOSS-BOOTSTRAP-006")

$Conclusion = if ($Failed.Count -eq 0 -and $Blocked.Count -eq 0) { "PASS" } elseif ($Failed.Count -gt 0) { "FAIL" } else { "BLOCKED" }

$Results = [ordered]@{
    test_run_id = $RunId
    task_id = $TaskId
    spec_set_version = "6.0"
    git_commit = $null
    build_id = $null
    data_snapshot = "data/registry/data_registry.json"
    suites_requested = @("SUITE-BOSS-P0", "SUITE-DUNGEON-SEED", "SUITE-ENEMY-ROOM", "SUITE-ENEMY-COMPONENT-P0", "SUITE-ENEMY-AI-P0", "SUITE-COMBAT-CORE", "SUITE-DATA-STATIC", "SUITE-P0-BOOTSTRAP")
    suites_executed = @("SUITE-BOSS-P0", "SUITE-DUNGEON-SEED", "SUITE-ENEMY-ROOM", "SUITE-ENEMY-COMPONENT-P0", "SUITE-ENEMY-AI-P0", "SUITE-COMBAT-CORE", "SUITE-DATA-STATIC", "SUITE-P0-BOOTSTRAP")
    tests_total = $Passed.Count + $Failed.Count + $Blocked.Count + $Skipped.Count + $NotRun.Count
    passed = $Passed.Count
    failed = $Failed.Count
    blocked = $Blocked.Count
    skipped = $Skipped.Count
    not_run = $NotRun.Count
    duration_seconds = 0
    environment = @{
        os = [System.Environment]::OSVersion.VersionString
        godot_exe = $GodotExe
    }
    report_path = "test_reports/2026-07-15/$TaskId/test_report.md"
    conclusion = $Conclusion
    passed_ids = @($Passed)
    failed_ids = @($Failed)
    blocked_ids = @($Blocked)
    skipped_ids = @($Skipped)
    not_run_ids = @($NotRun)
}

$Results | ConvertTo-Json -Depth 8 | Set-Content -Encoding UTF8 -Path (Join-Path $ReportRoot "results.json")

$Report = @"
# P0 Boss Test Report

test_run_id: $RunId
task_id: $TaskId
conclusion: $Conclusion

## Requested

- SUITE-BOSS-P0
- SUITE-DUNGEON-SEED
- SUITE-ENEMY-ROOM
- SUITE-ENEMY-COMPONENT-P0
- SUITE-ENEMY-AI-P0
- SUITE-COMBAT-CORE
- SUITE-DATA-STATIC
- SUITE-P0-BOOTSTRAP

## Executed

- SUITE-BOSS-P0
- SUITE-DUNGEON-SEED
- SUITE-ENEMY-ROOM
- SUITE-ENEMY-COMPONENT-P0
- SUITE-ENEMY-AI-P0
- SUITE-COMBAT-CORE
- SUITE-DATA-STATIC
- SUITE-P0-BOOTSTRAP

## Passed

$($Passed | ForEach-Object { "- $_" } | Out-String)

## Failed

$($Failed | ForEach-Object { "- $_" } | Out-String)

## Blocked

$($Blocked | ForEach-Object { "- $_" } | Out-String)

## Skipped

$($Skipped | ForEach-Object { "- $_" } | Out-String)

## Not Run

$($NotRun | ForEach-Object { "- $_" } | Out-String)

## Risks

- Boss is a P0 skeleton: phase state, readable placeholder telegraph, forced defeat test path, and settlement panel only.
- Full skill AI, player-driven Boss combat, reward choice economy, save/session flow, final art, audio, and P1/P2 Bosses are not claimed.
"@

$Report | Set-Content -Encoding UTF8 -Path (Join-Path $ReportRoot "test_report.md")
Copy-Item -Force -LiteralPath (Join-Path $ReportRoot "test_report.md") -Destination (Join-Path $LatestRoot "test_report.md")
Copy-Item -Force -LiteralPath (Join-Path $ReportRoot "results.json") -Destination (Join-Path $LatestRoot "results.json")

if ($Conclusion -eq "PASS") { exit 0 }
if ($Conclusion -eq "FAIL") { exit 1 }
exit 2
