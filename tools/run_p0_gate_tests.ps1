param(
    [string]$GodotExe = "C:\Users\AdminLFG\AppData\Local\Programs\Godot\Godot_v4.7-stable_win64_console.exe"
)

$ErrorActionPreference = "Stop"
$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$TaskId = "TASK-P0-QA-001"
$RunId = "RUN-20260715-QA-$TaskId"
$ReportRoot = Join-Path (Get-Location) "test_reports\2026-07-15\$TaskId"
$LatestRoot = Join-Path (Get-Location) "test_reports\latest"
$LogRoot = Join-Path $ReportRoot "logs"
$FailuresRoot = Join-Path $ReportRoot "failures"
$ScreenshotsRoot = Join-Path $ReportRoot "screenshots"
$MetricsRoot = Join-Path $ReportRoot "metrics"

New-Item -ItemType Directory -Force -Path $LogRoot, $FailuresRoot, $ScreenshotsRoot, $MetricsRoot, $LatestRoot | Out-Null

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
function Add-Blocked([string]$id, [string]$message) {
    $Blocked.Add("$id - $message") | Out-Null
    $message | Set-Content -Encoding UTF8 -Path (Join-Path $FailuresRoot "$id-BLOCKED.txt")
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
        Add-Blocked $suite "Godot executable not found at $GodotExe"
    }
}
function Test-JsonFile([string]$path, [string]$id) {
    $logName = ($path -replace '[\\/:]', '_') + ".json_audit.log"
    $logPath = Join-Path $LogRoot $logName
    $previousErrorActionPreference = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    node -e "const fs=require('fs'); const p=process.argv[1]; JSON.parse(fs.readFileSync(p,'utf8').replace(/^\uFEFF/,'')); console.log(p + ' ok');" $path *> $logPath
    $ErrorActionPreference = $previousErrorActionPreference
    if ($LASTEXITCODE -eq 0) {
        Add-Pass $id
    } else {
        Add-Fail $id "JSON parse failed for ${path}. See $logPath"
    }
}
function Test-ReportExists([string]$taskId) {
    $reportPath = Join-Path (Get-Location) "test_reports\2026-07-15\$taskId\test_report.md"
    $resultsPath = Join-Path (Get-Location) "test_reports\2026-07-15\$taskId\results.json"
    if ((Test-Path -LiteralPath $reportPath) -and (Test-Path -LiteralPath $resultsPath)) {
        Add-Pass "TEST-P0-GATE-REPORTS-001"
    } else {
        Add-Fail "TEST-P0-GATE-REPORTS-001" "Missing report package for $taskId"
    }
}

$RequiredReports = @(
    "TASK-P0-BOOTSTRAP-001",
    "TASK-P0-DATA-001",
    "TASK-P0-PLAYER-001",
    "TASK-P0-COMBAT-001",
    "TASK-P0-ENEMY-001",
    "TASK-P0-ROOM-001",
    "TASK-P0-DUNGEON-001",
    "TASK-P0-BOSS-001",
    "TASK-P0-BUILD-001",
    "TASK-P0-VISUAL-001"
)
foreach ($required in $RequiredReports) { Test-ReportExists $required }

Test-JsonFile "production_registry.json" "TEST-P0-GATE-REGISTRY-002"
Test-JsonFile "data/registry/data_registry.json" "TEST-P0-GATE-REGISTRY-002"

Invoke-GodotTest "SUITE-VISUAL-P0" "res://tests/visual/test_visual_p0.gd" "visual_p0_regression.log" @("TEST-VISUAL-PROFILE-001", "TEST-VISUAL-PREVIEW-002", "TEST-VISUAL-VFXMANAGER-003", "TEST-VISUAL-PLACEHOLDER-004", "TEST-VISUAL-BOOTSTRAP-005")
Invoke-GodotTest "SUITE-BUILD-ECONOMY-P0" "res://tests/integration/test_build_economy_p0.gd" "build_economy_regression.log" @("TEST-BUILD-WEAPON-001", "TEST-BUILD-RELIC-002", "TEST-BUILD-PATTERN-003", "TEST-ECONOMY-SIM-004", "TEST-BUILD-LOOP-005")
Invoke-GodotTest "SUITE-BOSS-P0" "res://tests/integration/test_boss_p0.gd" "boss_p0_regression.log" @("TEST-BOSS-DATA-001", "TEST-BOSS-SCENE-002", "TEST-BOSS-PHASE-003", "TEST-BOSS-DEFEAT-SETTLEMENT-004", "TEST-BOSS-RUNTIME-ENTRY-005")
Invoke-GodotTest "SUITE-DUNGEON-SEED" "res://tests/integration/test_dungeon_seed.gd" "dungeon_seed_regression.log" @("TEST-DUNGEON-DATA-001", "TEST-DUNGEON-CONNECTIVITY-002", "TEST-DUNGEON-DETERMINISM-003", "TEST-DUNGEON-RNG-ISOLATION-004", "TEST-DUNGEON-RUNTIME-ENTRY-005")
Invoke-GodotTest "SUITE-ENEMY-ROOM" "res://tests/integration/test_combat_room.gd" "combat_room_regression.log" @("TEST-ROOM-DATA-001", "TEST-ROOM-SCENE-002", "TEST-ROOM-LOCK-003", "TEST-ROOM-SPAWN-CLEAR-004", "TEST-ROOM-COMBAT-SMOKE-005")
Invoke-GodotTest "SUITE-ENEMY-COMPONENT-P0" "res://tests/component/test_enemy_component.gd" "enemy_component_regression.log" @("TEST-ENEMY-DATA-001", "TEST-ENEMY-COMPONENT-002", "TEST-ENEMY-HURT-DEATH-004", "TEST-ENEMY-DROP-005")
Invoke-GodotTest "SUITE-ENEMY-AI-P0" "res://tests/component/test_enemy_ai.gd" "enemy_ai_regression.log" @("TEST-ENEMY-AI-003")
Invoke-GodotTest "SUITE-COMBAT-CORE" "res://tests/unit/combat/test_attack_data.gd" "combat_attack_data_regression.log" @("TEST-COMBAT-ATTACKDATA-001", "TEST-COMBAT-HITBOX-002", "TEST-COMBAT-FEEDBACK-005")
Invoke-GodotTest "SUITE-COMBAT-CORE" "res://tests/unit/combat/test_damage_calculator.gd" "combat_damage_regression.log" @("TEST-COMBAT-DAMAGE-003", "TEST-COMBAT-FEEDBACK-005")
Invoke-GodotTest "SUITE-COMBAT-CORE" "res://tests/component/test_combat_controller.gd" "combat_controller_regression.log" @("TEST-COMBAT-ATTACKDATA-001", "TEST-COMBAT-HITBOX-002", "TEST-COMBAT-HURT-DODGE-004")
Invoke-GodotTest "SUITE-DATA-STATIC" "res://tests/data/test_data_static.gd" "data_static_regression.log" @("TEST-DATA-SCHEMA-001", "TEST-DATA-ID-002", "TEST-DATA-REFERENCES-003", "TEST-DATA-PHASE-004", "TEST-DATA-REGISTRY-005")
Invoke-GodotTest "SUITE-P0-BOOTSTRAP" "res://tests/smoke_test.gd" "bootstrap_regression.log" @("TEST-P0-GATE-RUNTIME-003")

