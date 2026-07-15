param(
    [string]$GodotExe = "C:\Users\AdminLFG\AppData\Local\Programs\Godot\Godot_v4.7-stable_win64_console.exe"
)

$ErrorActionPreference = "Stop"
$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$TaskId = "TASK-P0-PERFORMANCE-001"
$RunId = "RUN-20260715-PERFORMANCE-$TaskId"
$ReportRoot = Join-Path (Get-Location) "test_reports\2026-07-15\$TaskId"
$LatestRoot = Join-Path (Get-Location) "test_reports\latest"
$LogRoot = Join-Path $ReportRoot "logs"
$FailuresRoot = Join-Path $ReportRoot "failures"
$MetricsRoot = Join-Path $ReportRoot "metrics"

New-Item -ItemType Directory -Force -Path $LogRoot, $FailuresRoot, $MetricsRoot, $LatestRoot | Out-Null
Get-ChildItem -LiteralPath $FailuresRoot -Filter "*.txt" -File | Remove-Item -Force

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
        $output = & $GodotExe --headless --path . --script $script 2>&1
        $exitCode = $LASTEXITCODE
        $output | Set-Content -Encoding UTF8 -Path $logPath
        $ErrorActionPreference = $previousErrorActionPreference
        if ($exitCode -eq 0) {
            foreach ($id in $passIds) { Add-Pass $id }
        } else {
            Add-Fail $suite "Godot test $script exited with code $exitCode. See $logPath"
        }
    } else {
        $Blocked.Add("$suite - Godot executable not found at $GodotExe") | Out-Null
    }
}

Invoke-GodotTest "SUITE-PERFORMANCE-P0" "res://tests/performance/test_performance_p0.gd" "performance_p0.log" @("TEST-PERF-STARTUP-001", "TEST-PERF-SESSION-002", "TEST-PERF-SAVE-003", "TEST-PERF-NODECOUNT-004", "TEST-PERF-METRICS-005")
Invoke-GodotTest "SUITE-SAVE-CORE" "res://tests/save/test_save_core.gd" "save_core_regression.log" @("TEST-SAVE-EMPTY-001", "TEST-SAVE-WRITE-002", "TEST-SAVE-READ-003", "TEST-SAVE-ATOMIC-004", "TEST-SAVE-CORRUPT-005", "TEST-SAVE-SESSION-006")
Invoke-GodotTest "SUITE-SESSION-P0" "res://tests/integration/test_session_p0.gd" "session_p0_regression.log" @("TEST-SESSION-NAV-001", "TEST-SESSION-ROOM-002", "TEST-SESSION-BOSS-003", "TEST-SESSION-SETTLEMENT-004", "TEST-SESSION-BLOCKERS-005")
Invoke-GodotTest "SUITE-P0-BOOTSTRAP" "res://tests/smoke_test.gd" "bootstrap_regression.log" @("TEST-PERF-BOOTSTRAP-006")

$PerformanceLog = Join-Path $LogRoot "performance_p0.log"
$MetricsPath = Join-Path $MetricsRoot "performance_metrics.json"
$MetricsJson = "{}"
if (Test-Path -LiteralPath $PerformanceLog) {
    $MetricsLine = Select-String -LiteralPath $PerformanceLog -Pattern "^PERF_METRICS_JSON " | Select-Object -Last 1
    if ($null -ne $MetricsLine) {
        $MetricsJson = $MetricsLine.Line.Substring("PERF_METRICS_JSON ".Length)
        $MetricsJson | Set-Content -Encoding UTF8 -Path $MetricsPath
    } else {
        Add-Fail "TEST-PERF-METRICS-005" "Performance metrics line missing from $PerformanceLog"
    }
}

$Conclusion = if ($Failed.Count -eq 0 -and $Blocked.Count -eq 0) { "PASS" } elseif ($Failed.Count -gt 0) { "FAIL" } else { "BLOCKED" }

$Results = [ordered]@{
    test_run_id = $RunId
    task_id = $TaskId
    spec_set_version = "6.0"
    data_snapshot = "data/registry/data_registry.json"
    suites_requested = @("SUITE-PERFORMANCE-P0", "save_session_bootstrap_regression")
    suites_executed = @("SUITE-PERFORMANCE-P0", "SUITE-SAVE-CORE", "SUITE-SESSION-P0", "SUITE-P0-BOOTSTRAP")
    tests_total = $Passed.Count + $Failed.Count + $Blocked.Count + $Skipped.Count + $NotRun.Count
    passed = $Passed.Count
    failed = $Failed.Count
    blocked = $Blocked.Count
    skipped = $Skipped.Count
    not_run = $NotRun.Count
    report_path = "test_reports/2026-07-15/$TaskId/test_report.md"
    metric_paths = @("test_reports/2026-07-15/$TaskId/metrics/performance_metrics.json")
    conclusion = $Conclusion
    passed_ids = @($Passed)
    failed_ids = @($Failed)
    blocked_ids = @($Blocked)
    skipped_ids = @($Skipped)
    not_run_ids = @($NotRun)
}

$Results | ConvertTo-Json -Depth 8 | Set-Content -Encoding UTF8 -Path (Join-Path $ReportRoot "results.json")

$Report = @"
# P0 Performance Test Report

test_run_id: $RunId
task_id: $TaskId
conclusion: $Conclusion

## Requested

- SUITE-PERFORMANCE-P0
- save_session_bootstrap_regression

## Executed

- SUITE-PERFORMANCE-P0
- SUITE-SAVE-CORE
- SUITE-SESSION-P0
- SUITE-P0-BOOTSTRAP

## Metrics

Path: test_reports/2026-07-15/$TaskId/metrics/performance_metrics.json

$MetricsJson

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

- This is a P0 headless performance smoke/short soak runner, not a release-grade profiler pass.
- P0 Gate remains blocked until Playtest/gate scoring exists and passes.
"@

$Report | Set-Content -Encoding UTF8 -Path (Join-Path $ReportRoot "test_report.md")
Copy-Item -Force -LiteralPath (Join-Path $ReportRoot "test_report.md") -Destination (Join-Path $LatestRoot "test_report.md")
Copy-Item -Force -LiteralPath (Join-Path $ReportRoot "results.json") -Destination (Join-Path $LatestRoot "results.json")

if ($Conclusion -eq "PASS") { exit 0 }
if ($Conclusion -eq "FAIL") { exit 1 }
exit 2
