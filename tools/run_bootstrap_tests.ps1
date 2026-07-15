param(
    [string]$GodotExe = "C:\Users\AdminLFG\AppData\Local\Programs\Godot\Godot_v4.7-stable_win64_console.exe"
)

$ErrorActionPreference = "Stop"
$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

$TaskId = "TASK-P0-BOOTSTRAP-001"
$RunId = "RUN-20260715-BOOTSTRAP-$TaskId"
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

function Add-Pass([string]$id) { $Passed.Add($id) | Out-Null }
function Add-Fail([string]$id, [string]$message) {
    $Failed.Add("$id - $message") | Out-Null
    $message | Set-Content -Encoding UTF8 -Path (Join-Path $FailuresRoot "$id.txt")
}

function Require-File([string]$id, [string]$path) {
    if (Test-Path -LiteralPath $path) { Add-Pass $id } else { Add-Fail $id "Missing required file: $path" }
}

$AllFiles = @(Get-ChildItem -File)
$MainSpecPath = ($AllFiles | Where-Object { $_.Name -like "*v6.0.md" -and $_.Name -ne "CURRENT.md" } | Select-Object -First 1).FullName
$DataSpecPath = ($AllFiles | Where-Object { $_.Name -like "*v2.1.md" -and $_.Name -notlike "*Prompts*" } | Select-Object -First 1).FullName
$ArtSpecPath = ($AllFiles | Where-Object { $_.Name -like "*Prompts*2.1.md" } | Select-Object -First 1).FullName
$DocFiles = @(
    (Join-Path (Get-Location) "AGENTS.md"),
    (Join-Path (Get-Location) "CURRENT.md"),
    (Join-Path (Get-Location) "TESTING.md"),
    $MainSpecPath,
    $DataSpecPath,
    $ArtSpecPath
)

$DocMissing = @($DocFiles | Where-Object { [string]::IsNullOrWhiteSpace($_) -or -not (Test-Path -LiteralPath $_) })
if ($DocMissing.Count -eq 0) {
    $Current = Get-Content -Raw -Encoding UTF8 CURRENT.md
    $MainSpec = Get-Content -Raw -Encoding UTF8 -LiteralPath $MainSpecPath
    $DataSpec = Get-Content -Raw -Encoding UTF8 -LiteralPath $DataSpecPath
    $Testing = Get-Content -Raw -Encoding UTF8 TESTING.md
    if ($Current -match "spec_set_version:\s*6\.0" -and
        $Current -match "current_task_id:\s*TASK-P0-(BOOTSTRAP|DATA)-001" -and
        $Current -match "future_content_enabled:\s*false" -and
        $MainSpec -match "spec_set_version:\s*6\.0" -and
        $DataSpec -match "spec_set_version:\s*6\.0" -and
        $Testing -match "spec_set_version:\s*6\.0") {
        Add-Pass "SUITE-DOC-CONSISTENCY"
    } else {
        Add-Fail "SUITE-DOC-CONSISTENCY" "Version, task, or phase flags are inconsistent."
    }
} else {
    Add-Fail "SUITE-DOC-CONSISTENCY" ("Missing active spec files: " + ($DocMissing -join ", "))
}

Require-File "TEST-BOOT-PROJECT-001" "project.godot"
Require-File "TEST-BOOT-MAIN-002" "content\bootstrap\Main.tscn"

$RequiredDirectories = @(
    "core\boot",
    "core\registry",
    "data\schemas",
    "gameplay",
    "presentation",
    "content",
    "tools",
    "tests",
    "tests\smoke",
    "test_reports\latest"
)
$MissingDirectories = @($RequiredDirectories | Where-Object { -not (Test-Path -LiteralPath $_ -PathType Container) })
if ($MissingDirectories.Count -eq 0) {
    Add-Pass "TEST-BOOT-PATHS-005"
} else {
    Add-Fail "TEST-BOOT-PATHS-005" ("Missing directories: " + ($MissingDirectories -join ", "))
}

try {
    $Registry = Get-Content -Raw -Encoding UTF8 production_registry.json | ConvertFrom-Json
    $BootstrapRecord = @($Registry.records | Where-Object { $_.task_id -eq $TaskId })
    if ($BootstrapRecord.Count -eq 1) {
        Add-Pass "TEST-BOOT-REGISTRY-004"
    } else {
        Add-Fail "TEST-BOOT-REGISTRY-004" "Bootstrap task record missing from production_registry.json."
    }
} catch {
    Add-Fail "TEST-BOOT-REGISTRY-004" $_.Exception.Message
}

$GodotLog = Join-Path $LogRoot "godot_smoke.log"
if (Test-Path -LiteralPath $GodotExe) {
    & $GodotExe --headless --path . --script res://tests/smoke_test.gd *> $GodotLog
    if ($LASTEXITCODE -eq 0) {
        Add-Pass "TEST-BOOT-EXIT-003"
    } else {
        Add-Fail "TEST-BOOT-EXIT-003" "Godot smoke script exited with code $LASTEXITCODE. See $GodotLog"
    }
} else {
    $Blocked.Add("TEST-BOOT-EXIT-003 - Godot executable not found at $GodotExe") | Out-Null
}

$Conclusion = if ($Failed.Count -eq 0 -and $Blocked.Count -eq 0) { "PASS" } elseif ($Failed.Count -gt 0) { "FAIL" } else { "BLOCKED" }
$Duration = 0

$Results = [ordered]@{
    test_run_id = $RunId
    task_id = $TaskId
    spec_set_version = "6.0"
    git_commit = $null
    build_id = $null
    data_snapshot = $null
    suites_requested = @("SUITE-DOC-CONSISTENCY", "SUITE-P0-BOOTSTRAP")
    suites_executed = @("SUITE-DOC-CONSISTENCY", "SUITE-P0-BOOTSTRAP")
    tests_total = $Passed.Count + $Failed.Count + $Blocked.Count + $Skipped.Count + $NotRun.Count
    passed = $Passed.Count
    failed = $Failed.Count
    blocked = $Blocked.Count
    skipped = $Skipped.Count
    duration_seconds = $Duration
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
# Bootstrap Test Report

test_run_id: $RunId
task_id: $TaskId
conclusion: $Conclusion

## Requested

- SUITE-DOC-CONSISTENCY
- SUITE-P0-BOOTSTRAP

## Executed

- SUITE-DOC-CONSISTENCY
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

## Logs

- $GodotLog

## Risks

- No final art, gameplay systems, P1, or P2 runtime content was created.
- GitHub push requires a git repository and remote access outside this test suite.
"@

$Report | Set-Content -Encoding UTF8 -Path (Join-Path $ReportRoot "test_report.md")
Copy-Item -Force -LiteralPath (Join-Path $ReportRoot "test_report.md") -Destination (Join-Path $LatestRoot "test_report.md")
Copy-Item -Force -LiteralPath (Join-Path $ReportRoot "results.json") -Destination (Join-Path $LatestRoot "results.json")

if ($Conclusion -eq "PASS") { exit 0 }
if ($Conclusion -eq "FAIL") { exit 1 }
exit 2
