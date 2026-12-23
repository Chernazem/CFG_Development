# Windows PowerShell 5.1, no 1C or Pester required.
$ErrorActionPreference = 'Stop'
$gate = Join-Path $PSScriptRoot '..\test-conf-main-prepush.ps1'
$root = Join-Path ([IO.Path]::GetTempPath()) ("tb-gate-" + [guid]::NewGuid())
function Commit-Fixture {
    git add -- src .gitlab
    if ($LASTEXITCODE) { throw 'git add failed' }
    git -c user.name=Test -c user.email=test@example.invalid -c commit.gpgSign=false commit -qm fixture
    if ($LASTEXITCODE) { throw 'git commit failed' }
    git rev-parse HEAD
}
function Check([string]$ExpectedError = '') {
    try {
        $result = & $gate @params
    } catch {
        if (!$ExpectedError -or !$_.Exception.Message.Contains($ExpectedError)) { throw }
        return
    }
    if ($ExpectedError) { throw "Gate accepted: $ExpectedError" }
    if ($result[0] -notmatch 'BSL=1 ') { throw "Missed changed file: $result" }
}

New-Item -Type Directory -Path $root | Out-Null
Push-Location $root
try {
    git init -q
    if ($LASTEXITCODE) { throw 'git init failed' }
    New-Item -Type Directory -Path '.gitlab\merge_request_templates','src\cf\Модуль' | Out-Null
    $block = "<!-- CI_OPTIONS_START -->`n| [ ] | Test | FLAG |`n<!-- CI_OPTIONS_END -->"
    Set-Content .gitlab\merge_request_templates\Default.md $block -Encoding UTF8
    $module = 'src\cf\Модуль\Module.bsl'
    Set-Content $module "Процедура Запись()`nКонецПроцедуры" -Encoding UTF8
    $base = Commit-Fixture
    Set-Content $module "Процедура Запись()`n  Возврат;`nКонецПроцедуры" -Encoding UTF8
    $params = @{
        RepoRoot = $root; TargetRef = $base; CheckedHead = (Commit-Fixture)
        LspDirectory = 'lsp'; LspStartedUtc = [datetime]::UtcNow.AddMinutes(-1)
        UnitReport = 'unit.xml'; ExpectedTests = @('Task'); UnitStartedUtc = [datetime]::UtcNow.AddMinutes(-1)
        DescriptionPath = 'mr.md'
    }
    $report = '<testExecutions version="1"><file path="module"><testCase name="Task"/></file></testExecutions>'
    Set-Content unit.xml $report -Encoding UTF8
    Set-Content mr.md $block.Replace('[ ]','[x]') -Encoding UTF8
    New-Item -Type Directory -Path lsp | Out-Null
    $uri = ([uri](Get-Item $module).FullName).AbsoluteUri
    $empty = @{uri=$uri; diagnostics=@()} | ConvertTo-Json
    Set-Content lsp\module.json $empty.Replace('Module.bsl','Other.bsl') -Encoding UTF8
    Check 'Missing LSP report'
    Set-Content lsp\module.json $empty -Encoding UTF8
    $params.LspStartedUtc = [datetime]::UtcNow.AddMinutes(1)
    Check 'Stale LSP report'
    $params.LspStartedUtc = [datetime]::UtcNow.AddMinutes(-1)
    $findings = @(
        @{code='TooManyReturns'; severity=3; range=@{start=@{line=0; character=10}}}
        @{code='Typo'; severity=4; range=@{start=@{line=1; character=2}}}
    )
    @{uri=$uri; diagnostics=$findings} | ConvertTo-Json -Depth 6 | Set-Content lsp\module.json -Encoding UTF8
    Check 'TooManyReturns'
    $params.ReviewedDiagnostics = @{'src/cf/Модуль/Module.bsl:1:10:TooManyReturns'='Fixture: reviewed'}
    Check 'Typo'
    Set-Content lsp\module.json $empty -Encoding UTF8
    Check
    foreach ($invalid in @('none', "$block`n$block", "CI_OPTIONS`n$block", $block.Replace('FLAG','OTHER'))) {
        Set-Content mr.md $invalid -Encoding UTF8
        Check 'CI options'
    }
    Set-Content mr.md $block -Encoding UTF8
    $params.UnitStartedUtc = [datetime]::UtcNow.AddMinutes(1)
    Check 'Stale Unit XML'
    $params.UnitStartedUtc = [datetime]::UtcNow.AddMinutes(-1)
    foreach ($bad in @('<testCase name="Other"/>','<testCase name="Task"><skipped/></testCase>',
        '<testCase name="Task"><failure/></testCase>')) {
        Set-Content unit.xml $report.Replace('<testCase name="Task"/>',$bad) -Encoding UTF8
        Check 'Missing, skipped or failed'
    }
    Set-Content unit.xml $report.Replace('</file>','<testCase name="Other"><error/></testCase></file>') -Encoding UTF8
    Check 'Unclassified failure'
    $params.ReviewedBackground = @('Other')
    Check
    Add-Content $module "Функция запись()`nКонецФункции" -Encoding UTF8
    Check 'Uncommitted'
    $newHead = Commit-Fixture
    Check 'HEAD changed'
    $params.CheckedHead = $newHead
    Check 'Duplicate declaration'
    Write-Output 'Pre-push fixture checks passed.'
} finally {
    Pop-Location
    Remove-Item -LiteralPath $root -Recurse -Force
}
