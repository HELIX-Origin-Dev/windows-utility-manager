Set-StrictMode -Version Latest

<#
    Tool catalog: categories, definition schema validation, and discovery.

    Built-in packs live in src/Catalog/<Pack>.psm1 and each export one
    function (Get-<Pack>Tools) returning tool definition objects:
      Id, Name, Category, Description, ActionType, Target,
      Arguments (optional), RequiresAdmin (bool, optional),
      Risk (Safe|Caution|Destructive), WhatIfText (optional), Notes (optional)
    Optional-feature tools may also carry DetectCommand (probe for an
    installed companion tool) and InstallCommand (explicit opt-in winget
    install line); the Phase 2 runner gates launch tools on detection and
    never auto-installs (see ROADMAP principle 7).

    Custom packs dropped into src/Modules/*.psm1 (not *.disabled.*) must
    export Get-CustomTools returning definitions in the same schema.
#>

function Get-UtilityToolCategories {
    [CmdletBinding()]
    param()

    return @(
        [pscustomobject]@{ Id = 'repair'; Label = 'System Repair'; PackFile = 'Repair.psm1'; PackFunction = 'Get-RepairTools' },
        [pscustomobject]@{ Id = 'shell'; Label = 'Shell, UI & Audio'; PackFile = 'Shell.psm1'; PackFunction = 'Get-ShellTools' },
        [pscustomobject]@{ Id = 'network'; Label = 'Network & NetOps'; PackFile = 'Network.psm1'; PackFunction = 'Get-NetworkTools' },
        [pscustomobject]@{ Id = 'storage'; Label = 'Storage & Cleanup'; PackFile = 'Storage.psm1'; PackFunction = 'Get-StorageTools' },
        [pscustomobject]@{ Id = 'diagnostics'; Label = 'System Diagnostics'; PackFile = 'Diagnostics.psm1'; PackFunction = 'Get-DiagnosticsTools' },
        [pscustomobject]@{ Id = 'security'; Label = 'Security & Defender'; PackFile = 'Security.psm1'; PackFunction = 'Get-SecurityTools' },
        [pscustomobject]@{ Id = 'admin'; Label = 'Quick Admin Tools'; PackFile = 'AdminTools.psm1'; PackFunction = 'Get-AdminTools' },
        [pscustomobject]@{ Id = 'power'; Label = 'Power & Boot'; PackFile = 'Power.psm1'; PackFunction = 'Get-PowerTools' },
        [pscustomobject]@{ Id = 'winget'; Label = 'WinGet Maintenance'; PackFile = 'Winget.psm1'; PackFunction = 'Get-WingetTools' },
        [pscustomobject]@{ Id = 'sysinternals'; Label = 'Sysinternals (Optional)'; PackFile = 'Sysinternals.psm1'; PackFunction = 'Get-SysinternalsTools' },
        [pscustomobject]@{ Id = 'powertoys'; Label = 'PowerToys (Optional)'; PackFile = 'PowerToys.psm1'; PackFunction = 'Get-PowerToysTools' },
        [pscustomobject]@{ Id = 'optional'; Label = 'Optional Features'; PackFile = 'OptionalFeatures.psm1'; PackFunction = 'Get-OptionalFeatureTools' },
        [pscustomobject]@{ Id = 'custom'; Label = 'Custom Tools'; PackFile = ''; PackFunction = '' }
    )
}

function Test-UtilityToolDefinition {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Tool
    )

    $errors = New-Object System.Collections.Generic.List[string]
    $knownCategories = @(Get-UtilityToolCategories | ForEach-Object { $_.Id })

    $idValue = ''
    if ($null -ne $Tool.PSObject.Properties['Id']) { $idValue = [string]$Tool.Id }
    if (-not $idValue -or $idValue -notmatch '^[a-z0-9]+(-[a-z0-9]+)*$') {
        $errors.Add("Id must be kebab-case (got '$idValue').")
    }

    if ($null -eq $Tool.PSObject.Properties['Name'] -or [string]::IsNullOrWhiteSpace([string]$Tool.Name)) {
        $errors.Add('Name is required.')
    }
    if ($null -eq $Tool.PSObject.Properties['Category'] -or [string]$Tool.Category -notin $knownCategories) {
        $errors.Add("Category must be one of: $($knownCategories -join ', ').")
    }
    if ($null -eq $Tool.PSObject.Properties['Description'] -or [string]::IsNullOrWhiteSpace([string]$Tool.Description)) {
        $errors.Add('Description is required.')
    }
    if ($null -eq $Tool.PSObject.Properties['ActionType'] -or [string]$Tool.ActionType -notin @('GuiTool', 'Script', 'Command')) {
        $errors.Add('ActionType must be GuiTool, Script, or Command.')
    }
    if ($null -eq $Tool.PSObject.Properties['Target'] -or [string]::IsNullOrWhiteSpace([string]$Tool.Target)) {
        $errors.Add('Target is required.')
    }
    if ($null -eq $Tool.PSObject.Properties['Risk'] -or [string]$Tool.Risk -notin @('Safe', 'Caution', 'Destructive')) {
        $errors.Add('Risk must be Safe, Caution, or Destructive.')
    }
    if ($null -ne $Tool.PSObject.Properties['RequiresAdmin'] -and $Tool.RequiresAdmin -isnot [bool]) {
        $errors.Add('RequiresAdmin must be a boolean.')
    }
    if ($null -ne $Tool.PSObject.Properties['SupportsCustomLocation'] -and $Tool.SupportsCustomLocation -isnot [bool]) {
        $errors.Add('SupportsCustomLocation must be a boolean when present.')
    }
    foreach ($optionalField in @('DetectCommand', 'InstallCommand', 'Arguments', 'WhatIfText', 'Notes', 'InstallLocationDefault', 'InstallLocation')) {
        if ($null -ne $Tool.PSObject.Properties[$optionalField] -and $Tool.$optionalField -isnot [string]) {
            $errors.Add("$optionalField must be a string when present.")
        }
    }

    return [pscustomobject]@{
        Valid  = ($errors.Count -eq 0)
        Errors = @($errors.ToArray())
    }
}

function Get-UtilityCatalog {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$RepoRoot,
        [string]$ConfigRoot = ''
    )

    $categories = @(Get-UtilityToolCategories)
    $tools = New-Object System.Collections.Generic.List[psobject]
    $errors = New-Object System.Collections.Generic.List[string]
    $seenIds = @{}
    $customModules = New-Object System.Collections.Generic.List[string]

    # Modular INI config (project-root config/): category toggles + per-tool overrides.
    $configFolder = ''
    if ($ConfigRoot -and (Split-Path -Leaf $ConfigRoot) -eq 'config') {
        $configFolder = $ConfigRoot
    } else {
        $configFolder = Get-UtilityConfigRoot -RepoRoot $RepoRoot
    }

    $addTools = {
        param([object[]]$Definitions, [string]$Source)
        foreach ($def in @($Definitions)) {
            if ($null -ne $def.PSObject.Properties['Id'] -and $def.Id) {
                $toolCfg = Get-UtilityToolConfig -ToolId ([string]$def.Id) -ConfigRoot $configFolder
                if ($toolCfg.ContainsKey('Enabled') -and -not (ConvertTo-UtilityBool $toolCfg['Enabled'])) {
                    continue
                }
                if ($toolCfg.ContainsKey('Target')) { $def.Target = [string]$toolCfg['Target'] }
                if ($toolCfg.ContainsKey('Arguments')) {
                    $def | Add-Member -NotePropertyName 'DefaultArguments' -NotePropertyValue ([string]$toolCfg['Arguments']) -Force
                }
                if ($toolCfg.ContainsKey('Risk')) { $def.Risk = [string]$toolCfg['Risk'] }
                if ($toolCfg.ContainsKey('RequiresAdmin')) { $def.RequiresAdmin = ConvertTo-UtilityBool $toolCfg['RequiresAdmin'] }
                if ($toolCfg.ContainsKey('Notes')) { $def.Notes = [string]$toolCfg['Notes'] }
                if ($toolCfg.ContainsKey('Location')) {
                    $def | Add-Member -NotePropertyName 'InstallLocation' -NotePropertyValue ([string]$toolCfg['Location']) -Force
                }
            }
            $result = Test-UtilityToolDefinition -Tool $def
            if (-not $result.Valid) {
                $label = if ($def.PSObject.Properties['Id']) { [string]$def.Id } else { '(no id)' }
                foreach ($err in $result.Errors) {
                    $errors.Add("Invalid tool definition '$label' ($Source): $err")
                }
                continue
            }
            if ($seenIds.ContainsKey([string]$def.Id)) {
                $errors.Add("Duplicate tool Id '$($def.Id)' ($Source); first definition kept.")
                continue
            }
            $seenIds[[string]$def.Id] = $true
            if ($null -eq $def.PSObject.Properties['Source']) {
                $def | Add-Member -NotePropertyName 'Source' -NotePropertyValue $Source
            }
            if ($null -eq $def.PSObject.Properties['RequiresAdmin']) {
                $def | Add-Member -NotePropertyName 'RequiresAdmin' -NotePropertyValue $false
            }
            $tools.Add($def)
        }
    }

    foreach ($category in $categories) {
        $categoryIni = Join-Path (Join-Path $configFolder 'categories') "$($category.Id).ini"
        if (Test-Path -LiteralPath $categoryIni) {
            $catSections = Read-UtilityIniFile -Path $categoryIni
            if ($catSections.ContainsKey('category') -and $catSections['category'].ContainsKey('Enabled') -and -not (ConvertTo-UtilityBool $catSections['category']['Enabled'])) {
                continue
            }
        }
        if (-not $category.PackFile) { continue }
        $packPath = Join-Path (Join-Path (Join-Path $RepoRoot 'src') 'Catalog') $category.PackFile
        if (-not (Test-Path -LiteralPath $packPath)) {
            $errors.Add("Missing catalog pack: $($category.PackFile)")
            continue
        }
        Import-Module -Name $packPath -Force -DisableNameChecking
        $fn = Get-Command -Name $category.PackFunction -ErrorAction SilentlyContinue
        if (-not $fn) {
            $errors.Add("Pack $($category.PackFile) does not export $($category.PackFunction).")
            continue
        }
        $definitions = @(& $category.PackFunction)
        & $addTools $definitions "built-in:$($category.PackFile)"
    }

    $modulesDir = Join-Path (Join-Path $RepoRoot 'src') 'Modules'
    if (Test-Path -LiteralPath $modulesDir) {
        $moduleFiles = @(Get-ChildItem -LiteralPath $modulesDir -File -Filter '*.psm1' | Where-Object { $_.Name -notlike '*.disabled.*' })
        foreach ($moduleFile in $moduleFiles) {
            Import-Module -Name $moduleFile.FullName -Force -DisableNameChecking
            $customModules.Add($moduleFile.Name)
            $fn = Get-Command -Name 'Get-CustomTools' -ErrorAction SilentlyContinue
            if (-not $fn) {
                $errors.Add("Custom module $($moduleFile.Name) does not export Get-CustomTools.")
                continue
            }
            $definitions = @(& 'Get-CustomTools')
            & $addTools $definitions "custom:$($moduleFile.Name)"
        }
    }

    return [pscustomobject]@{
        Tools         = @($tools.ToArray())
        Categories    = $categories
        CustomModules = @($customModules.ToArray())
        Errors        = @($errors.ToArray())
    }
}

function Get-SysinternalsStatus {
    [CmdletBinding()]
    param(
        [string]$ConfiguredPath = ''
    )

    # Optional Sysinternals suite detection. Nothing is ever installed by
    # detection; installation is an explicit catalog tool the user chooses.
    $candidates = New-Object System.Collections.Generic.List[object]
    if ($ConfiguredPath) {
        $candidates.Add([pscustomobject]@{ Path = $ConfiguredPath; Source = 'settings' })
    }
    $localTools = Join-Path (Join-Path (Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'HELIX Origin') 'Windows Utility Manager\Tools') 'Sysinternals'
    $candidates.Add([pscustomobject]@{ Path = $localTools; Source = 'local-tools' })
    $candidates.Add([pscustomobject]@{ Path = 'C:\Sysinternals'; Source = 'default-drive' })
    if ($env:ProgramFiles) {
        $candidates.Add([pscustomobject]@{ Path = (Join-Path $env:ProgramFiles 'Sysinternals'); Source = 'program-files' })
    }

    foreach ($candidate in $candidates) {
        $exe = Join-Path $candidate.Path 'procexp.exe'
        if (Test-Path -LiteralPath $exe) {
            return [pscustomobject]@{ Installed = $true; Path = $candidate.Path; Source = $candidate.Source }
        }
    }

    $cmd = Get-Command -Name 'procexp.exe' -ErrorAction SilentlyContinue
    if ($cmd) {
        return [pscustomobject]@{ Installed = $true; Path = (Split-Path -Parent $cmd.Source); Source = 'PATH' }
    }

    return [pscustomobject]@{ Installed = $false; Path = ''; Source = '' }
}

function Get-SysinternalsToolPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Tool,
        [Parameter(Mandatory = $true)]
        [psobject]$Status
    )

    # Resolution order: suite folder <exe>, suite folder <exe>64 (zip installs
    # keep the suffix, e.g. procexp64.exe), then PATH (winget/MSIX aliases).
    $baseName = [string]$Tool.Target
    if ($baseName -like '*.exe') { $baseName = $baseName.Substring(0, $baseName.Length - 4) }

    if ($Status.Installed -and $Status.Path) {
        $candidate = Join-Path $Status.Path "$baseName.exe"
        if (Test-Path -LiteralPath $candidate) { return $candidate }
        $candidate64 = Join-Path $Status.Path "${baseName}64.exe"
        if (Test-Path -LiteralPath $candidate64) { return $candidate64 }
    }

    $cmd = Get-Command -Name "$baseName.exe" -ErrorAction SilentlyContinue
    if ($cmd) { return [string]$cmd.Source }
    $cmd = Get-Command -Name $baseName -ErrorAction SilentlyContinue
    if ($cmd) { return [string]$cmd.Source }

    return ''
}

function Get-PowerToysInstallPath {
    [CmdletBinding()]
    param()

    # Machine-wide (%ProgramFiles%\PowerToys) or per-user
    # (%LOCALAPPDATA%\Programs\PowerToys, older: %LOCALAPPDATA%\PowerToys).
    $candidates = @()
    if ($env:ProgramFiles) { $candidates += (Join-Path $env:ProgramFiles 'PowerToys') }
    $localAppData = [Environment]::GetFolderPath('LocalApplicationData')
    if ($localAppData) {
        $candidates += (Join-Path (Join-Path $localAppData 'Programs') 'PowerToys')
        $candidates += (Join-Path $localAppData 'PowerToys')
    }
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath (Join-Path $candidate 'PowerToys.exe')) {
            return $candidate
        }
    }
    $cmd = Get-Command -Name 'PowerToys.exe' -ErrorAction SilentlyContinue
    if ($cmd) { return (Split-Path -Parent $cmd.Source) }
    return ''
}

Export-ModuleMember -Function @(
    'Get-UtilityToolCategories',
    'Test-UtilityToolDefinition',
    'Get-UtilityCatalog',
    'Get-SysinternalsStatus',
    'Get-SysinternalsToolPath',
    'Get-PowerToysInstallPath'
)
