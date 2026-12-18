Set-StrictMode -Version Latest

<#
    Modular config (HELIX TUI standard): a project-root `config/` folder with
      app.ini  global settings ([app] section)
      categories/<id>.ini        per-category toggles ([category] Enabled)
      tools/<tool-id>.ini        per-tool overrides ([tool]: Enabled, Target,
                                 Arguments, Risk, RequiresAdmin, Confirm, Notes)
    INI files are hand-editable and ship with the app. Runtime data (logs)
    stays in %LOCALAPPDATA%\HELIX Origin\Windows Utility Manager. A legacy
    settings.json in the AppData config dir is still read as a fallback
    under app.ini values.
#>

function Get-UtilityConfigRoot {
    [CmdletBinding()]
    param([string]$RepoRoot = '')

    if ($RepoRoot) {
        return (Join-Path $RepoRoot 'config')
    }
    $moduleDir = $PSScriptRoot
    $repoDir = Split-Path -Parent (Split-Path -Parent $moduleDir)
    return (Join-Path $repoDir 'config')
}

function Read-UtilityIniFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $sections = @{}
    if (-not (Test-Path -LiteralPath $Path)) { return $sections }

    $currentSection = ''
    $sections[$currentSection] = @{}
    foreach ($rawLine in (Get-Content -LiteralPath $Path)) {
        $line = $rawLine.Trim()
        if (-not $line -or $line.StartsWith(';') -or $line.StartsWith('#')) { continue }
        if ($line -match '^\[(.+)\]$') {
            $currentSection = $Matches[1].Trim()
            if (-not $sections.ContainsKey($currentSection)) {
                $sections[$currentSection] = @{}
            }
            continue
        }
        $eqIndex = $line.IndexOf('=')
        if ($eqIndex -lt 1) { continue }
        $key = $line.Substring(0, $eqIndex).Trim()
        $value = $line.Substring($eqIndex + 1).Trim()
        $sections[$currentSection][$key] = $value
    }
    return $sections
}

function Write-UtilityIniFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [Parameter(Mandatory = $true)]
        [object]$Sections
    )

    $lines = New-Object System.Collections.Generic.List[string]
    foreach ($sectionName in $Sections.Keys) {
        if ($sectionName) {
            $lines.Add("[$sectionName]")
        }
        $section = $Sections[$sectionName]
        foreach ($key in $section.Keys) {
            $lines.Add("$key=$($section[$key])")
        }
        if ($sectionName) { $lines.Add('') }
    }
    $parentDir = Split-Path -Parent $Path
    if ($parentDir -and -not (Test-Path -LiteralPath $parentDir)) {
        $null = New-Item -ItemType Directory -Path $parentDir -Force
    }
    Set-Content -LiteralPath $Path -Value $lines.ToArray() -Encoding UTF8
}

function ConvertTo-UtilityBool {
    param([AllowEmptyString()][string]$Value = '')
    return ($Value -in @('true', 'yes', 'on', '1'))
}

function Get-UtilityAppDirs {
    [CmdletBinding()]
    param()

    $localBase = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'HELIX Origin'
    $appRoot = Join-Path $localBase 'Windows Utility Manager'
    $dirs = [pscustomobject]@{
        RootDir      = $appRoot
        ConfigDir    = Join-Path $appRoot 'Config'
        LogDir       = Join-Path $appRoot 'Logs'
        SettingsFile = Join-Path (Join-Path $appRoot 'Config') 'settings.json'
    }

    foreach ($dirPath in @($dirs.ConfigDir, $dirs.LogDir)) {
        if (-not (Test-Path -LiteralPath $dirPath)) {
            $null = New-Item -ItemType Directory -Path $dirPath -Force
        }
    }

    return $dirs
}

function Get-DefaultUtilitySettings {
    [CmdletBinding()]
    param()

    return [pscustomobject]@{
        SchemaVersion       = 1
        ConfirmDestructive  = $true
        DryRunByDefault     = $true
        LogEnabled          = $true
        LogRetentionDays    = 14
        SysinternalsPath    = ''
        Favorites           = ''
    }
}

