<#
.SYNOPSIS
    Automated zero-dependency test suite for Windows Utility Manager (PowerShell 5.1 & 7+).
#>
[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$passed = 0
$failed = 0

function Assert-Test {
    param(
        [string]$Name,
        [bool]$Condition,
        [string]$Detail = ''
    )
    if ($Condition) {
        $script:passed++
        Write-Host "  [PASS] $Name" -ForegroundColor Green
    } else {
        $script:failed++
        Write-Host "  [FAIL] $Name" -ForegroundColor Red
        if ($Detail) {
            Write-Host "         $Detail" -ForegroundColor DarkRed
        }
    }
}

Write-Host ''
Write-Host "Windows Utility Manager Test Suite — PowerShell $($PSVersionTable.PSVersion) ($($PSVersionTable.PSEdition))" -ForegroundColor Cyan
Write-Host ('-' * 74) -ForegroundColor DarkGray

# ── 1. PowerShell AST Parse & PS 5.1 Syntax Compatibility ───────────────────
Write-Host '[1] AST Parse & PS 5.1 Compatibility' -ForegroundColor Yellow
$psFiles = @(Get-ChildItem -Path $repoRoot -Recurse -Include '*.ps1', '*.psm1' -File | Where-Object { $_.FullName -notlike '*\docs\*' })
Assert-Test -Name "Discovered PowerShell source files ($($psFiles.Count) files)" -Condition ($psFiles.Count -ge 8)

foreach ($f in $psFiles) {
    $tokens = $null
    $errors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$tokens, [ref]$errors)
    $rel = $f.FullName.Substring($repoRoot.Length).TrimStart('\')
    $errMsg = if ($errors -and $errors.Count -gt 0) { ($errors | ForEach-Object { $_.Message }) -join '; ' } else { '' }
    Assert-Test -Name "AST parse clean: $rel" -Condition ($null -eq $errors -or $errors.Count -eq 0) -Detail $errMsg

    $ps7OnlyTokens = @($tokens | Where-Object { $_.Kind -in @('AndAnd', 'OrOr', 'QuestionQuestion', 'QuestionQuestionEquals') })
    Assert-Test -Name "No PS7-only operators: $rel" -Condition ($ps7OnlyTokens.Count -eq 0) -Detail "Found $($ps7OnlyTokens.Count) PS7-only token(s)"
}

# ── 2. Module Import Check ──────────────────────────────────────────────────
Write-Host '[2] Module Imports' -ForegroundColor Yellow
$modules = @(
    'src\Core\Config.psm1',
    'src\Core\Elevation.psm1',
    'src\Core\Catalog.psm1',
    'src\Core\ToolRunner.psm1',
    'src\UI\Theme.psm1',
    'src\UI\Controls.psm1',
    'src\UI\Views.psm1'
)

foreach ($m in $modules) {
    $full = Join-Path $repoRoot $m
    $loaded = $false
    $err = ''
    try {
        Import-Module -Name $full -Force -DisableNameChecking
        $loaded = $true
    } catch {
        $err = $_.Exception.Message
    }
    Assert-Test -Name "Import module: $m" -Condition $loaded -Detail $err
}

# ── 3. Catalog Schema & Loader ──────────────────────────────────────────────
Write-Host '[3] Catalog Schema & Loader' -ForegroundColor Yellow

$validTool = [pscustomobject]@{
    Id = 'test-tool'; Name = 'Test Tool'; Category = 'diagnostics'
    Description = 'A harmless test definition.'; ActionType = 'GuiTool'
    Target = 'calc.exe'; RequiresAdmin = $false; Risk = 'Safe'
}
$validResult = Test-UtilityToolDefinition -Tool $validTool
Assert-Test -Name 'Accepts a valid tool definition' -Condition ($validResult.Valid) -Detail ($validResult.Errors -join '; ')

$badId = [pscustomobject]@{
    Id = 'Bad_ID'; Name = 'Bad'; Category = 'diagnostics'
    Description = 'x'; ActionType = 'GuiTool'; Target = 'calc.exe'; Risk = 'Safe'
}
Assert-Test -Name 'Rejects non-kebab-case Id' -Condition (-not (Test-UtilityToolDefinition -Tool $badId).Valid)

$badRisk = [pscustomobject]@{
    Id = 'ok-id'; Name = 'Bad'; Category = 'diagnostics'
    Description = 'x'; ActionType = 'GuiTool'; Target = 'calc.exe'; Risk = 'Extreme'
}
Assert-Test -Name 'Rejects unknown Risk tier' -Condition (-not (Test-UtilityToolDefinition -Tool $badRisk).Valid)

$badCategory = [pscustomobject]@{
    Id = 'ok-id'; Name = 'Bad'; Category = 'nowhere'
    Description = 'x'; ActionType = 'GuiTool'; Target = 'calc.exe'; Risk = 'Safe'
}
Assert-Test -Name 'Rejects unknown Category' -Condition (-not (Test-UtilityToolDefinition -Tool $badCategory).Valid)

$catalog = Get-UtilityCatalog -RepoRoot $repoRoot
Assert-Test -Name 'Scaffold catalog loads with zero errors' -Condition (@($catalog.Errors).Count -eq 0) -Detail ($catalog.Errors -join '; ')
Assert-Test -Name 'Catalog exposes 13 categories (12 built-in + custom)' -Condition (@($catalog.Categories).Count -eq 13)
Assert-Test -Name 'Catalog maps Sysinternals per-tool (>=70 entries)' -Condition (@($catalog.Tools | Where-Object { $_.Category -eq 'sysinternals' }).Count -ge 70)
Assert-Test -Name 'Catalog maps PowerToys per-module (>=40 entries)' -Condition (@($catalog.Tools | Where-Object { $_.Category -eq 'powertoys' }).Count -ge 40)
Assert-Test -Name 'Catalog maps Optional Features launch+install pairs (>=15 entries)' -Condition (@($catalog.Tools | Where-Object { $_.Category -eq 'optional' }).Count -ge 15)
$emptyBuiltIns = @()
foreach ($cat in $catalog.Categories) {
    if ($cat.Id -ne 'custom') {
        $catCount = @($catalog.Tools | Where-Object { $_.Category -eq $cat.Id }).Count
        if ($catCount -eq 0) { $emptyBuiltIns += $cat.Id }
    }
}
Assert-Test -Name 'Every built-in category pack defines at least one tool' -Condition ($emptyBuiltIns.Count -eq 0) -Detail ($emptyBuiltIns -join ', ')

$resolveTmp = Join-Path ([System.IO.Path]::GetTempPath()) ("sysresolve-" + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $resolveTmp -Force
try {
    New-Item -ItemType File -Path (Join-Path $resolveTmp 'procexp64.exe') -Force | Out-Null
    $fakeStatus = [pscustomobject]@{ Installed = $true; Path = $resolveTmp; Source = 'test' }
    $fakeTool = [pscustomobject]@{ Target = 'procexp' }
    Assert-Test -Name 'Sysinternals resolver falls back to 64-bit exe in suite folder' -Condition ((Get-SysinternalsToolPath -Tool $fakeTool -Status $fakeStatus) -like '*procexp64.exe')
    New-Item -ItemType File -Path (Join-Path $resolveTmp 'procexp.exe') -Force | Out-Null
    Assert-Test -Name 'Sysinternals resolver prefers base exe over 64-bit variant' -Condition ((Get-SysinternalsToolPath -Tool $fakeTool -Status $fakeStatus) -like '*\procexp.exe')
} finally {
    if (Test-Path -LiteralPath $resolveTmp) {
        Remove-Item -LiteralPath $resolveTmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}
$sysStatus = Get-SysinternalsStatus
Assert-Test -Name 'Get-SysinternalsStatus returns an Installed flag without installing anything' -Condition ($sysStatus.Installed -is [bool])
Assert-Test -Name 'Disabled example module is not auto-discovered' -Condition (@($catalog.CustomModules).Count -eq 0)

# ── 4. Config Roundtrip (Isolated Env) ──────────────────────────────────────
Write-Host '[4] Config Settings (Isolated Sandbox)' -ForegroundColor Yellow
$sandboxRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("utility-mgr-env-" + [guid]::NewGuid().ToString('N'))
$origLocalAppData = $env:LOCALAPPDATA
try {
    $env:LOCALAPPDATA = Join-Path $sandboxRoot 'Local'

    $dirs = Get-UtilityAppDirs
    Assert-Test -Name 'Creates LocalAppData directory structure' -Condition ((Test-Path $dirs.ConfigDir) -and (Test-Path $dirs.LogDir))

    $cfgRoot = Join-Path $sandboxRoot 'config'
    $custom = Get-DefaultUtilitySettings
    $custom.LogRetentionDays = 30
    $custom.DryRunByDefault = $false
    Save-UtilitySettings -Settings $custom -ConfigRoot $cfgRoot

    Assert-Test -Name 'Save writes modular config/app.ini (not AppData settings)' -Condition (Test-Path -LiteralPath (Join-Path $cfgRoot 'app.ini'))

    $reloaded = Get-UtilitySettings -ConfigRoot $cfgRoot
    Assert-Test -Name 'Persists and reloads modular INI settings cleanly' -Condition ($reloaded.LogRetentionDays -eq 30 -and $reloaded.DryRunByDefault -eq $false)

    $null = New-Item -ItemType Directory -Path (Join-Path $cfgRoot 'tools') -Force
    Set-Content -LiteralPath (Join-Path $cfgRoot 'tools\accesschk.ini') -Value "[tool]`nEnabled=false" -Encoding UTF8
    $null = New-Item -ItemType Directory -Path (Join-Path $cfgRoot 'categories') -Force
    Set-Content -LiteralPath (Join-Path $cfgRoot 'categories\powertoys.ini') -Value "[category]`nEnabled=false" -Encoding UTF8

    $overrideCatalog = Get-UtilityCatalog -RepoRoot $repoRoot -ConfigRoot $cfgRoot
    Assert-Test -Name 'Per-tool INI Enabled=false hides the tool' -Condition (@($overrideCatalog.Tools | Where-Object { $_.Id -eq 'accesschk' }).Count -eq 0)
    Assert-Test -Name 'Category INI Enabled=false hides the category tools' -Condition (@($overrideCatalog.Tools | Where-Object { $_.Category -eq 'powertoys' }).Count -eq 0)
} finally {
    $env:LOCALAPPDATA = $origLocalAppData
    if (Test-Path -LiteralPath $sandboxRoot) {
        Remove-Item -LiteralPath $sandboxRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

# ── 5. Theme Helpers & Headless -List Smoke ─────────────────────────────────
Write-Host '[5] Theme Helpers & -List Smoke' -ForegroundColor Yellow
$glyphs = Get-TuiGlyphs
Assert-Test -Name 'Get-TuiGlyphs returns border glyph set' -Condition (-not [string]::IsNullOrEmpty($glyphs.TLq) -and -not [string]::IsNullOrEmpty($glyphs.BTop))
Assert-Test -Name 'Get-TuiGlyphs returns progress bar glyphs' -Condition (-not [string]::IsNullOrEmpty($glyphs.BarFull) -and -not [string]::IsNullOrEmpty($glyphs.BarEmpty))

$truncRight = Format-TruncatedText -Text 'ABCDEFGHIJKLMNO' -MaxLength 8
$truncLeft  = Format-TruncatedText -Text 'C:\Very\Long\Path\To\Executable.exe' -MaxLength 16 -FromLeft
Assert-Test -Name 'Format-TruncatedText right truncation respects MaxLength' -Condition ($truncRight.Length -eq 8)
Assert-Test -Name 'Format-TruncatedText left truncation preserves filename tail' -Condition ($truncLeft.Length -eq 16 -and $truncLeft.EndsWith('.exe'))
Assert-Test -Name 'Get-RiskColor maps DESTRUCTIVE to Red' -Condition ((Get-RiskColor -RiskLevel 'DESTRUCTIVE') -eq [ConsoleColor]::Red)

$expectedVersion = ''
$versionFile = Join-Path $repoRoot 'VERSION'
if (Test-Path -LiteralPath $versionFile) {
    $expectedVersion = (Get-Content -LiteralPath $versionFile -Raw).Trim()
}
Assert-Test -Name 'VERSION is the single well-formed version source' -Condition ($expectedVersion -match '^\d+\.\d+\.\d+$') -Detail "Got: '$expectedVersion'"

$shellExe = if ($PSVersionTable.PSEdition -eq 'Core') { (Get-Process -Id $PID).Path } else { Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe' }
$listJson = & $shellExe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot 'Start-WindowsUtilityManager.ps1') -List -Json
$listOk = $false
try {
    $parsed = ($listJson -join "`n") | ConvertFrom-Json
    $listOk = ($parsed.Version -eq $expectedVersion -and @($parsed.Errors).Count -eq 0)
} catch {
    $listOk = $false
}
Assert-Test -Name 'Headless -List -Json smoke (subprocess)' -Condition $listOk -Detail ($listJson | Select-Object -First 3 | Out-String)

# ── 6. ToolRunner Gates & Dry-Run ───────────────────────────────────────────
Write-Host '[6] ToolRunner Safety Gates' -ForegroundColor Yellow
$runnerCatalog = Get-UtilityCatalog -RepoRoot $repoRoot
$installTool = @($runnerCatalog.Tools | Where-Object { $_.Id -eq 'sysinternals-install' } | Select-Object -First 1)[0]
$fakeEnv = [pscustomobject]@{ IsAdministrator = $true }
$fakeSettings = Get-DefaultUtilitySettings

$dryRun = Invoke-UtilityTool -Tool $installTool -EnvStatus $fakeEnv -Settings $fakeSettings -WhatIfMode
Assert-Test -Name 'Dry-run of install tool previews winget without executing' -Condition ($dryRun.DryRun -and $dryRun.Success -and $dryRun.Output -match 'winget')

$needsConfirm = Invoke-UtilityTool -Tool $installTool -EnvStatus $fakeEnv -Settings $fakeSettings
Assert-Test -Name 'Caution tool refuses to run without confirmation or -Force' -Condition ($needsConfirm.NeedsConfirmation -and -not $needsConfirm.Success)

$accessTool = @($runnerCatalog.Tools | Where-Object { $_.Id -eq 'accesschk' } | Select-Object -First 1)[0]
$sysNow = Get-SysinternalsStatus
$accessCheck = Test-UtilityToolRunnable -Tool $accessTool -EnvStatus $fakeEnv -Settings $fakeSettings
if ($sysNow.Installed) {
    Assert-Test -Name 'Sysinternals tool runnable when suite detected' -Condition ($accessCheck.CanRun -or [bool]$accessCheck.ResolvedTarget)
} else {
    Assert-Test -Name 'Sysinternals tool gated when suite not detected' -Condition (-not $accessCheck.CanRun)
}

$runJson = & $shellExe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot 'Start-WindowsUtilityManager.ps1') -Run sysinternals-install -WhatIf -Json
$runOk = $false
try {
    $parsedRun = ($runJson -join "`n") | ConvertFrom-Json
    $runOk = ($parsedRun.ToolId -eq 'sysinternals-install' -and $parsedRun.DryRun -eq $true)
} catch {
    $runOk = $false
}
Assert-Test -Name 'Headless -Run sysinternals-install -WhatIf smoke (subprocess)' -Condition $runOk -Detail ($runJson | Select-Object -First 3 | Out-String)

Assert-Test -Name 'Drive-only choice swaps drive letter and keeps the remainder' -Condition ((ConvertTo-InstallPathForDrive -DefaultPath 'C:\Sysinternals' -DriveLetter 'd') -eq 'D:\Sysinternals')
Assert-Test -Name 'Invalid drive choice yields no path' -Condition ((ConvertTo-InstallPathForDrive -DefaultPath 'C:\Sysinternals' -DriveLetter 'DD') -eq '')

$driveDryRun = Invoke-UtilityTool -Tool $installTool -EnvStatus $fakeEnv -Settings $fakeSettings -InstallDrive 'D' -WhatIfMode
Assert-Test -Name 'Drive choice appends --location with swapped drive' -Condition ($driveDryRun.Success -and $driveDryRun.Preview -match '--location "D:\\Sysinternals"') -Detail $driveDryRun.Preview

$psInstallTool = @($runnerCatalog.Tools | Where-Object { $_.Id -eq 'install-powershell7' } | Select-Object -First 1)[0]
$psDryRun = Invoke-UtilityTool -Tool $psInstallTool -EnvStatus $fakeEnv -Settings $fakeSettings -InstallDrive 'D' -WhatIfMode
Assert-Test -Name 'Unsupported-location installer ignores drive choice (MSIX)' -Condition ($psDryRun.Success -and $psDryRun.Preview -notmatch '--location')

$driveJson = & $shellExe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot 'Start-WindowsUtilityManager.ps1') -Run sysinternals-install -WhatIf -InstallDrive D -Json
$driveOk = $false
try {
    $parsedDrive = ($driveJson -join "`n") | ConvertFrom-Json
    $driveOk = ($parsedDrive.Preview -match 'D:\\Sysinternals')
} catch {
    $driveOk = $false
}
Assert-Test -Name 'Headless -InstallDrive flows into the dry-run preview' -Condition $driveOk -Detail ($driveJson | Select-Object -First 3 | Out-String)

# ── Summary ─────────────────────────────────────────────────────────────────
Write-Host ('-' * 74) -ForegroundColor DarkGray
Write-Host "Passed: $passed | Failed: $failed" -ForegroundColor $(if ($failed -eq 0) { 'Green' } else { 'Red' })
if ($failed -gt 0) {
    exit 1
}
exit 0
