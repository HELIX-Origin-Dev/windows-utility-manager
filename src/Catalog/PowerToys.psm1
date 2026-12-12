Set-StrictMode -Version Latest

<#
    PowerToys pack (optional; only when PowerToys is installed).
    Per-module mapping (same rule as Sysinternals): most modules are hosted
    by the PowerToys runner and configured in Settings, so each module gets
    a Settings entry; only documented standalone/CLI entry points get their
    own executable entries. Engine/host-handler exes (KeyboardManagerEngine,
    FancyZones engine, preview handlers) are never launch entries.

    Detection/install resolution is via Get-PowerToysInstallPath
    (Catalog.psm1): %ProgramFiles%\PowerToys, %LOCALAPPDATA%\Programs\PowerToys,
    or %LOCALAPPDATA%\PowerToys.
#>

function New-PtTool {
    param(
        [string]$Id,
        [string]$Name,
        [string]$Type,
        [string]$Target,
        [string]$Risk,
        [bool]$Admin,
        [string]$Description,
        [string]$Notes = ''
    )
    return [pscustomobject]@{
        Id = $Id; Name = $Name; Category = 'powertoys'
        Description = $Description; ActionType = $Type; Target = $Target
        RequiresAdmin = $Admin; Risk = $Risk; Notes = $Notes
    }
}

