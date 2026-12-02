# Watchdog for TB-PC My Machines worker.
# Canon: tools/scripts/watch-tb-cursor-worker.ps1 (CFG_Development).
# Durable copy used by scheduled task: %LOCALAPPDATA%\TB-autostart\watch-tb-cursor-worker.ps1
# (install-tb-cursor-worker.ps1 syncs this file). ASCII-only for Windows PowerShell 5.1.
#
# Detects two failure modes:
# 1) process missing -> Start-ScheduledTask
# 2) process alive but bridge zombie (api "machine offline/asleep") -> soft-kill + start
# Never Stop-ScheduledTask: start script blocks on --wait and Stop can hang.

$ErrorActionPreference = 'Continue'

$logDir = Join-Path $env:USERPROFILE '.cursor'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$log = Join-Path $logDir 'tb-worker-watchdog.log'
$agentOut = Join-Path $logDir 'tb-worker-agent-out.log'
$cooldownFile = Join-Path $logDir 'tb-worker-watchdog-restart.stamp'
$taskName = 'TB-Cursor-Worker'
$bridgeRetryThreshold = 3
$restartCooldownMinutes = 12

function Write-WatchLog([string]$Message) {
    "$(Get-Date -Format o) $Message" | Add-Content -LiteralPath $log -Encoding utf8
}

function Test-RestartCooldown {
    if (-not (Test-Path -LiteralPath $cooldownFile)) { return $false }
    try {
        $stamp = Get-Item -LiteralPath $cooldownFile
        $ageMin = ((Get-Date) - $stamp.LastWriteTime).TotalMinutes
        return ($ageMin -lt $restartCooldownMinutes)
    } catch {
        return $false
    }
}

function Set-RestartCooldown {
    Set-Content -LiteralPath $cooldownFile -Value (Get-Date -Format o) -Encoding utf8
}