function Get-UtilitySettings {
    [CmdletBinding()]
    param([string]$ConfigRoot = '')

    $settings = Get-DefaultUtilitySettings

    # Legacy fallback: settings.json in the AppData config dir.
    try {
        $dirs = Get-UtilityAppDirs
        if (Test-Path -LiteralPath $dirs.SettingsFile) {
            $legacy = Get-Content -LiteralPath $dirs.SettingsFile -Raw | ConvertFrom-Json
            foreach ($prop in $settings.PSObject.Properties) {
                if ($null -ne $legacy.PSObject.Properties[$prop.Name]) {
                    $settings.($prop.Name) = $legacy.($prop.Name)
                }
            }
        }
    } catch {
        # Malformed legacy settings must never break startup.
    }

    # Project-root modular config wins.
    $iniPath = Join-Path (Get-UtilityConfigRoot -RepoRoot $ConfigRoot) 'app.ini'
    # $ConfigRoot here is already the config folder when explicitly passed as
    # a folder; Get-UtilityConfigRoot expects a repo root, so handle both:
    if ($ConfigRoot -and (Split-Path -Leaf $ConfigRoot) -eq 'config') {
        $iniPath = Join-Path $ConfigRoot 'app.ini'
    }
    if (Test-Path -LiteralPath $iniPath) {
        $sections = Read-UtilityIniFile -Path $iniPath
        $app = @{}
        if ($sections.ContainsKey('app')) { $app = $sections['app'] }
        if ($app.ContainsKey('ConfirmDestructive')) { $settings.ConfirmDestructive = ConvertTo-UtilityBool $app['ConfirmDestructive'] }
        if ($app.ContainsKey('DryRunByDefault')) { $settings.DryRunByDefault = ConvertTo-UtilityBool $app['DryRunByDefault'] }
        if ($app.ContainsKey('LogEnabled')) { $settings.LogEnabled = ConvertTo-UtilityBool $app['LogEnabled'] }
        if ($app.ContainsKey('LogRetentionDays')) {
            $parsedDays = 0
            if ([int]::TryParse($app['LogRetentionDays'], [ref]$parsedDays)) { $settings.LogRetentionDays = $parsedDays }
        }
        if ($app.ContainsKey('SysinternalsPath')) { $settings.SysinternalsPath = [string]$app['SysinternalsPath'] }
        if ($app.ContainsKey('Favorites')) { $settings.Favorites = [string]$app['Favorites'] }
    }

    return $settings
}

function Save-UtilitySettings {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Settings,
        [string]$ConfigRoot = ''
    )

    $iniPath = $null
    if ($ConfigRoot -and (Split-Path -Leaf $ConfigRoot) -eq 'config') {
        $iniPath = Join-Path $ConfigRoot 'app.ini'
    } else {
        $iniPath = Join-Path (Get-UtilityConfigRoot -RepoRoot $ConfigRoot) 'app.ini'
    }

    $boolText = {
        param([bool]$Value)
        if ($Value) { return 'true' } else { return 'false' }
    }

    $sections = @{
        'app' = @{
            ConfirmDestructive = (& $boolText ([bool]$Settings.ConfirmDestructive))
            DryRunByDefault    = (& $boolText ([bool]$Settings.DryRunByDefault))
            LogEnabled         = (& $boolText ([bool]$Settings.LogEnabled))
            LogRetentionDays   = [string]$Settings.LogRetentionDays
            SysinternalsPath   = [string]$Settings.SysinternalsPath
            Favorites          = [string]$Settings.Favorites
        }
    }
    Write-UtilityIniFile -Path $iniPath -Sections $sections
}

function Get-UtilityToolConfig {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ToolId,
        [string]$ConfigRoot = ''
    )

    $toolsDir = ''
    if ($ConfigRoot -and (Split-Path -Leaf $ConfigRoot) -eq 'config') {
        $toolsDir = Join-Path $ConfigRoot 'tools'
    } else {
        $toolsDir = Join-Path (Get-UtilityConfigRoot -RepoRoot $ConfigRoot) 'tools'
    }
    $path = Join-Path $toolsDir "$ToolId.ini"
    if (-not (Test-Path -LiteralPath $path)) { return @{} }

    $sections = Read-UtilityIniFile -Path $path
    if ($sections.ContainsKey('tool')) { return $sections['tool'] }
    if ($sections.ContainsKey('')) { return $sections[''] }
    return @{}
}

function Save-UtilityToolConfig {
    <#
    .SYNOPSIS
        Merges values into config/tools/<tool-id>.ini ([tool] section),
        preserving any existing keys. Used to persist the user's
        install-location choice (Location=) from the TUI prompt.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ToolId,
        [Parameter(Mandatory = $true)]
        [hashtable]$Values,
        [string]$ConfigRoot = ''
    )

    $toolsDir = ''
    if ($ConfigRoot -and (Split-Path -Leaf $ConfigRoot) -eq 'config') {
        $toolsDir = Join-Path $ConfigRoot 'tools'
    } else {
        $toolsDir = Join-Path (Get-UtilityConfigRoot -RepoRoot $ConfigRoot) 'tools'
    }

    $merged = Get-UtilityToolConfig -ToolId $ToolId -ConfigRoot $ConfigRoot
    foreach ($key in $Values.Keys) {
        $merged[$key] = [string]$Values[$key]
    }

    $path = Join-Path $toolsDir "$ToolId.ini"
    Write-UtilityIniFile -Path $path -Sections @{ 'tool' = $merged }
}

Export-ModuleMember -Function @(
    'Get-UtilityConfigRoot',
    'Read-UtilityIniFile',
    'Write-UtilityIniFile',
    'ConvertTo-UtilityBool',
    'Get-UtilityAppDirs',
    'Get-DefaultUtilitySettings',
    'Get-UtilitySettings',
    'Save-UtilitySettings',
    'Get-UtilityToolConfig',
    'Save-UtilityToolConfig'
)
