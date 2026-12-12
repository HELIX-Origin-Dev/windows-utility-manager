Set-StrictMode -Version Latest

# System Repair pack (DISM/SFC/Windows Update). Admin tier throughout;
# RestoreHealth/Scannow are long-running repairs, preview before confirm.

function New-RepairTool {
    param([string]$Id, [string]$Name, [string]$Type, [string]$Target, [string]$Risk, [bool]$Admin, [string]$Description, [string]$Arguments = '', [string]$Notes = '', [string]$WhatIfText = '')
    $tool = [pscustomobject]@{
        Id = $Id; Name = $Name; Category = 'repair'
        Description = $Description; ActionType = $Type; Target = $Target
        RequiresAdmin = $Admin; Risk = $Risk; Notes = $Notes
    }
    if ($Arguments) { $tool | Add-Member -NotePropertyName 'Arguments' -NotePropertyValue $Arguments }
    if ($WhatIfText) { $tool | Add-Member -NotePropertyName 'WhatIfText' -NotePropertyValue $WhatIfText }
    return $tool
}

function Get-RepairTools {
    [CmdletBinding()]
    param()

    return @(
        (New-RepairTool -Id 'dism-check-health' -Name 'DISM Check Health' -Type 'Command' -Target 'dism.exe' -Arguments '/Online /Cleanup-Image /CheckHealth' -Risk 'Safe' -Admin $true -Description 'Check whether the component store is marked corrupt (quick flag check).'),
        (New-RepairTool -Id 'dism-scan-health' -Name 'DISM Scan Health' -Type 'Command' -Target 'dism.exe' -Arguments '/Online /Cleanup-Image /ScanHealth' -Risk 'Caution' -Admin $true -Description 'Full component-store corruption scan (can take minutes).'),
        (New-RepairTool -Id 'dism-restore-health' -Name 'DISM Restore Health' -Type 'Command' -Target 'dism.exe' -Arguments '/Online /Cleanup-Image /RestoreHealth' -Risk 'Caution' -Admin $true -Description 'Repair the component store using Windows Update (can take a long time).'),
        (New-RepairTool -Id 'sfc-verifyonly' -Name 'SFC Verify Only' -Type 'Command' -Target 'sfc.exe' -Arguments '/verifyonly' -Risk 'Safe' -Admin $true -Description 'Verify system file integrity without repairing.'),
        (New-RepairTool -Id 'sfc-scan' -Name 'SFC Scan and Repair' -Type 'Command' -Target 'sfc.exe' -Arguments '/scannow' -Risk 'Caution' -Admin $true -Description 'Scan and repair protected system files (run after DISM RestoreHealth).'),
        (New-RepairTool -Id 'component-store-cleanup' -Name 'Component Store Cleanup' -Type 'Command' -Target 'dism.exe' -Arguments '/Online /Cleanup-Image /StartComponentCleanup' -Risk 'Caution' -Admin $true -Description 'StartComponentCleanup: superseded updates removed; rollback to old updates no longer possible.'),
        (New-RepairTool -Id 'windows-update-reset' -Name 'Reset Windows Update' -Type 'Script' -Target 'Stop-Service wuauserv,bits -Force; Rename-Item "$env:SystemRoot\SoftwareDistribution" "$env:SystemRoot\SoftwareDistribution.old" -Force; Start-Service wuauserv,bits' -Risk 'Destructive' -Admin $true -Description 'Stop update services, rename SoftwareDistribution to .old, restart services.' -WhatIfText 'Preview: stops wuauserv/bits, renames %SystemRoot%\SoftwareDistribution to SoftwareDistribution.old, restarts services.' -Notes 'Classic stuck-update reset; update history download cache is rebuilt afterwards.')
    )
}

Export-ModuleMember -Function @('Get-RepairTools')