function Get-PowerToysTools {
    [CmdletBinding()]
    param()

    $tools = New-Object System.Collections.Generic.List[psobject]

    $tools.Add((New-PtTool -Id 'install-powertoys' -Name 'Install PowerToys (opt-in)' -Type 'Command' -Target 'winget install --id Microsoft.PowerToys --exact --source winget --accept-package-agreements --accept-source-agreements' -Risk 'Caution' -Admin $false -Description 'Opt-in only: installs Microsoft PowerToys via winget (per-user or machine-wide per installer).' -Notes 'Never auto-run; explicit user choice only.'))
    $tools.Add((New-PtTool -Id 'powertoys-settings' -Name 'PowerToys Settings' -Type 'GuiTool' -Target 'PowerToys.Settings.exe' -Risk 'Safe' -Admin $false -Description 'PowerToys Settings hub for all modules.'))
    $tools.Add((New-PtTool -Id 'powertoys-run' -Name 'PowerToys Run' -Type 'GuiTool' -Target 'PowerToys.PowerLauncher.exe' -Risk 'Safe' -Admin $false -Description 'PowerToys Run launcher (Alt+Space by default).'))

    # One Settings entry per module (hosted by the runner; configure there).
    $modules = @(
        @{ Slug = 'advanced-paste'; Name = 'Advanced Paste' },
        @{ Slug = 'always-on-top'; Name = 'Always on Top' },
        @{ Slug = 'awake'; Name = 'Awake' },
        @{ Slug = 'color-picker'; Name = 'Color Picker' },
        @{ Slug = 'command-not-found'; Name = 'Command Not Found' },
        @{ Slug = 'command-palette'; Name = 'Command Palette' },
        @{ Slug = 'crop-and-lock'; Name = 'Crop and Lock' },
        @{ Slug = 'environment-variables'; Name = 'Environment Variables' },
        @{ Slug = 'fancy-zones'; Name = 'FancyZones' },
        @{ Slug = 'file-explorer-addons'; Name = 'File Explorer Add-ons' },
        @{ Slug = 'file-locksmith'; Name = 'File Locksmith' },
        @{ Slug = 'grab-and-move'; Name = 'Grab And Move' },
        @{ Slug = 'hosts-file-editor'; Name = 'Hosts File Editor' },
        @{ Slug = 'image-resizer'; Name = 'Image Resizer' },
        @{ Slug = 'keyboard-manager'; Name = 'Keyboard Manager' },
        @{ Slug = 'light-switch'; Name = 'Light Switch' },
        @{ Slug = 'mouse-utilities'; Name = 'Mouse Utilities' },
        @{ Slug = 'mouse-without-borders'; Name = 'Mouse Without Borders' },
        @{ Slug = 'new-plus'; Name = 'New+' },
        @{ Slug = 'peek'; Name = 'Peek' },
        @{ Slug = 'powerdisplay'; Name = 'PowerDisplay' },
        @{ Slug = 'power-rename'; Name = 'PowerRename' },
        @{ Slug = 'quick-accent'; Name = 'Quick Accent' },
        @{ Slug = 'registry-preview'; Name = 'Registry Preview' },
        @{ Slug = 'screen-ruler'; Name = 'Screen Ruler' },
        @{ Slug = 'shortcut-guide'; Name = 'Shortcut Guide' },
        @{ Slug = 'text-extractor'; Name = 'Text Extractor' },
        @{ Slug = 'video-conference'; Name = 'Video Conference' },
        @{ Slug = 'powertoys-zoomit'; Name = 'ZoomIt (PowerToys)' }
    )
    foreach ($module in $modules) {
        $tools.Add((New-PtTool -Id "powertoys-$($module.Slug)" -Name "$($module.Name) (Settings)" -Type 'GuiTool' -Target 'PowerToys.Settings.exe' -Risk 'Safe' -Admin $false -Description "Open PowerToys Settings for $($module.Name) (hosted by the PowerToys runner)." -Notes 'Module settings page; enable/configure in Settings.'))
    }

    # Documented standalone / CLI entry points.
    $tools.Add((New-PtTool -Id 'powertoys-awake-standalone' -Name 'Awake (standalone)' -Type 'Command' -Target 'PowerToys.Awake.exe' -Risk 'Safe' -Admin $false -Description 'Run Awake standalone with command-line options to keep the PC awake.'))
    $tools.Add((New-PtTool -Id 'powertoys-peek-standalone' -Name 'Peek (standalone)' -Type 'GuiTool' -Target 'WinUI3Apps\PowerToys.Peek.UI.exe' -Risk 'Safe' -Admin $false -Description 'Peek file/folder preview (pass a path; runner Phase 2).'))
    $tools.Add((New-PtTool -Id 'powertoys-image-resizer-cli' -Name 'Image Resizer CLI' -Type 'Command' -Target 'PowerToys.ImageResizerCLI.exe' -Risk 'Safe' -Admin $false -Description 'Resize images from the command line using Image Resizer presets.'))
    $tools.Add((New-PtTool -Id 'powertoys-file-locksmith-cli' -Name 'File Locksmith CLI' -Type 'Command' -Target 'PowerToys.FileLocksmith.CLI.exe' -Risk 'Safe' -Admin $false -Description 'Find which processes lock a file/folder from the command line.'))
    $tools.Add((New-PtTool -Id 'powertoys-fancyzones-cli' -Name 'FancyZones CLI' -Type 'Command' -Target 'PowerToys.FancyZones.CLI.exe' -Risk 'Safe' -Admin $false -Description 'List/apply FancyZones layouts (requires FancyZones running).'))
    $tools.Add((New-PtTool -Id 'powertoys-fancyzones-editor' -Name 'FancyZones Editor' -Type 'GuiTool' -Target 'PowerToys.FancyZonesEditor.exe' -Risk 'Safe' -Admin $false -Description 'FancyZones layout editor.'))
    $tools.Add((New-PtTool -Id 'powertoys-advanced-paste-cli' -Name 'Advanced Paste CLI' -Type 'Command' -Target 'PowerToys.AdvancedPaste.CLI.exe' -Risk 'Safe' -Admin $false -Description 'Convert clipboard text/images/media (AI actions need a configured provider).'))
    $tools.Add((New-PtTool -Id 'powertoys-dsc' -Name 'PowerToys DSC' -Type 'Command' -Target 'PowerToys.DSC.exe' -Risk 'Caution' -Admin $false -Description 'Read/test/apply PowerToys DSC configuration.'))
    $tools.Add((New-PtTool -Id 'powertoys-settings-runner' -Name 'PowerToys Runner' -Type 'GuiTool' -Target 'PowerToys.exe' -Risk 'Safe' -Admin $false -Description 'PowerToys runner (starts/restarts the module host).'))

    $ptInstall = @($tools | Where-Object { $_.Id -eq 'install-powertoys' } | Select-Object -First 1)[0]
    $ptInstall | Add-Member -NotePropertyName 'InstallLocationDefault' -NotePropertyValue '%ProgramFiles%\PowerToys' -Force
    $ptInstall | Add-Member -NotePropertyName 'SupportsCustomLocation' -NotePropertyValue $true -Force

    return @($tools.ToArray())
}

Export-ModuleMember -Function @('Get-PowerToysTools')
