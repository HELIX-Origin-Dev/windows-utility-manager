<#
.SYNOPSIS
    Windows Utility Manager — Compact PowerShell 5.1 & 7+ TUI and CLI for built-in native Windows admin tools and utilities.

.DESCRIPTION
    Single place for managing built-in native Windows administrative tools and
    utilities through a catalog-driven, keyboard-driven two-pane TUI plus
    headless CLI flags. Revival of the original Windows Utilities Menu.

.PARAMETER List
    Print the tool catalog grouped by category and exit.

.PARAMETER Category
    With -List, only list tools in this category id (see -List output).

.PARAMETER Search
    With -List, only list tools whose id, name, description, or target
    contains this text (case-insensitive substring).

.PARAMETER Version
    Print the application version and exit.

.PARAMETER Json
    With -List or -Run, emit structured JSON output.

.PARAMETER Run
    Execute one catalog tool by id (headless). Respects admin/detection gates;
    Caution/Destructive tools require -Force in headless mode.

.PARAMETER WhatIf
    With -Run, preview only (dry-run); nothing is executed.

.PARAMETER Force
    With -Run, confirm Caution/Destructive tools without an interactive prompt.

.PARAMETER InstallDrive
    With -Run on an install tool that supports custom locations: single drive
    letter to install onto (same folder remainder as the default path).

.PARAMETER InstallLocation
    With -Run on an install tool that supports custom locations: full install
    folder path (sets both drive and base folder). Takes precedence over
    -InstallDrive.

.PARAMETER Arguments
    With -Run, arguments to pass to the tool (blank uses catalog/INI defaults).
    When DryRunByDefault is on in config/app.ini, -Run previews only unless
    -Force is given.

.EXAMPLE
    .\Start-WindowsUtilityManager.ps1
    Launches the interactive TUI.

.EXAMPLE
    .\Start-WindowsUtilityManager.ps1 -List -Json
    Lists the catalog as JSON for scripting.
