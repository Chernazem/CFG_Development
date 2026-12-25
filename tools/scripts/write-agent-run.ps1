# Write a short TB-PC agent result file. PM reads this instead of waking a long chat.
# Docs: docs/setup/chat-sessions.md

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Key,
    [Parameter(Mandatory = $true)][string]$Summary,
    [string]$AgentUrl = '',
    [string]$Mr = '',
    [string]$Sha = '',
    [string]$NextStep = '',
    [string]$WorkspaceRoot = ''
)

$ErrorActionPreference = 'Stop'
if ($Key -notmatch '^DEV-\d+$') { throw "Key must look like DEV-12345" }
if (-not $WorkspaceRoot) {
    $WorkspaceRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}

$dir = Join-Path $WorkspaceRoot (Join-Path $Key 'runs')
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$path = Join-Path $dir "$stamp.md"
$latest = Join-Path $dir 'latest.md'
$body = @"
# $Key — итог запуска

Время: $(Get-Date -Format 'yyyy-MM-dd HH:mm') (локальное)
Агент: $AgentUrl
MR: $Mr
SHA: $Sha

## Итог
$Summary

## Следующий шаг
$NextStep
"@
$utf8 = New-Object System.Text.UTF8Encoding $false
[System.IO.File]::WriteAllText($path, $body, $utf8)
[System.IO.File]::WriteAllText($latest, $body, $utf8)
$lockPath = Join-Path $dir 'active-agent.json'
if (Test-Path -LiteralPath $lockPath) {
    Remove-Item -LiteralPath $lockPath -Force
}
Write-Output $path
