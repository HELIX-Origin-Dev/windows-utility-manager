Set-StrictMode -Version Latest

# Storage & Cleanup pack.

function New-StorageTool {
    param([string]$Id, [string]$Name, [string]$Type, [string]$Target, [string]$Risk, [bool]$Admin, [string]$Description, [string]$Arguments = '', [string]$Notes = '', [string]$WhatIfText = '')
    $tool = [pscustomobject]@{
        Id = $Id; Name = $Name; Category = 'storage'
        Description = $Description; ActionType = $Type; Target = $Target
        RequiresAdmin = $Admin; Risk = $Risk; Notes = $Notes
    }
    if ($Arguments) { $tool | Add-Member -NotePropertyName 'Arguments' -NotePropertyValue $Arguments }
    if ($WhatIfText) { $tool | Add-Member -NotePropertyName 'WhatIfText' -NotePropertyValue $WhatIfText }
    return $tool
}

function Get-StorageTools {
    [CmdletBinding()]
    param()

    return @(
        (New-StorageTool -Id 'disk-health' -Name 'Disk Health' -Type 'Script' -Target 'Get-PhysicalDisk | Select-Object FriendlyName,MediaType,HealthStatus,OperationalStatus,Size | Format-Table -AutoSize' -Risk 'Safe' -Admin $false -Description 'Physical disk health/status overview.'),
        (New-StorageTool -Id 'drive-info' -Name 'Drive Info' -Type 'Script' -Target 'Get-Volume | Select-Object DriveLetter,FileSystemLabel,FileSystem,DriveType,HealthStatus,SizeRemaining,Size | Format-Table -AutoSize' -Risk 'Safe' -Admin $false -Description 'Volumes with free/total space.'),
        (New-StorageTool -Id 'temp-cleanup' -Name 'Temp Cleanup' -Type 'Script' -Target 'Remove-Item -Path "$env:TEMP\*" -Recurse -Force -ErrorAction SilentlyContinue' -Risk 'Destructive' -Admin $false -Description 'Delete contents of the per-user TEMP folder.' -WhatIfText 'Preview: deletes everything under %TEMP% (user temp only).' -Notes 'Files in use are skipped silently.'),
        (New-StorageTool -Id 'clear-clipboard' -Name 'Clear Clipboard' -Type 'Script' -Target "Set-Clipboard -Value ''" -Risk 'Safe' -Admin $false -Description 'Empty the clipboard.'),
        (New-StorageTool -Id 'empty-recycle-bin' -Name 'Empty Recycle Bin' -Type 'Script' -Target 'Clear-RecycleBin -Force -ErrorAction SilentlyContinue' -Risk 'Destructive' -Admin $false -Description 'Permanently empty the Recycle Bin.'),
        (New-StorageTool -Id 'disk-cleanup' -Name 'Disk Cleanup' -Type 'GuiTool' -Target 'cleanmgr.exe' -Risk 'Safe' -Admin $false -Description 'Disk Cleanup wizard (cleanmgr).'),
        (New-StorageTool -Id 'storage-sense-toggle' -Name 'Toggle Storage Sense' -Type 'Script' -Target '$k=''HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy''; $cur=(Get-ItemProperty -Path $k -Name 01 -ErrorAction SilentlyContinue).01; Set-ItemProperty -Path $k -Name 01 -Value (-not $cur); Write-Host "StorageSense -> $(-not $cur)"' -Risk 'Caution' -Admin $false -Description 'Toggle Storage Sense automatic cleanup (HKCU StoragePolicy 01).'),
        (New-StorageTool -Id 'trim-status' -Name 'TRIM Status' -Type 'Command' -Target 'fsutil.exe' -Arguments 'behavior query DisableDeleteNotify' -Risk 'Safe' -Admin $false -Description 'Query TRIM (DisableDeleteNotify) state.'),
        (New-StorageTool -Id 'print-spooler-reset' -Name 'Reset Print Spooler' -Type 'Script' -Target 'Restart-Service Spooler -Force' -Risk 'Caution' -Admin $true -Description 'Restart the Print Spooler service (clears stuck jobs).')
    )
}

Export-ModuleMember -Function @('Get-StorageTools')
