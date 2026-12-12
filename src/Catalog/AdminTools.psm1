Set-StrictMode -Version Latest

# Quick Admin Tools pack: GUI launchers for built-in admin consoles.
# MMC snap-ins launch via their .msc targets (resolved from System32).

function New-AdminTool {
    param([string]$Id, [string]$Name, [string]$Target, [string]$Risk, [string]$Description, [string]$Arguments = '', [string]$Notes = '')
    $tool = [pscustomobject]@{
        Id = $Id; Name = $Name; Category = 'admin'
        Description = $Description; ActionType = 'GuiTool'; Target = $Target
        RequiresAdmin = $false; Risk = $Risk; Notes = $Notes
    }
    if ($Arguments) { $tool | Add-Member -NotePropertyName 'Arguments' -NotePropertyValue $Arguments }
    return $tool
}

function Get-AdminTools {
    [CmdletBinding()]
    param()

    return @(
        (New-AdminTool -Id 'task-manager' -Name 'Task Manager' -Target 'taskmgr.exe' -Risk 'Safe' -Description 'Task Manager (processes, performance, startup apps).'),
        (New-AdminTool -Id 'event-viewer' -Name 'Event Viewer' -Target 'eventvwr.exe' -Risk 'Safe' -Description 'Windows Event Viewer logs.'),
        (New-AdminTool -Id 'disk-management' -Name 'Disk Management' -Target 'diskmgmt.msc' -Risk 'Caution' -Description 'Disk Management console (volumes/partitions; changes can destroy data).'),
        (New-AdminTool -Id 'services' -Name 'Services' -Target 'services.msc' -Risk 'Caution' -Description 'Services management console.'),
        (New-AdminTool -Id 'computer-management' -Name 'Computer Management' -Target 'compmgmt.msc' -Risk 'Safe' -Description 'Computer Management console (local users, devices, storage, event viewer).'),
        (New-AdminTool -Id 'device-manager' -Name 'Device Manager' -Target 'devmgmt.msc' -Risk 'Safe' -Description 'Hardware device management.'),
        (New-AdminTool -Id 'shared-folders' -Name 'Shared Folders' -Target 'fsmgmt.msc' -Risk 'Safe' -Description 'Shared folders and open files management.'),
        (New-AdminTool -Id 'local-users-groups' -Name 'Local Users and Groups' -Target 'lusrmgr.msc' -Risk 'Caution' -Description 'Local Users and Groups console.' -Notes 'Not available on Home edition.'),
        (New-AdminTool -Id 'task-scheduler' -Name 'Task Scheduler' -Target 'taskschd.msc' -Risk 'Caution' -Description 'Task Scheduler library and history.'),
        (New-AdminTool -Id 'registry-editor' -Name 'Registry Editor' -Target 'regedit.exe' -Risk 'Caution' -Description 'Registry Editor (regedit). Editing the registry can break the system.'),
        (New-AdminTool -Id 'resource-monitor' -Name 'Resource Monitor' -Target 'resmon.exe' -Risk 'Safe' -Description 'Resource Monitor (CPU/memory/disk/network usage).'),
        (New-AdminTool -Id 'performance-monitor' -Name 'Performance Monitor' -Target 'perfmon.exe' -Risk 'Safe' -Description 'Performance Monitor counters.'),
        (New-AdminTool -Id 'group-policy-editor' -Name 'Group Policy Editor' -Target 'gpedit.msc' -Risk 'Caution' -Description 'Local Group Policy Editor.' -Notes 'Not available on Home edition.'),
        (New-AdminTool -Id 'firewall-advanced' -Name 'Windows Firewall (Advanced)' -Target 'wf.msc' -Risk 'Caution' -Description 'Windows Defender Firewall with Advanced Security console.')
    )
}

Export-ModuleMember -Function @('Get-AdminTools')
