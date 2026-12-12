Set-StrictMode -Version Latest

# WinGet Maintenance pack: maintain already-installed packages via winget.
# (Opt-in installs of companion tools live in OptionalFeatures.psm1.)
# Requires winget.exe on PATH; runner reports unavailable instead of failing.

function New-WingetTool {
    param([string]$Id, [string]$Name, [string]$Target, [string]$Risk, [string]$Description, [string]$Arguments = '', [string]$Notes = '')
    $tool = [pscustomobject]@{
        Id = $Id; Name = $Name; Category = 'winget'
        Description = $Description; ActionType = 'Command'; Target = $Target
        RequiresAdmin = $false; Risk = $Risk; Notes = $Notes
    }
    if ($Arguments) { $tool | Add-Member -NotePropertyName 'Arguments' -NotePropertyValue $Arguments }
    return $tool
}

function Get-WingetTools {
    [CmdletBinding()]
    param()

    return @(
        (New-WingetTool -Id 'winget-list' -Name 'List Installed Packages' -Target 'winget.exe' -Arguments 'list' -Risk 'Safe' -Description 'List packages installed via winget.'),
        (New-WingetTool -Id 'winget-upgrade-available' -Name 'Available Upgrades' -Target 'winget.exe' -Arguments 'upgrade' -Risk 'Safe' -Description 'Show winget packages with upgrades available.'),
        (New-WingetTool -Id 'winget-upgrade-all' -Name 'Upgrade All Packages' -Target 'winget.exe' -Arguments 'upgrade --all --accept-package-agreements --accept-source-agreements' -Risk 'Caution' -Description 'Upgrade all winget packages (installers may prompt UAC).'),
        (New-WingetTool -Id 'winget-refresh-sources' -Name 'Refresh Sources' -Target 'winget.exe' -Arguments 'source update' -Risk 'Safe' -Description 'Refresh winget package sources.'),
        (New-WingetTool -Id 'winget-export-list' -Name 'Export Package List' -Target 'winget.exe' -Arguments 'export -o winget-export.json' -Risk 'Safe' -Description 'Export installed winget packages to winget-export.json in the current folder.'),
        (New-WingetTool -Id 'winget-environment-info' -Name 'WinGet Environment Info' -Target 'winget.exe' -Arguments '--info' -Risk 'Safe' -Description 'WinGet/App Installer diagnostics (--info).')
    )
}

Export-ModuleMember -Function @('Get-WingetTools')
