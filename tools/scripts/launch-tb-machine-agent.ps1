# Launch a Cloud Agent that executes tools on the TB My Machines worker.
# Requires: personal CURSOR_API_KEY in %USERPROFILE%\.cursor\tb-worker.env
# Docs: docs/setup/cursor-my-machines-worker.md
# Cyrillic prompts go through a UTF-8 JSON file + curl.exe (not Invoke-RestMethod).
#
# Default: env.machine only, no repos[]. Worker cwd is the whole TB workspace
# (conf-main, extensions, api-swagger). RepoId/StartingRef go into the prompt.
# -BindRepo sends one GitLab URL (Cursor matches that remote; dashboard primary is 1c/TB).

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Name,
    [Parameter(Mandatory = $true)][string]$RepoId,
    [Parameter(Mandatory = $true)][string]$StartingRef,
    [string]$Prompt = '',
    [string]$PromptPath = '',
    [string]$WorkspaceRoot = '',
    [string]$Model = 'default',
    [switch]$WorkOnCurrentBranch,
    [switch]$BindRepo,
    [switch]$ForceNewAgent
)

$ErrorActionPreference = 'Stop'

foreach ($n in 'HTTP_PROXY', 'HTTPS_PROXY', 'ALL_PROXY', 'http_proxy', 'https_proxy', 'all_proxy') {
    Remove-Item "Env:$n" -ErrorAction SilentlyContinue
}

if (-not $Prompt -and -not $PromptPath) {
    throw 'Pass -Prompt or -PromptPath'
}
if ($PromptPath) {
    $Prompt = [System.IO.File]::ReadAllText((Resolve-Path -LiteralPath $PromptPath), [System.Text.Encoding]::UTF8)
}
if ([string]::IsNullOrWhiteSpace($Prompt)) {
    throw 'Ready prompt is empty. PM must write DEV-XXXXXX/prompts/<role>.md before launch.'
}

if (-not $WorkspaceRoot) {
    $WorkspaceRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}

$envFile = Join-Path $env:USERPROFILE '.cursor\tb-worker.env'
if (-not (Test-Path -LiteralPath $envFile)) {
    throw "Missing $envFile"
}
Get-Content -LiteralPath $envFile | ForEach-Object {
    $line = $_.Trim()
    if ($line -eq '' -or $line.StartsWith('#')) { return }
    $eq = $line.IndexOf('=')
    if ($eq -lt 1) { return }
    Set-Item -Path ("Env:" + $line.Substring(0, $eq).Trim()) -Value $line.Substring($eq + 1).Trim().Trim('"')
}
if (-not $env:CURSOR_API_KEY) { throw 'CURSOR_API_KEY is empty' }

$workerName = if ($env:TB_WORKER_NAME) { $env:TB_WORKER_NAME } else { 'TB-PC' }
$manifest = [System.IO.File]::ReadAllText((Join-Path $WorkspaceRoot 'repos\manifest.yaml'), [System.Text.Encoding]::UTF8)
if ($manifest -notmatch ("(?ms)- id: " + [regex]::Escape($RepoId) + ".*?path: (\S+).*?remote: (\S+)")) {
    throw "Repo '$RepoId' not found in repos/manifest.yaml"
}
$repoPath = $Matches[1].Trim('"')
$remote = $Matches[2].Trim('"').TrimEnd('/')
if ($remote.ToLower().EndsWith('.git')) {
    $remote = $remote.Substring(0, $remote.Length - 4)
}

$devKey = $null
if ($StartingRef -match 'DEV-\d+') { $devKey = $Matches[0] }
elseif ($Name -match 'DEV-\d+') { $devKey = $Matches[0] }
elseif ($PromptPath -match 'DEV-\d+') { $devKey = $Matches[0] }

if ($devKey -and -not $PromptPath) {
    throw "DEV launch requires -PromptPath with a ready task file. Missing branch is OK: the TB-PC developer creates it."
}

if ($devKey) {
    $runDir = Join-Path $WorkspaceRoot (Join-Path $devKey 'runs')
    $lockPath = Join-Path $runDir 'active-agent.json'
    if ((Test-Path -LiteralPath $lockPath) -and -not $ForceNewAgent) {
        $lock = Get-Content -LiteralPath $lockPath -Raw -Encoding UTF8
        throw "Active agent lock exists for $devKey. Read $lockPath and do not start a second agent unless the previous one is dead. Lock: $lock"
    }
}