Add-Blocked "SUITE-SESSION-P0" "No full session automation exists yet for start -> room -> dungeon -> Boss -> settlement."
Add-Blocked "SUITE-SAVE-CORE" "No save system implementation or save-core test suite exists yet."
Add-Blocked "SUITE-PERFORMANCE-P0" "No soak/performance benchmark runner exists yet."
Add-Blocked "SUITE-P0-GATE" "P0 Playtest and gate scoring are not complete; automated regressions cannot substitute for Playtest."
Add-Blocked "TEST-P0-GATE-VISUAL-004" "Manual Godot visual inspection must be appended after this runner."
Add-Blocked "TEST-P0-GATE-BLOCKERS-005" "P0 Gate remains blocked until session, save, performance, visual inspection, and Playtest evidence are complete."

$Conclusion = if ($Failed.Count -eq 0 -and $Blocked.Count -eq 0) { "PASS" } elseif ($Failed.Count -gt 0) { "FAIL" } else { "BLOCKED" }

$Results = [ordered]@{
    test_run_id = $RunId
    task_id = $TaskId
    spec_set_version = "6.0"
    data_snapshot = "data/registry/data_registry.json"
    suites_requested = @("SUITE-SESSION-P0", "SUITE-SAVE-CORE", "SUITE-PERFORMANCE-P0", "SUITE-P0-GATE")
    suites_executed = @("report_package_audit", "registry_json_audit", "SUITE-VISUAL-P0", "SUITE-BUILD-ECONOMY-P0", "SUITE-BOSS-P0", "SUITE-DUNGEON-SEED", "SUITE-ENEMY-ROOM", "SUITE-ENEMY-COMPONENT-P0", "SUITE-ENEMY-AI-P0", "SUITE-COMBAT-CORE", "SUITE-DATA-STATIC", "SUITE-P0-BOOTSTRAP")
    tests_total = $Passed.Count + $Failed.Count + $Blocked.Count + $Skipped.Count + $NotRun.Count
    passed = $Passed.Count
    failed = $Failed.Count
    blocked = $Blocked.Count
    skipped = $Skipped.Count
    not_run = $NotRun.Count
    report_path = "test_reports/2026-07-15/$TaskId/test_report.md"
    conclusion = $Conclusion
    passed_ids = @($Passed)
    failed_ids = @($Failed)
    blocked_ids = @($Blocked)
    skipped_ids = @($Skipped)
    not_run_ids = @($NotRun)
    screenshot_paths = @()
    metric_paths = @()
}

$Results | ConvertTo-Json -Depth 8 | Set-Content -Encoding UTF8 -Path (Join-Path $ReportRoot "results.json")

$Report = @"
# P0 Gate QA Report

test_run_id: $RunId
task_id: $TaskId
conclusion: $Conclusion

## Requested

- SUITE-SESSION-P0
- SUITE-SAVE-CORE
- SUITE-PERFORMANCE-P0
- SUITE-P0-GATE

## Executed

- report_package_audit
- registry_json_audit
- SUITE-VISUAL-P0
- SUITE-BUILD-ECONOMY-P0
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

## Manual Visual Inspection

- Pending: Godot editor/game visual inspection will be appended after computer-control capture.

## Risks

- P0 Gate is blocked because session automation, save-core tests, performance soak, and Playtest scoring do not exist yet.
- Existing automated regressions passing does not constitute P0 gate approval.
"@

$Report | Set-Content -Encoding UTF8 -Path (Join-Path $ReportRoot "test_report.md")
Copy-Item -Force -LiteralPath (Join-Path $ReportRoot "test_report.md") -Destination (Join-Path $LatestRoot "test_report.md")
Copy-Item -Force -LiteralPath (Join-Path $ReportRoot "results.json") -Destination (Join-Path $LatestRoot "results.json")

if ($Conclusion -eq "PASS") { exit 0 }
if ($Conclusion -eq "FAIL") { exit 1 }
exit 2
