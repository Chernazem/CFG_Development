# Poll one Jenkins MR job until a terminal result. Does not call the model.
# Sentinel: JENKINS_WATCH_DONE / JENKINS_WATCH_TICK / JENKINS_WATCH_ERROR
# Docs: docs/setup/mr-status-snapshot.md

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Iid,
    [string]$RepoId = 'conf-main',
    [switch]$Once,
    [int]$IntervalMinutes = 30,
    [string]$LogDir = ''
)

$ErrorActionPreference = 'Stop'
foreach ($n in 'HTTP_PROXY', 'HTTPS_PROXY', 'ALL_PROXY', 'http_proxy', 'https_proxy', 'all_proxy') {
    Remove-Item "Env:$n" -ErrorAction SilentlyContinue
}
$env:NO_PROXY = 'localhost,127.0.0.1,.centrofinans.ru,centrofinans.ru,jenkins.centrofinans.ru,gitlab.centrofinans.ru'

$script = Join-Path $PSScriptRoot 'watch-jenkins-mr.js'
$args = @($script, '--iid', $Iid, '--repo', $RepoId, '--interval-min', "$IntervalMinutes")
if ($Once) { $args += '--once' }
if ($LogDir) { $args += @('--log-dir', $LogDir) }
& node @args
exit $LASTEXITCODE