function Get-AgentOutText {
    if (-not (Test-Path -LiteralPath $agentOut)) { return '' }
    $fs = $null
    try {
        # cmd redirection keeps the file open; share ReadWrite so watchdog can sniff.
        $fs = [IO.File]::Open($agentOut, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
        $len = [int]$fs.Length
        if ($len -le 0) { return '' }
        # Cap read size for huge logs (last ~512 KiB is enough for health).
        $max = 512KB
        if ($len -gt $max) {
            [void]$fs.Seek($len - $max, [IO.SeekOrigin]::Begin)
            $len = $max
        }
        $raw = New-Object byte[] $len
        $read = $fs.Read($raw, 0, $len)
        if ($read -le 0) { return '' }
        if ($read -ge 2 -and $raw[1] -eq 0) {
            return [Text.Encoding]::Unicode.GetString($raw, 0, $read)
        }
        return [Text.Encoding]::UTF8.GetString($raw, 0, $read)
    } catch {
        Write-WatchLog ("WARN read agent-out: " + $_.Exception.Message)
        return ''
    } finally {
        if ($fs) { $fs.Dispose() }
    }
}

function Get-BridgeHealth {
    # Returns hashtable: Ok (bool), Reason (string)
    $text = Get-AgentOutText
    if (-not $text) {
        return @{ Ok = $true; Reason = 'no-agent-out-yet' }
    }
    $lines = $text -split "`r?`n" | Where-Object { $_.Trim().Length -gt 0 }
    if ($lines.Count -eq 0) {
        return @{ Ok = $true; Reason = 'empty-agent-out' }
    }
    $tail = @($lines | Select-Object -Last 120)

    $authInvalid = $false
    $lastRetry = -1
    $lastBridgeIdx = -1
    $lastFrameIdx = -1
    $lastStartedIdx = -1
    for ($i = 0; $i -lt $tail.Count; $i++) {
        $line = $tail[$i]
        if ($line -match 'authentication is invalid') { $authInvalid = $true }
        if ($line -match 'Received frame') { $lastFrameIdx = $i }
        if ($line -match 'Private worker started') { $lastStartedIdx = $i }
        if ($line -match 'Starting bridge connection attempt') {
            $lastBridgeIdx = $i
            if ($line -match 'retryCount:\s*(\d+)') {
                $lastRetry = [int]$Matches[1]
            }
        }
    }

    if ($authInvalid) {
        return @{ Ok = $false; Reason = 'auth-invalid' }
    }

    $frameHits = @($tail | Where-Object { $_ -match 'Received frame' }).Count
    $closedHits = @($tail | Where-Object {
            $_ -match 'Iterator was closed' -or
            $_ -match 'state:\s*"closed"' -or
            $_ -match 'Session state after connect.*closed'
        }).Count
    $proxyDown = @($tail | Where-Object {
            $_ -match 'Failed to reach the Cursor API' -or
            $_ -match 'proxy \(http://.*\) is reachable'
        }).Count

    # Proxy/API unreachable: agent exits in ~1s; start script should preflight-wait instead.
    if ($proxyDown -gt 0 -and $frameHits -eq 0 -and $lastStartedIdx -lt 0) {
        return @{ Ok = $false; Reason = 'proxy-unreachable' }
    }

    # Bridge retry storm with no frames/start after the last attempt => zombie.
    if ($lastBridgeIdx -ge 0 -and $lastRetry -ge $bridgeRetryThreshold) {
        $progressAfter = ($lastFrameIdx -gt $lastBridgeIdx) -or ($lastStartedIdx -gt $lastBridgeIdx)
        if (-not $progressAfter) {
            return @{
                Ok     = $false
                Reason = ("bridge-zombie retryCount={0}" -f $lastRetry)
            }
        }
    }

    # Tail dominated by closed/iterator failures and no recent frames.
    if ($closedHits -ge 8 -and $frameHits -eq 0 -and $lastRetry -ge 1) {
        return @{
            Ok     = $false
            Reason = ("bridge-closed-storm closed={0} retry={1}" -f $closedHits, $lastRetry)
        }
    }

    return @{ Ok = $true; Reason = ("ok retry={0} frames_tail={1}" -f $lastRetry, $frameHits) }
}

function Stop-WorkerProcessesSoft {
    # Kill only cursor-agent worker for TB-PC. Do not Stop-ScheduledTask.
    $killed = 0
    try {
        $procs = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue
        foreach ($p in $procs) {
            if (-not $p.CommandLine) { continue }
            $cmd = $p.CommandLine
            $isWorker =
                ($cmd -match 'cursor-agent' -and $cmd -match 'worker start') -or
                ($cmd -match 'worker start' -and $cmd -match 'TB-PC') -or
                ($cmd -match 'start-tb-cursor-worker\.ps1')
            if (-not $isWorker) { continue }
            try {
                Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
                Write-WatchLog ("soft-kill pid=$($p.ProcessId)")
                $killed++
            } catch {
                Write-WatchLog ("WARN kill pid=$($p.ProcessId): " + $_.Exception.Message)
            }
        }
    } catch {
        Write-WatchLog ("WARN process kill scan: " + $_.Exception.Message)
    }
    return $killed
}

function Start-WorkerTask {
    $task = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if (-not $task) {
        Write-WatchLog "FATAL missing scheduled task $taskName"
        return $false
    }
    # Task RestartCount also recovers after process exit; Start is idempotent when already Running.
    Start-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 5
    $after = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    Write-WatchLog ("after start task state=$($after.State)")
    return $true
}

# --- main ---
$nodeOk = $false
$launcherOk = $false
try {
    $procs = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue
    foreach ($p in $procs) {
        if (-not $p.CommandLine) { continue }
        $cmd = $p.CommandLine
        if ($cmd -match 'start-tb-cursor-worker\.ps1') {
            $launcherOk = $true
            Write-WatchLog ("ok launcher running pid=$($p.ProcessId)")
        }
        if (
            ($cmd -match 'cursor-agent' -and $cmd -match 'worker start' -and $cmd -match 'TB-PC') -or
            ($cmd -match 'worker start' -and $cmd -match '--name TB-PC') -or
            ($cmd -match 'worker start' -and $cmd -match "--name `"?TB-PC")
        ) {
            $nodeOk = $true
            Write-WatchLog ("ok worker running pid=$($p.ProcessId)")
        }
    }
} catch {
    Write-WatchLog ("WARN process scan: " + $_.Exception.Message)
}

if (-not ($nodeOk -or $launcherOk)) {
    # Distinguish proxy-down thrash (start exits in ~1s) from true absence.
    $tailHealth = Get-BridgeHealth
    if ($tailHealth.Reason -eq 'proxy-unreachable') {
        Write-WatchLog "worker missing after proxy-unreachable - starting $taskName (start script will preflight-wait)"
    } else {
        Write-WatchLog "worker missing - starting $taskName"
    }
    [void](Start-WorkerTask)
    exit 0
}

# Process present: check bridge health from agent-out (zombie offline while PID alive).
$health = Get-BridgeHealth
Write-WatchLog ("bridge-health $($health.Reason)")
if ($health.Ok) {
    exit 0
}

if (Test-RestartCooldown) {
    Write-WatchLog ("bridge bad ($($health.Reason)) but cooldown active - skip restart")
    exit 0
}

Write-WatchLog ("bridge zombie detected ($($health.Reason)) - soft restart")
Set-RestartCooldown
$killed = Stop-WorkerProcessesSoft
Write-WatchLog ("soft-killed count=$killed")
Start-Sleep -Seconds 3
[void](Start-WorkerTask)
exit 0