$resultHint = if ($devKey) {
    "Write the run result to $devKey/runs/latest.md via tools/scripts/write-agent-run.ps1. Do not wake the PM chat with a follow-up."
} else {
    "Write the run result to a task file. Do not wake the PM chat with a follow-up."
}

$prefix = @(
    "Worker: $workerName. Workspace: entire TB catalog (multi-repo), not one git.",
    "Target repo: $RepoId ($repoPath).",
    "Remote: $remote.",
    "Branch / startingRef: $StartingRef.",
    "If the task branch does not exist yet, the TB-PC developer creates it. PM does not create product branches.",
    "Edit only this repository unless the task is marked cross-repo.",
    "Do not call move_agent_to_root / move_agent_to_cloned_root.",
    "Keep one live agent per MR.",
    "Write heavy logs to files under the DEV key. Chat gets SHA, build number, failed tests, and path.",
    "Re-push and re-review only after a new SHA.",
    $resultHint,
    ""
) -join [Environment]::NewLine

$body = [ordered]@{
    name   = $Name
    prompt = [ordered]@{ text = ($prefix + $Prompt) }
    env    = [ordered]@{ type = 'machine'; name = $workerName }
}
if ($Model) {
    $body.model = [ordered]@{ id = $Model }
}
if ($BindRepo) {
    $body.repos = @([ordered]@{ url = $remote; startingRef = $StartingRef })
    if ($WorkOnCurrentBranch) {
        $body.workOnCurrentBranch = $true
    }
} elseif ($WorkOnCurrentBranch) {
    throw '-WorkOnCurrentBranch requires -BindRepo'
}

$payloadPath = Join-Path $env:TEMP ('tb-agent-' + [guid]::NewGuid().ToString() + '.json')
$utf8NoBom = New-Object System.Text.UTF8Encoding $false
[System.IO.File]::WriteAllText($payloadPath, ($body | ConvertTo-Json -Depth 8), $utf8NoBom)

$curlArgs = @(
    '-sS', '-X', 'POST', 'https://api.cursor.com/v1/agents',
    '-u', ($env:CURSOR_API_KEY + ':'),
    '-H', 'Content-Type: application/json; charset=utf-8',
    '--data-binary', "@$payloadPath"
)
$proxyUrl = $env:HTTPS_PROXY
if (-not $proxyUrl) { $proxyUrl = $env:HTTP_PROXY }
if (-not $proxyUrl) { $proxyUrl = $env:ALL_PROXY }
if ($proxyUrl) {
    $curlArgs = @('-x', $proxyUrl) + $curlArgs
}

try {
    $out = & curl.exe @curlArgs
    if ($LASTEXITCODE -ne 0) { throw "curl exit $LASTEXITCODE : $out" }
    if ($devKey) {
        $runDir = Join-Path $WorkspaceRoot (Join-Path $devKey 'runs')
        New-Item -ItemType Directory -Force -Path $runDir | Out-Null
        $lockPath = Join-Path $runDir 'active-agent.json'
        $agentUrl = ''
        try {
            $parsed = $out | ConvertFrom-Json
            if ($parsed.id) { $agentUrl = "https://cursor.com/agents/$($parsed.id)" }
            elseif ($parsed.agent -and $parsed.agent.id) { $agentUrl = "https://cursor.com/agents/$($parsed.agent.id)" }
        } catch {
            $agentUrl = ''
        }
        $lock = [ordered]@{
            key = $devKey
            name = $Name
            startedAt = (Get-Date).ToString('o')
            agentUrl = $agentUrl
            repoId = $RepoId
            startingRef = $StartingRef
        }
        $utf8NoBomLock = New-Object System.Text.UTF8Encoding $false
        [System.IO.File]::WriteAllText($lockPath, ($lock | ConvertTo-Json -Depth 4), $utf8NoBomLock)
    }
    $out
} finally {
    Remove-Item -LiteralPath $payloadPath -ErrorAction SilentlyContinue
}
