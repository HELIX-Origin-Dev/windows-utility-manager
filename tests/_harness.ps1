<#
    Shared harness for the modular Windows Utility Manager test suites.
    Dot-sourced by Run-Tests.ps1 before any suite runs: provides the
    Assert-Test counters, repo root, shell executable, and module
    imports (best-effort here — the ModuleImports suite verifies them
    formally). Suite files (*.Tests.ps1) must not redeclare these.
#>

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$passed = 0
$failed = 0
$shellExe = if ($PSVersionTable.PSEdition -eq 'Core') { (Get-Process -Id $PID).Path } else { Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe' }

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

# Pre-import application modules so suites 3-6 can run standalone via
# -Filter without depending on the ModuleImports suite having run first.
foreach ($mod in @(
    'src\Core\Config.psm1',
    'src\Core\Elevation.psm1',
    'src\Core\Catalog.psm1',
    'src\Core\ToolRunner.psm1',
    'src\UI\Theme.psm1',
    'src\UI\Controls.psm1',
    'src\UI\Views.psm1'
)) {
    try { Import-Module -Name (Join-Path $repoRoot $mod) -Force -DisableNameChecking } catch { }
}