#>
[CmdletBinding()]
param(
    [switch]$List,
    [string]$Category = '',
    [string]$Search = '',
    [switch]$Version,
    [switch]$Json,
    [string]$Run = '',
    [switch]$WhatIf,
    [switch]$Force,
    [string]$InstallDrive = '',
    [string]$InstallLocation = '',
    [string]$Arguments = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# Solid block-element borders need a Unicode-capable output encoding.
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

$scriptRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
# Single version source: repo-root VERSION (fallback for dev trees).
$appVersion = '0.0.0-dev'
$versionFile = Join-Path $scriptRoot 'VERSION'
if (Test-Path -LiteralPath $versionFile) {
    $versionText = (Get-Content -LiteralPath $versionFile -Raw).Trim()
    if ($versionText) { $appVersion = $versionText }
}

# Import modular components in dependency order
$modulePaths = @(
    (Join-Path $scriptRoot 'src\Core\Config.psm1'),
    (Join-Path $scriptRoot 'src\Core\Elevation.psm1'),
    (Join-Path $scriptRoot 'src\Core\Catalog.psm1'),
    (Join-Path $scriptRoot 'src\Core\ToolRunner.psm1'),
    (Join-Path $scriptRoot 'src\UI\Theme.psm1'),
    (Join-Path $scriptRoot 'src\UI\Frame.psm1'),
    (Join-Path $scriptRoot 'src\UI\Controls.psm1'),
    (Join-Path $scriptRoot 'src\UI\Views.psm1')
)

foreach ($mod in $modulePaths) {
    if (-not (Test-Path -LiteralPath $mod)) {
        throw "Required module missing: $mod"
    }
    Import-Module -Name $mod -Force -DisableNameChecking
}

if ($Version) {
    if ($Json) {
        [pscustomobject]@{ Version = $appVersion } | ConvertTo-Json
    } else {
        Write-Host "Windows Utility Manager v$appVersion"
    }
    exit 0
}

if ($List) {
    $catalog = Get-UtilityCatalog -RepoRoot $scriptRoot
    $listTools = @($catalog.Tools)
    $listErrors = @($catalog.Errors)
    $filterError = $null
    if ($Category) {
        $knownCategories = @($catalog.Categories | ForEach-Object { $_.Id })
        if ($knownCategories -notcontains $Category) {
            $filterError = "Unknown category '$Category'. Valid categories: $($knownCategories -join ', ')"
            $listTools = @()
        } else {
            $listTools = @($listTools | Where-Object { $_.Category -eq $Category })
        }
    }
    if ($Search) {
        $listTools = @($listTools | Where-Object { "$($_.Id) $($_.Name) $($_.Description) $($_.Target)" -like "*$Search*" })
    }
    if ($Json) {
        [pscustomobject]@{
            Version = $appVersion
            Tools   = @($listTools)
            Errors  = @($listErrors + @($filterError | Where-Object { $_ }))
        } | ConvertTo-Json -Depth 5
    } elseif ($filterError) {
        Write-Host $filterError -ForegroundColor Red
    } else {
        Write-Host "Windows Utility Manager v$appVersion — Tool Catalog" -ForegroundColor Cyan
        Write-Host "Tools: $($listTools.Count) | Custom modules: $(@($catalog.CustomModules).Count)" -ForegroundColor Gray
        Write-Host ''
        foreach ($category in $catalog.Categories) {
            $catTools = @($listTools | Where-Object { $_.Category -eq $category.Id })
            if (($Category -or $Search) -and $catTools.Count -eq 0) { continue }
            Write-Host "$($category.Label) ($($catTools.Count))" -ForegroundColor Cyan
            if ($catTools.Count -eq 0) {
                Write-Host '  (none yet — see ROADMAP.md)' -ForegroundColor DarkGray
            } else {
                foreach ($tool in $catTools) {
                    $adminTag = if ($tool.RequiresAdmin) { ' [ADMIN]' } else { '' }
                    Write-Host "  [$($tool.Risk)] $($tool.Name) ($($tool.Target))$adminTag" -ForegroundColor Gray
                }
            }
        }
        foreach ($err in $catalog.Errors) {
            Write-Host "Catalog error: $err" -ForegroundColor Red
        }
    }
    if ($filterError) { exit 2 }
    if ($catalog.Errors.Count -gt 0) { exit 1 }
    exit 0
}

if ($Run) {
    $catalog = Get-UtilityCatalog -RepoRoot $scriptRoot
    $tool = @($catalog.Tools | Where-Object { $_.Id -eq $Run } | Select-Object -First 1)
    if ($tool.Count -eq 0) {
        if ($Json) {
            [pscustomobject]@{ Tool = $Run; Success = $false; DryRun = [bool]$WhatIf; Output = "Unknown tool id: $Run" } | ConvertTo-Json
        } else {
            Write-Host "Unknown tool id: $Run (see -List)" -ForegroundColor Red
        }
        exit 2
    }

    $envStatus = Get-UtilityEnvironmentStatus
    $settings = Get-UtilitySettings
    $tool = $tool[0]
    $effectiveWhatIf = [bool]$WhatIf -or ([bool]$settings.DryRunByDefault -and -not $Force)

    if ($effectiveWhatIf) {
        $whatIfResult = Invoke-UtilityTool -Tool $tool -EnvStatus $envStatus -Settings $settings -Arguments $Arguments -InstallDrive $InstallDrive -InstallLocation $InstallLocation -WhatIfMode
        if ($Json) {
            $whatIfResult | ConvertTo-Json -Depth 4
        } else {
            Write-Host $whatIfResult.Output -ForegroundColor $(if ($whatIfResult.Success) { 'Cyan' } else { 'Yellow' })
        }
        if ($whatIfResult.Success) { exit 0 } else { exit 1 }
    }

    $check = Test-UtilityToolRunnable -Tool $tool -EnvStatus $envStatus -Settings $settings
    if (-not $check.CanRun) {
        if ($Json) {
            [pscustomobject]@{ Tool = $tool.Id; Success = $false; DryRun = $false; Output = $check.Reason; Preview = $check.Preview } | ConvertTo-Json -Depth 4
        } else {
            Write-Host "$($tool.Name): $($check.Reason)" -ForegroundColor Yellow
        }
        exit 1
    }

    $runResult = Invoke-UtilityTool -Tool $tool -EnvStatus $envStatus -Settings $settings -Arguments $Arguments -InstallDrive $InstallDrive -InstallLocation $InstallLocation -Force:$Force
    if ($runResult.NeedsConfirmation) {
        if ($Json) {
            $runResult | ConvertTo-Json -Depth 4
        } else {
            Write-Host $runResult.Output -ForegroundColor Yellow
            Write-Host 'Refusing to run without confirmation. Pass -Force to confirm in headless mode.' -ForegroundColor Yellow
        }
        exit 1
    }

    if ($Json) {
        $runResult | ConvertTo-Json -Depth 4
    } else {
        Write-Host $runResult.Output -ForegroundColor $(if ($runResult.Success) { 'Green' } else { 'Red' })
    }
    if ($runResult.Success) { exit 0 } else { exit 1 }
}

# ── Interactive TUI Mode ────────────────────────────────────────────────────
if (-not [Environment]::UserInteractive -or [Console]::IsOutputRedirected) {
    Write-Warning 'Non-interactive host detected. Use -List or -Version for headless automation.'
    exit 1
}

try {
    $host.UI.RawUI.WindowTitle = 'Windows Utility Manager — HELIX Origin'
} catch {
    # Ignore hosts that restrict WindowTitle changes
}

Start-UtilityManagerTuiLoop -EntryScriptPath $MyInvocation.MyCommand.Path -RepoRoot $scriptRoot -AppVersion $appVersion
