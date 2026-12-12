Set-StrictMode -Version Latest

# System Diagnostics pack: mostly read-only reporting (Safe tier).

function New-DiagTool {
    param([string]$Id, [string]$Name, [string]$Type, [string]$Target, [string]$Risk, [bool]$Admin, [string]$Description, [string]$Arguments = '', [string]$Notes = '')
    $tool = [pscustomobject]@{
        Id = $Id; Name = $Name; Category = 'diagnostics'
        Description = $Description; ActionType = $Type; Target = $Target
        RequiresAdmin = $Admin; Risk = $Risk; Notes = $Notes
    }
    if ($Arguments) { $tool | Add-Member -NotePropertyName 'Arguments' -NotePropertyValue $Arguments }
    return $tool
}

function Get-DiagnosticsTools {
    [CmdletBinding()]
    param()

    return @(
        (New-DiagTool -Id 'os-overview' -Name 'OS Overview' -Type 'Script' -Target 'Get-CimInstance Win32_OperatingSystem | Select-Object Caption,Version,BuildNumber,OSArchitecture,LastBootUpTime | Format-List' -Risk 'Safe' -Admin $false -Description 'Operating system version, build, architecture, last boot.'),
        (New-DiagTool -Id 'top-processes' -Name 'Top Processes' -Type 'Script' -Target 'Get-Process | Sort-Object CPU -Descending | Select-Object -First 15 Name,Id,CPU,WorkingSet64 | Format-Table -AutoSize' -Risk 'Safe' -Admin $false -Description 'Top 15 processes by total CPU time.'),
        (New-DiagTool -Id 'event-errors' -Name 'Recent System Errors' -Type 'Script' -Target "Get-WinEvent -FilterHashtable @{LogName='System';Level=2} -MaxEvents 20 -ErrorAction SilentlyContinue | Select-Object TimeCreated,Id,ProviderName,Message | Format-List" -Risk 'Safe' -Admin $false -Description 'Most recent System log errors (Event ID 1123-style triage starts here).'),
        (New-DiagTool -Id 'startup-apps' -Name 'Startup Apps' -Type 'Script' -Target 'Get-CimInstance Win32_StartupCommand | Select-Object Name,Command,Location | Format-Table -AutoSize' -Risk 'Safe' -Admin $false -Description 'Programs configured to start at logon.'),
        (New-DiagTool -Id 'driver-audit' -Name 'Driver Audit' -Type 'Script' -Target 'Get-WindowsDriver -Online -All | Select-Object Driver,ClassName,Version,Date | Format-Table -AutoSize' -Risk 'Caution' -Admin $true -Description 'Installed third-party drivers from the component store (requires elevation).'),
        (New-DiagTool -Id 'reliability-monitor' -Name 'Reliability Monitor' -Type 'GuiTool' -Target 'perfmon.exe' -Arguments '/rel' -Risk 'Safe' -Admin $false -Description 'Reliability Monitor stability history (perfmon /rel).'),
        (New-DiagTool -Id 'directx-diagnostics' -Name 'DirectX Diagnostics' -Type 'GuiTool' -Target 'dxdiag.exe' -Risk 'Safe' -Admin $false -Description 'DirectX Diagnostic Tool (dxdiag).'),
        (New-DiagTool -Id 'system-information' -Name 'System Information' -Type 'GuiTool' -Target 'msinfo32.exe' -Risk 'Safe' -Admin $false -Description 'System Information inventory (msinfo32).')
    )
}

Export-ModuleMember -Function @('Get-DiagnosticsTools')
