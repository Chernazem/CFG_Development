# Read-only checks on a committed conf-main candidate. See docs/setup/pre-push-gate.md.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$RepoRoot,
    [Parameter(Mandatory)][ValidatePattern('^[a-fA-F0-9]{40}$')][string]$CheckedHead,
    [Parameter(Mandatory)][string]$DescriptionPath,
    [string]$LspDirectory,
    [datetime]$LspStartedUtc,
    [hashtable]$ReviewedDiagnostics = @{},
    [Parameter(Mandatory)][string]$UnitReport,
    [Parameter(Mandatory)][datetime]$UnitStartedUtc,
    [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string[]]$ExpectedTests,
    [string[]]$ReviewedBackground = @(),
    [string]$TargetRef = 'origin/main'
)

$ErrorActionPreference = 'Stop'
$RepoRoot = (Resolve-Path -LiteralPath $RepoRoot).Path
function GitLines {
    $lines = & git -C $RepoRoot -c core.quotepath=false @args
    if ($LASTEXITCODE -ne 0) { throw "git failed: $args" }
    $lines
}

function OptionsBlock([string]$Text) {
    $text = $Text.Replace("`r`n", "`n")
    $block = [regex]::Match($text, '(?ms)^<!-- CI_OPTIONS_START -->\n.*?^<!-- CI_OPTIONS_END -->$')
    if (!$block.Success -or [regex]::Matches($text, 'CI_OPTIONS').Count -ne 2) {
        throw 'Expected exactly one CI options block and no extra markers in prose.'
    }
    # The checkbox state belongs to the MR. All parameter names and rows come from the template.
    $block.Value -creplace '\[[Xx]\]', '[ ]'
}

function Read-LspReports {
    if (!$LspDirectory -or !$LspStartedUtc) { throw 'LSP directory and start time required for changed BSL.' }
    $reports = @{}
    foreach ($json in (Get-ChildItem -LiteralPath $LspDirectory -File -Filter '*.json')) {
        if ($json.LastWriteTimeUtc -lt $LspStartedUtc.ToUniversalTime()) { throw "Stale LSP report: $json" }
        $data = Get-Content -LiteralPath $json.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
        $uri = [uri]$data.uri
        if (!$uri.IsFile -or $data.diagnostics -isnot [array] -or $reports.ContainsKey($uri.LocalPath)) {
            throw "Invalid or duplicate LSP report: $json"
        }
        $reports[$uri.LocalPath] = $data.diagnostics
    }
    $reports
}

# A finding may point at an unchanged signature instead of the edited method body.
function Check-Module([string]$File, [array]$Diagnostics) {
    $changed = @{}
    foreach ($hunk in (GitLines diff --no-color --unified=0 $base HEAD -- $File)) {
        if ($hunk -match '^@@ -[\d,]+ \+(\d+)(?:,(\d+))? @@') {
            $start = [int]$Matches[1]
            $length = [Math]::Max(1, [int]$Matches[2])
            for ($i = $start; $i -lt $start + $length; $i++) { $changed[$i] = $true }
        }
    }
    $names = @{}
    $methodStart = 0
    $line = 0
    foreach ($s in (Get-Content -LiteralPath (Join-Path $RepoRoot $File) -Encoding UTF8)) {
        $line++
        if ($s -match '^\s*(?:(?:Асинх|Async)\s+)?(?:Процедура|Функция|Procedure|Function)\s+([\p{L}_]\w*)\s*\(') {
            $name = $Matches[1]
            if ($names.ContainsKey($name)) {
                throw "Duplicate declaration $name in $File at lines $($names[$name]), $line. Check rebase and conditional compilation."
            }
            $names[$name] = $line
            $methodStart = $line
            $touched = $false
        }
        if ($methodStart -and $changed[$line]) { $touched = $true }
        if ($methodStart -and $s -match '^\s*(?:КонецПроцедуры|КонецФункции|EndProcedure|EndFunction)\b') {
            if ($touched) {
                for ($i = $methodStart; $i -le $line; $i++) { $changed[$i] = $true }
            }
            $methodStart = 0
        }
    }
    foreach ($d in $Diagnostics) {
        if (!$d.code -or $d.severity -notin 1..4 -or $null -eq $d.range.start.line) {
            throw "Invalid LSP diagnostic in $File"
        }
        $at = 1 + [int]$d.range.start.line
        $key = "${File}:${at}:$($d.range.start.character):$($d.code)"
        $levels[[int]$d.severity]++
        if (($changed[$at] -or $d.severity -eq 1) -and [string]::IsNullOrWhiteSpace($ReviewedDiagnostics[$key])) {
            $key
        }
    }
}

$oldEncoding = [Console]::OutputEncoding
try {
    [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
    if ((GitLines rev-parse HEAD) -ne $CheckedHead) { throw 'HEAD changed after local checks.' }
    if (GitLines status --porcelain --untracked-files=all -- src build .gitlab) {
        throw 'Uncommitted source, build or template files.'
    }
    $base = GitLines merge-base $TargetRef HEAD
    $template = Get-Content -LiteralPath (Join-Path $RepoRoot '.gitlab\merge_request_templates\Default.md') -Raw -Encoding UTF8
    $description = Get-Content -LiteralPath $DescriptionPath -Raw -Encoding UTF8
    if ((OptionsBlock $description) -cne (OptionsBlock $template)) {
        throw 'CI options differ from the repository template.'
    }

    $files = @(GitLines diff --name-only --diff-filter=ACMRT $base HEAD -- 'src/*.bsl')
    $levels = @(0,0,0,0,0)
    if ($files.Count) { $reports = Read-LspReports }
    $pending = @()
    foreach ($file in $files) {
        $absolute = (Get-Item -LiteralPath (Join-Path $RepoRoot $file)).FullName
        if (!$reports.ContainsKey($absolute)) { throw "Missing LSP report: $file" }
        $pending += @(Check-Module $file $reports[$absolute])
    }
    if ($pending.Count) { throw "Unreviewed LSP diagnostics:`n$($pending -join "`n")" }
} finally {
    [Console]::OutputEncoding = $oldEncoding
}

$report = Get-Item -LiteralPath $UnitReport
if ($report.LastWriteTimeUtc -lt $UnitStartedUtc.ToUniversalTime()) { throw 'Stale Unit XML.' }
$xml = [xml]::new()
$xml.XmlResolver = $null
$xml.Load($report.FullName)
$cases = $xml.SelectNodes('/testExecutions/file/testCase')
if (!$cases.Count) { throw 'No GenericExecution test cases.' }
$passed = @{}
$failed = @()
foreach ($case in $cases) {
    $name = $case.GetAttribute('name')
    if (!$name) { throw 'Unnamed Unit test.' }
    if ($case.SelectSingleNode('failure|error')) { $failed += $name }
    elseif (!$case.SelectSingleNode('skipped')) { $passed[$name] = $true }
}
foreach ($name in $ExpectedTests) {
    if (!$passed.ContainsKey($name) -or $failed -contains $name) { throw "Missing, skipped or failed: $name" }
}
foreach ($name in $failed) {
    if ($ReviewedBackground -notcontains $name) { throw "Unclassified failure: $name" }
}
Write-Output "HEAD=$CheckedHead base=$base BSL=$($files.Count) tests=$($cases.Count) failed=$($failed.Count) expected=$($ExpectedTests.Count)"
Write-Output "LSP totals Error/Warning/Information/Hint: $($levels[1..4] -join '/')"
Write-Output 'Static checks passed. Profile, baseline comparison, Unit scope/runner completion and self-review still require evidence.'
