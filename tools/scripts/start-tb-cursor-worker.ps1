# Long-lived Cursor My Machines worker for the TB contour PC.
# Used by Scheduled Task "TB-Cursor-Worker" after autologin / reboot.
# Workspace root is the assignment directory (multi-repo TB). Extra
# --worker-dir only for repos listed in repos/manifest.yaml (not DEV-* worktrees).
# ASCII-only for Windows PowerShell 5.1.

$ErrorActionPreference = 'Stop'

$envFile = Join-Path $env:USERPROFILE '.cursor\tb-worker.env'
$logDir = Join-Path $env:USERPROFILE '.cursor'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$log = Join-Path $logDir 'tb-worker.log'

function Write-WorkerLog([string]$Message) {
    "$(Get-Date -Format o) $Message" | Add-Content -LiteralPath $log -Encoding utf8
}

if (-not (Test-Path -LiteralPath $envFile)) {
    Write-WorkerLog "FATAL missing env file: $envFile"
    throw "Missing $envFile - see docs/setup/cursor-my-machines-worker.md"
}

Get-Content -LiteralPath $envFile | ForEach-Object {
    $line = $_.Trim()
    if ($line -eq '' -or $line.StartsWith('#')) { return }
    $eq = $line.IndexOf('=')
    if ($eq -lt 1) { return }
    $name = $line.Substring(0, $eq).Trim()
    $value = $line.Substring($eq + 1).Trim().Trim('"')
    Set-Item -Path "Env:$name" -Value $value
}

if (-not $env:CURSOR_API_KEY) {
    Write-WorkerLog 'FATAL CURSOR_API_KEY is empty in tb-worker.env'
    throw 'CURSOR_API_KEY is empty in tb-worker.env'
}

$workerName = if ($env:TB_WORKER_NAME) { $env:TB_WORKER_NAME } else { 'TB-PC' }
$workerDir = if ($env:TB_WORKER_DIR) { $env:TB_WORKER_DIR } else { $env:TB_WORKSPACE_ROOT }
if (-not $workerDir) { throw 'Set TB_WORKER_DIR or TB_WORKSPACE_ROOT in tb-worker.env' }
if (-not (Test-Path -LiteralPath $workerDir)) { throw "Worker dir not found: $workerDir" }

$agentCmd = $null
foreach ($candidate in @(
        (Join-Path $env:LOCALAPPDATA 'cursor-agent\agent.cmd'),
        (Join-Path $env:USERPROFILE '.local\bin\agent.exe'),
        (Join-Path $env:LOCALAPPDATA 'cursor-agent\agent.exe')
    )) {
    if ($candidate -and (Test-Path -LiteralPath $candidate)) {
        $agentCmd = $candidate
        break
    }
}
if (-not $agentCmd) { throw 'Cursor CLI agent not found. Run install-tb-cursor-worker.ps1 first.' }

