# Soft restart TB-PC My Machines worker without power button / Stop-ScheduledTask.
# Use when API says machine offline/asleep but Windows is on (bridge zombie).
# ASCII-only for Windows PowerShell 5.1.

[CmdletBinding()]
param()

$ErrorActionPreference = 'Continue'
$taskName = 'TB-Cursor-Worker'
$logDir = Join-Path $env:USERPROFILE '.cursor'
$log = Join-Path $logDir 'tb-worker.log'

function Write-RestartLog([string]$Message) {
    $line = "$(Get-Date -Format o) restart: $Message"
    Write-Host $line
    try { Add-Content -LiteralPath $log -Value $line -Encoding utf8 } catch { }
}

Write-RestartLog 'soft restart begin (kill worker processes, then Start-ScheduledTask)'

$killed = 0
try {
    $procs = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue
    foreach ($p in $procs) {
        if (-not $p.CommandLine) { continue }
        $cmd = $p.CommandLine
        $match =
            ($cmd -match 'cursor-agent' -and $cmd -match 'worker start') -or
            ($cmd -match 'worker start' -and $cmd -match 'TB-PC') -or
            ($cmd -match 'start-tb-cursor-worker\.ps1')
        if (-not $match) { continue }
        try {
            Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
            Write-RestartLog ("killed pid=$($p.ProcessId)")
            $killed++
        } catch {
            Write-RestartLog ("WARN kill pid=$($p.ProcessId): $($_.Exception.Message)")
        }
    }
} catch {
    Write-RestartLog ("WARN scan: $($_.Exception.Message)")
}

Write-RestartLog ("killed_count=$killed")
Start-Sleep -Seconds 3

$task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
if (-not $task) {
    Write-RestartLog "FATAL missing task $taskName - run install-tb-cursor-worker.ps1"
    exit 1
}

Start-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
Start-Sleep -Seconds 8
$info = Get-ScheduledTaskInfo -TaskName $taskName -ErrorAction SilentlyContinue
$after = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
Write-RestartLog ("done state=$($after.State) LastTaskResult=$($info.LastTaskResult) LastRun=$($info.LastRunTime)")
Write-RestartLog 'Check cursor.com/agents -> TB-PC and %USERPROFILE%\.cursor\tb-worker-agent-out.log'
exit 0
