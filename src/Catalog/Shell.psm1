Set-StrictMode -Version Latest

# Shell, UI & Audio pack.

function New-ShellTool {
    param([string]$Id, [string]$Name, [string]$Type, [string]$Target, [string]$Risk, [bool]$Admin, [string]$Description, [string]$Arguments = '', [string]$Notes = '')
    $tool = [pscustomobject]@{
        Id = $Id; Name = $Name; Category = 'shell'
        Description = $Description; ActionType = $Type; Target = $Target
        RequiresAdmin = $Admin; Risk = $Risk; Notes = $Notes
    }
    if ($Arguments) { $tool | Add-Member -NotePropertyName 'Arguments' -NotePropertyValue $Arguments }
    return $tool
}

function Get-ShellTools {
    [CmdletBinding()]
    param()

    return @(
        (New-ShellTool -Id 'restart-explorer' -Name 'Restart Explorer' -Type 'Script' -Target 'Stop-Process -Name explorer -Force' -Risk 'Caution' -Admin $false -Description 'Restart the Windows shell (Explorer restarts automatically; open windows may close).'),
        (New-ShellTool -Id 'restart-start-menu' -Name 'Restart Start Menu' -Type 'Script' -Target 'Get-Process StartMenuExperienceHost -ErrorAction SilentlyContinue | Stop-Process -Force' -Risk 'Caution' -Admin $false -Description 'Restart the Start menu host process.'),
        (New-ShellTool -Id 'refresh-icon-cache' -Name 'Refresh Icon Cache' -Type 'Command' -Target 'ie4uinit.exe' -Arguments '-show' -Risk 'Safe' -Admin $false -Description 'Signal an icon cache refresh (ie4uinit -show).'),
        (New-ShellTool -Id 'restart-audio-services' -Name 'Restart Audio Services' -Type 'Script' -Target 'Restart-Service Audiosrv -Force; Restart-Service AudioEndpointBuilder -Force' -Risk 'Caution' -Admin $true -Description 'Restart Windows Audio and Audio Endpoint Builder services.'),
        (New-ShellTool -Id 'toggle-dark-mode' -Name 'Toggle Dark Mode' -Type 'Script' -Target '$k=''HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize''; $cur=(Get-ItemProperty -Path $k -Name AppsUseLightTheme).AppsUseLightTheme; Set-ItemProperty -Path $k -Name AppsUseLightTheme -Value (-not $cur); Write-Host "AppsUseLightTheme -> $(-not $cur)"' -Risk 'Caution' -Admin $false -Description 'Toggle Apps light/dark theme (HKCU Personalize AppsUseLightTheme).')
    )
}

Export-ModuleMember -Function @('Get-ShellTools')