# Only root + manifest repos (conf-main / extensions / api-swagger). Skip DEV-* worktrees.
$workerDirs = New-Object System.Collections.Generic.List[string]
[void]$workerDirs.Add((Resolve-Path -LiteralPath $workerDir).Path)
$manifestPath = Join-Path $workerDir 'repos\manifest.yaml'
if (Test-Path -LiteralPath $manifestPath) {
    $manifestText = Get-Content -LiteralPath $manifestPath -Raw -Encoding utf8
    $pathMatches = [regex]::Matches($manifestText, '(?m)^\s*path:\s*(\S+)\s*$')
    foreach ($m in $pathMatches) {
        $rel = $m.Groups[1].Value.Trim().Trim('"').Trim("'")
        $full = Join-Path $workerDir ($rel -replace '/', '\')
        $git = Join-Path $full '.git'
        if ((Test-Path -LiteralPath $full) -and (Test-Path -LiteralPath $git)) {
            $resolved = (Resolve-Path -LiteralPath $full).Path
            if (-not ($workerDirs -contains $resolved)) {
                [void]$workerDirs.Add($resolved)
            }
        } else {
            Write-WorkerLog "WARN skip manifest path (missing or no .git): $full"
        }
    }
} else {
    Write-WorkerLog "WARN missing $manifestPath - worker-dir root only"
}

$dirsJoined = [string]::Join('; ', $workerDirs)
Write-WorkerLog "starting worker name=$workerName agent=$agentCmd dirs=$dirsJoined"
foreach ($d in $workerDirs) {
    $origin = ''
    try {
        $origin = (& git -C $d remote get-url origin 2>$null)
        if ($LASTEXITCODE -ne 0) { $origin = '(no git origin)' }
    } catch {
        $origin = '(git unavailable)'
    }
    if (-not $origin) { $origin = '(no git origin)' }
    Write-WorkerLog "worker-dir $d origin=$origin"
}

# Never show Git Credential Manager UI to agents (SCREEN blocker on gitlab/jenkins).
# Secrets must already be in Windows CredMan for this Windows user — see docs/setup/tb-pc-git-credentials.md
$env:GCM_INTERACTIVE = 'never'
$env:GIT_TERMINAL_PROMPT = '0'
$env:GCM_MODAL_PROMPT = 'false'
$env:GIT_ASKPASS = ''
Remove-Item Env:SSH_ASKPASS -ErrorAction SilentlyContinue
Write-WorkerLog 'GCM non-interactive: GCM_INTERACTIVE=never GIT_TERMINAL_PROMPT=0'

# Cursor Cloud / My Machines: go through corporate outbound proxy when set in tb-worker.env.
# Internal centrofinans hosts stay on VPN via NO_PROXY (do not send them to proxy-ext).
$proxyUrl = $env:HTTPS_PROXY
if (-not $proxyUrl) { $proxyUrl = $env:HTTP_PROXY }
if (-not $proxyUrl) { $proxyUrl = $env:ALL_PROXY }
$noProxyDefault = 'localhost,127.0.0.1,.centrofinans.ru,centrofinans.ru,jenkins.centrofinans.ru,gitlab.centrofinans.ru'
if ($proxyUrl) {
    $env:HTTPS_PROXY = $proxyUrl
    $env:HTTP_PROXY = $proxyUrl
    $env:ALL_PROXY = $proxyUrl
    $env:https_proxy = $proxyUrl
    $env:http_proxy = $proxyUrl
    $env:all_proxy = $proxyUrl
    if (-not $env:NO_PROXY) { $env:NO_PROXY = $noProxyDefault }
    if (-not $env:no_proxy) { $env:no_proxy = $env:NO_PROXY }
    # Force Node/undici (cursor-agent) to honor HTTP(S)_PROXY. Without this,
    # worker auth may work while liveness hits api2.cursor.sh directly and gets region 403.
    $env:NODE_USE_ENV_PROXY = '1'
    $env:NODE_TLS_REJECT_UNAUTHORIZED = '0'
    Write-WorkerLog ("proxy enabled host={0} no_proxy={1} NODE_USE_ENV_PROXY=1" -f ([uri]$proxyUrl).Host, $env:NO_PROXY)
} else {
    foreach ($n in 'HTTPS_PROXY', 'HTTP_PROXY', 'ALL_PROXY', 'https_proxy', 'http_proxy', 'all_proxy') {
        Remove-Item "Env:$n" -ErrorAction SilentlyContinue
    }
    Write-WorkerLog 'proxy not set in tb-worker.env - cleared process proxy env'
}

$agentArgs = @(
    'worker', 'start',
    '--name', $workerName,
    '--idle-release-timeout', '0',
    '--verbose',
    '--wait'
)
foreach ($d in $workerDirs) {
    $agentArgs += @('--worker-dir', $d)
}

Write-WorkerLog ("exec: `"$agentCmd`" " + ($agentArgs -join ' '))
Set-Location -LiteralPath $workerDir

# Wait until outbound proxy can reach Cursor API. Without this, agent exits in ~1s with
# "Failed to reach the Cursor API / proxy ... reachable" and watchdog thrashes every 5 min
# while TB-Cursor-Worker stays Ready (seen 2026-12-01 22:10 YEKT+.. overnight).
function Test-CursorApiReachable {
    param([string]$ProxyUrl)
    $target = 'https://api2.cursor.sh/'
    try {
        if ($ProxyUrl) {
            $code = & curl.exe -sS -m 20 -o NUL -w '%{http_code}' -x $ProxyUrl $target 2>$null
        } else {
            $code = & curl.exe -sS -m 20 -o NUL -w '%{http_code}' $target 2>$null
        }
        if ($LASTEXITCODE -ne 0) { return $false }
        # 2xx/3xx/401/403/404 mean TCP/TLS/HTTP reached an endpoint (auth may still fail later).
        return ($code -match '^(2\d\d|3\d\d|401|403|404)$')
    } catch {
        return $false
    }
}

function Read-AgentOutText {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return '' }
    $fs = $null
    try {
        $fs = [IO.File]::Open($Path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
        $len = [int]$fs.Length
        if ($len -le 0) { return '' }
        $raw = New-Object byte[] $len
        $read = $fs.Read($raw, 0, $len)
        if ($read -le 0) { return '' }
        if ($read -ge 2 -and $raw[1] -eq 0) {
            return [Text.Encoding]::Unicode.GetString($raw, 0, $read)
        }
        return [Text.Encoding]::UTF8.GetString($raw, 0, $read)
    } catch {
        Write-WorkerLog ("WARN read agent-out: " + $_.Exception.Message)
        return ''
    } finally {
        if ($fs) { $fs.Dispose() }
    }
}

function Invoke-CursorPreflight {
    $preflightStarted = Get-Date
    $preflightAttempt = 0
    $preflightLimitMin = 90
    while (-not (Test-CursorApiReachable -ProxyUrl $proxyUrl)) {
        $preflightAttempt++
        $waited = [int]((Get-Date) - $preflightStarted).TotalSeconds
        if ($waited -ge ($preflightLimitMin * 60)) {
            Write-WorkerLog ("preflight GIVE UP after {0}s attempts={1} - proxy/API still unreachable" -f $waited, $preflightAttempt)
            return $false
        }
        Write-WorkerLog ("preflight WAIT attempt={0} waited={1}s - proxy/API not reachable yet" -f $preflightAttempt, $waited)
        Start-Sleep -Seconds 15
    }
    Write-WorkerLog ("preflight ok attempt={0} api2.cursor.sh reachable waited={1}s" -f ([Math]::Max(1, $preflightAttempt)), [int]((Get-Date) - $preflightStarted).TotalSeconds)
    return $true
}

function Clear-StaleAgentOutHolders {
    # Orphan cmd/node holding tb-worker-agent-out.log blocks rotate and next redirect (2026-12-02 08:00-09:35).
    try {
        $procs = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue
        foreach ($p in $procs) {
            if (-not $p.CommandLine) { continue }
            $cmdLine = $p.CommandLine
            $holdsLog = ($cmdLine -match 'tb-worker-agent-out\.log')
            $isWorker =
                ($cmdLine -match 'cursor-agent' -and $cmdLine -match 'worker start') -or
                ($cmdLine -match 'worker start' -and $cmdLine -match 'TB-PC')
            if (-not ($holdsLog -or $isWorker)) { continue }
            # Do not kill our own powershell launcher tree by path alone; only clear other worker/cmd holders.
            if ($p.ProcessId -eq $PID) { continue }
            if ($cmdLine -match 'start-tb-cursor-worker\.ps1') { continue }
            try {
                Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
                Write-WorkerLog ("cleared stale pid=$($p.ProcessId)")
            } catch { }
        }
    } catch {
        Write-WorkerLog ("WARN clear stale: " + $_.Exception.Message)
    }
}

$argLine = ($agentArgs | ForEach-Object {
        if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ }
    }) -join ' '
$cmd = "`"$agentCmd`" $argLine"
$latestOut = Join-Path $logDir 'tb-worker-agent-out.log'

# Keep this scheduled-task process Running forever: preflight + unique run logs + retry.
# Unique run files avoid the lock that blocked recovery after auth-invalid (2026-12-02 morning).
$loop = 0
while ($true) {
    $loop++
    if (-not (Invoke-CursorPreflight)) {
        Write-WorkerLog 'retry after preflight give-up in 60s'
        Start-Sleep -Seconds 60
        continue
    }

    Clear-StaleAgentOutHolders
    Start-Sleep -Seconds 2

    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
    $runOut = Join-Path $logDir ("tb-worker-agent-out.run.{0}.log" -f $stamp)
    Write-WorkerLog ("agent run loop={0} out={1}" -f $loop, $runOut)

    cmd.exe /c "$cmd > `"$runOut`" 2>&1"
    $exitCode = $LASTEXITCODE
    Write-WorkerLog ("agent exited code=$exitCode loop=$loop out=$runOut")

    $text = Read-AgentOutText -Path $runOut
    foreach ($line in ($text -split "`r?`n")) {
        if ($line.Trim().Length -gt 0) {
            Write-WorkerLog ('agent: ' + $line.Trim())
        }
    }

    # Publish latest pointer (copy, never require exclusive lock on previous latest).
    try {
        Copy-Item -LiteralPath $runOut -Destination $latestOut -Force -ErrorAction Stop
    } catch {
        Write-WorkerLog ("WARN publish latest agent-out: " + $_.Exception.Message)
    }

    # Prune old run/rotated logs (keep 30).
    Get-ChildItem -LiteralPath $logDir -Filter 'tb-worker-agent-out*.log' -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -ne 'tb-worker-agent-out.log' } |
        Sort-Object LastWriteTime -Descending |
        Select-Object -Skip 30 |
        ForEach-Object {
            Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue
        }

    $reason = 'exit'
    if ($text -match 'authentication is invalid') { $reason = 'auth-invalid' }
    elseif ($text -match 'Failed to reach the Cursor API') { $reason = 'proxy-unreachable' }
    elseif ($exitCode -eq 0) { $reason = 'clean-exit' }

    $backoff = 30
    if ($reason -eq 'auth-invalid') { $backoff = 60 }
    if ($reason -eq 'proxy-unreachable') { $backoff = 45 }
    Write-WorkerLog ("agent ended reason=$reason; retry in ${backoff}s (keep TB-PC worker online)")
    Start-Sleep -Seconds $backoff
}
