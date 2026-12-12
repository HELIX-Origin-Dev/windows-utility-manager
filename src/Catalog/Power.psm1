Set-StrictMode -Version Latest

# Power & Boot pack. Reboot tools are Destructive tier by design.

function New-PowerTool {
    param([string]$Id, [string]$Name, [string]$Type, [string]$Target, [string]$Risk, [bool]$Admin, [string]$Description, [string]$Arguments = '', [string]$Notes = '')
    $tool = [pscustomobject]@{
        Id = $Id; Name = $Name; Category = 'power'
        Description = $Description; ActionType = $Type; Target = $Target
        RequiresAdmin = $Admin; Risk = $Risk; Notes = $Notes
    }
    if ($Arguments) { $tool | Add-Member -NotePropertyName 'Arguments' -NotePropertyValue $Arguments }
    return $tool
}

function Get-PowerTools {
    [CmdletBinding()]
    param()

    return @(
        (New-PowerTool -Id 'power-plans' -Name 'Power Plans' -Type 'Command' -Target 'powercfg.exe' -Arguments '/list' -Risk 'Safe' -Admin $false -Description 'List available power schemes.'),
        (New-PowerTool -Id 'battery-report' -Name 'Battery Report' -Type 'Command' -Target 'powercfg.exe' -Arguments '/batteryreport' -Risk 'Safe' -Admin $false -Description 'Generate battery health report (battery-report.html in current folder).'),
        (New-PowerTool -Id 'sleep-study' -Name 'Sleep Study' -Type 'Command' -Target 'powercfg.exe' -Arguments '/sleepstudy' -Risk 'Caution' -Admin $true -Description 'Generate Modern Standby sleep study report.'),
        (New-PowerTool -Id 'energy-report' -Name 'Energy Report' -Type 'Command' -Target 'powercfg.exe' -Arguments '/energy' -Risk 'Caution' -Admin $true -Description 'Generate energy diagnostics report (60-second trace; writes energy-report.html).'),
        (New-PowerTool -Id 'hibernate-on' -Name 'Enable Hibernation' -Type 'Command' -Target 'powercfg.exe' -Arguments '/hibernate on' -Risk 'Caution' -Admin $true -Description 'Enable hibernation (creates hiberfil.sys).'),
        (New-PowerTool -Id 'hibernate-off' -Name 'Disable Hibernation' -Type 'Command' -Target 'powercfg.exe' -Arguments '/hibernate off' -Risk 'Caution' -Admin $true -Description 'Disable hibernation (removes hiberfil.sys).'),
        (New-PowerTool -Id 'gpu-driver-restart' -Name 'Restart GPU Driver' -Type 'Script' -Target 'Get-PnpDevice -Class Display -ErrorAction Stop | Where-Object Status -eq OK | ForEach-Object { Restart-PnpDevice -InstanceId $_.InstanceId -Confirm:$false }' -Risk 'Caution' -Admin $true -Description 'Restart display adapters (screen flickers/blacks briefly).' -Notes 'May fail on VMs/headless setups; unsaved display state can reset.'),
        (New-PowerTool -Id 'reboot-safe-mode' -Name 'Reboot into Safe Mode' -Type 'Script' -Target 'bcdedit /set "{current}" safeboot minimal' -Risk 'Caution' -Admin $true -Description 'Set safeboot minimal for next boot (pair with Reboot to Normal Mode).' -Notes 'Does not reboot by itself; run Reboot to Normal Mode afterwards to clear.'),
        (New-PowerTool -Id 'reboot-normal-mode' -Name 'Reboot to Normal Mode' -Type 'Script' -Target 'bcdedit /deletevalue "{current}" safeboot' -Risk 'Caution' -Admin $true -Description 'Clear the safeboot flag set by Reboot into Safe Mode.'),
        (New-PowerTool -Id 'reboot-uefi' -Name 'Reboot to UEFI Firmware' -Type 'Command' -Target 'shutdown.exe' -Arguments '/r /f /t 0 /fw' -Risk 'Destructive' -Admin $true -Description 'Immediate forced reboot into UEFI firmware settings. Save all work first.')
    )
}

Export-ModuleMember -Function @('Get-PowerTools')
