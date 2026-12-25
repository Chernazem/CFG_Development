# Snapshot open GitLab MRs for DEV keys: SHA, pipeline, Jenkins, QG, conflicts.
# Exit 0: no red rows. Exit 2: at least one red MR. Exit 1: transport/credentials.
# Docs: docs/setup/mr-status-snapshot.md

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Keys,
    [string]$Repos = 'conf-main,extensions,api-swagger',
    [string]$OutFile = '',
    [string]$JsonFile = ''
)

$ErrorActionPreference = 'Stop'
foreach ($n in 'HTTP_PROXY', 'HTTPS_PROXY', 'ALL_PROXY', 'http_proxy', 'https_proxy', 'all_proxy') {
    Remove-Item "Env:$n" -ErrorAction SilentlyContinue
}
$env:NO_PROXY = 'localhost,127.0.0.1,.centrofinans.ru,centrofinans.ru,jenkins.centrofinans.ru,gitlab.centrofinans.ru'

$script = Join-Path $PSScriptRoot 'snapshot-project-mrs.js'
$args = @($script, '--keys', $Keys, '--repos', $Repos)
if ($OutFile) { $args += @('--out', $OutFile) }
if ($JsonFile) { $args += @('--json', $JsonFile) }
& node @args
exit $LASTEXITCODE
