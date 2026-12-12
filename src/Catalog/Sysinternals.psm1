Set-StrictMode -Version Latest

<#
    Sysinternals suite pack (optional; only when the suite is detected).
    Every Sysinternals utility is mapped individually: Id, display name,
    base executable (resolved via Get-SysinternalsToolPath: suite folder,
    then 64-bit variant, then PATH alias), GUI vs command action, risk tier,
    and admin requirement. Descriptions follow the official Sysinternals
    downloads index (learn.microsoft.com/sysinternals/downloads).
#>

function New-SysTool {
    param(
        [string]$Id,
        [string]$Name,
        [string]$Exe,
        [string]$Type,
        [string]$Risk,
        [bool]$Admin,
        [string]$Description,
        [string]$Notes = ''
    )
    return [pscustomobject]@{
        Id = $Id; Name = $Name; Category = 'sysinternals'
        Description = $Description; ActionType = $Type; Target = $Exe
        RequiresAdmin = $Admin; Risk = $Risk; Notes = $Notes
    }
}

function Get-SysinternalsTools {
    [CmdletBinding()]
    param()

    $tools = @(
        (New-SysTool -Id 'sysinternals-install' -Name 'Install Sysinternals Suite (opt-in)' -Exe 'winget install --id Microsoft.Sysinternals.Suite --exact --accept-package-agreements --accept-source-agreements' -Type 'Command' -Risk 'Caution' -Admin $false -Description 'Opt-in only: installs the Sysinternals Suite via winget (registers tools on PATH). Zip fallback: download.sysinternals.com/files/SysinternalsSuite.zip extracted to the configured/local Tools folder.' -Notes 'Never auto-run; explicit user choice only. -WhatIfText shows the winget command.'),

        (New-SysTool -Id 'accesschk' -Name 'AccessChk' -Exe 'accesschk' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Effective permissions on files, Registry keys, services, processes, kernel objects.'),
        (New-SysTool -Id 'accessenum' -Name 'AccessEnum' -Exe 'AccessEnum' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'Shows who has what access to directories, files and Registry keys.'),
        (New-SysTool -Id 'adexplorer' -Name 'AD Explorer' -Exe 'ADExplorer' -Type 'GuiTool' -Risk 'Caution' -Admin $false -Description 'Active Directory viewer and editor.'),
        (New-SysTool -Id 'adinsight' -Name 'ADInsight' -Exe 'ADInsight' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'LDAP real-time monitoring for AD client troubleshooting.'),
        (New-SysTool -Id 'adrestore' -Name 'AdRestore' -Exe 'adrestore' -Type 'Command' -Risk 'Caution' -Admin $true -Description 'Undelete Active Directory objects.'),
        (New-SysTool -Id 'autologon' -Name 'Autologon' -Exe 'Autologon' -Type 'GuiTool' -Risk 'Caution' -Admin $true -Description 'Bypass password screen during logon (stores password).'),
        (New-SysTool -Id 'autoruns' -Name 'Autoruns' -Exe 'Autoruns' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'See what programs start automatically at boot/logon and where.'),
        (New-SysTool -Id 'autorunsc' -Name 'Autoruns (console)' -Exe 'autorunsc' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Auto-start entries, command-line variant of Autoruns.'),
        (New-SysTool -Id 'bginfo' -Name 'BgInfo' -Exe 'BgInfo' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'Desktop backgrounds with system information (IP, name, adapters).'),
        (New-SysTool -Id 'cacheset' -Name 'CacheSet' -Exe 'Cacheset' -Type 'GuiTool' -Risk 'Caution' -Admin $true -Description 'Control the Cache Manager working set size.'),
        (New-SysTool -Id 'clockres' -Name 'ClockRes' -Exe 'Clockres' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'System clock / timer resolution.'),
        (New-SysTool -Id 'contig' -Name 'Contig' -Exe 'Contig' -Type 'Command' -Risk 'Caution' -Admin $false -Description 'Defragment/optimize individual files or create contiguous files.'),
        (New-SysTool -Id 'coreinfo' -Name 'Coreinfo' -Exe 'Coreinfo' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Logical-to-physical processor, NUMA, socket and cache mapping.'),
        (New-SysTool -Id 'cpustres' -Name 'CPUSTRES' -Exe 'CPUSTRES' -Type 'GuiTool' -Risk 'Caution' -Admin $false -Description 'Stress all CPUs (heat/power testing).'),
        (New-SysTool -Id 'ctrl2cap' -Name 'Ctrl2Cap' -Exe 'ctrl2cap' -Type 'Command' -Risk 'Caution' -Admin $true -Description 'Remap Caps Lock to Ctrl (keyboard driver).'),
        (New-SysTool -Id 'debugview' -Name 'DebugView' -Exe 'Dbgview' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'View DbgPrint/OutputDebugString traffic locally or over the network.'),
        (New-SysTool -Id 'desktops' -Name 'Desktops' -Exe 'Desktops' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'Up to four virtual desktops with tray interface and hotkeys.'),
        (New-SysTool -Id 'disk2vhd' -Name 'Disk2vhd' -Exe 'disk2vhd' -Type 'GuiTool' -Risk 'Caution' -Admin $true -Description 'Physical-to-virtual disk imaging (VHD/VHDX).'),
        (New-SysTool -Id 'diskext' -Name 'DiskExt' -Exe 'diskext' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Volume disk mappings.'),
        (New-SysTool -Id 'diskmon' -Name 'DiskMon' -Exe 'Diskmon' -Type 'GuiTool' -Risk 'Safe' -Admin $true -Description 'Capture hard-disk activity (driver).'),
        (New-SysTool -Id 'diskview' -Name 'DiskView' -Exe 'DiskView' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'Graphical disk sector utility.'),
        (New-SysTool -Id 'du' -Name 'Disk Usage (DU)' -Exe 'du' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Disk usage by directory.'),
        (New-SysTool -Id 'efsdump' -Name 'EFSDump' -Exe 'efsdump' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Information for encrypted (EFS) files.'),
        (New-SysTool -Id 'findlinks' -Name 'FindLinks' -Exe 'FindLinks' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'File index and hard links for the specified file.'),
        (New-SysTool -Id 'handle' -Name 'Handle' -Exe 'handle' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'What files are open by which processes.'),
        (New-SysTool -Id 'hex2dec' -Name 'Hex2Dec' -Exe 'hex2dec' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Convert hex to decimal and vice versa.'),
        (New-SysTool -Id 'junction' -Name 'Junction' -Exe 'junction' -Type 'Command' -Risk 'Caution' -Admin $false -Description 'Create/list NTFS junctions and symbolic links.'),
        (New-SysTool -Id 'ldmdump' -Name 'LDMDump' -Exe 'ldmdump' -Type 'Command' -Risk 'Caution' -Admin $true -Description 'Dump the Logical Disk Manager on-disk database.'),
        (New-SysTool -Id 'listdlls' -Name 'ListDLLs' -Exe 'Listdlls' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Loaded DLLs with paths and version numbers.'),
        (New-SysTool -Id 'livekd' -Name 'LiveKd' -Exe 'livekd' -Type 'Command' -Risk 'Caution' -Admin $true -Description 'Examine a live system with Microsoft kernel debuggers.'),
        (New-SysTool -Id 'loadorder' -Name 'LoadOrder' -Exe 'LoadOrd' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'Order in which devices are loaded. Console variant: LoadOrdC.exe.'),
        (New-SysTool -Id 'loadordc' -Name 'LoadOrder (console)' -Exe 'LoadOrdC' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Device load order, command-line variant.'),
        (New-SysTool -Id 'logonsessions' -Name 'LogonSessions' -Exe 'logonsessions' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Active logon sessions on a system.'),
        (New-SysTool -Id 'movefile' -Name 'MoveFile' -Exe 'movefile' -Type 'Command' -Risk 'Caution' -Admin $true -Description 'Schedule move/delete commands for the next reboot.'),
        (New-SysTool -Id 'notmyfault' -Name 'NotMyFault' -Exe 'notmyfault' -Type 'GuiTool' -Risk 'Destructive' -Admin $true -Description 'Crash, hang, and leak kernel memory by design. Support/testing only.'),
        (New-SysTool -Id 'notmyfaultc' -Name 'NotMyFault (console)' -Exe 'notmyfaultc' -Type 'Command' -Risk 'Destructive' -Admin $true -Description 'Console variant of NotMyFault.'),
        (New-SysTool -Id 'ntfsinfo' -Name 'NTFSInfo' -Exe 'ntfsinfo' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Detailed NTFS volume and MFT information.'),
        (New-SysTool -Id 'pendmoves' -Name 'PendMoves' -Exe 'pendmoves' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Rename/delete commands queued for the next boot.'),
        (New-SysTool -Id 'pipelist' -Name 'PipeList' -Exe 'pipelist' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Named pipes with max/active instance counts.'),
        (New-SysTool -Id 'portmon' -Name 'PortMon' -Exe 'portmon' -Type 'GuiTool' -Risk 'Safe' -Admin $true -Description 'Serial/parallel port activity monitor (driver).'),
        (New-SysTool -Id 'procdump' -Name 'ProcDump' -Exe 'procdump' -Type 'Command' -Risk 'Caution' -Admin $false -Description 'Capture process dumps for CPU spikes, hangs, exceptions.'),
        (New-SysTool -Id 'process-explorer' -Name 'Process Explorer' -Exe 'procexp' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'Process explorer: handles, DLLs, ownership (full data when elevated).'),
        (New-SysTool -Id 'process-monitor' -Name 'Process Monitor' -Exe 'Procmon' -Type 'GuiTool' -Risk 'Safe' -Admin $true -Description 'Real-time file/Registry/process/thread/DLL activity (driver).'),
        (New-SysTool -Id 'psexec' -Name 'PsExec' -Exe 'PsExec' -Type 'Command' -Risk 'Caution' -Admin $true -Description 'Execute processes on remote systems.'),
        (New-SysTool -Id 'psfile' -Name 'PsFile' -Exe 'psfile' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Files opened remotely.'),
        (New-SysTool -Id 'psgetsid' -Name 'PsGetSid' -Exe 'PsGetsid' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'SID of a computer or user.'),
        (New-SysTool -Id 'psinfo' -Name 'PsInfo' -Exe 'PsInfo' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Information about a system.'),
        (New-SysTool -Id 'pskill' -Name 'PsKill' -Exe 'pskill' -Type 'Command' -Risk 'Caution' -Admin $false -Description 'Terminate local or remote processes.'),
        (New-SysTool -Id 'pslist' -Name 'PsList' -Exe 'pslist' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Information about processes and threads.'),
        (New-SysTool -Id 'psloggedon' -Name 'PsLoggedOn' -Exe 'PsLoggedOn' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Users logged on to a system.'),
        (New-SysTool -Id 'psloglist' -Name 'PsLogList' -Exe 'psloglist' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Dump event-log records.'),
        (New-SysTool -Id 'pspasswd' -Name 'PsPasswd' -Exe 'pspasswd' -Type 'Command' -Risk 'Caution' -Admin $true -Description 'Change account passwords (local/remote).'),
        (New-SysTool -Id 'psping' -Name 'PsPing' -Exe 'psping' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Measure network performance.'),
        (New-SysTool -Id 'psservice' -Name 'PsService' -Exe 'PsService' -Type 'Command' -Risk 'Caution' -Admin $false -Description 'View and control services.'),
        (New-SysTool -Id 'psshutdown' -Name 'PsShutdown' -Exe 'psshutdown' -Type 'Command' -Risk 'Caution' -Admin $true -Description 'Shut down and optionally reboot a computer.'),
        (New-SysTool -Id 'pssuspend' -Name 'PsSuspend' -Exe 'pssuspend' -Type 'Command' -Risk 'Caution' -Admin $false -Description 'Suspend and resume processes.'),
        (New-SysTool -Id 'rammap' -Name 'RAMMap' -Exe 'RAMMap' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'Physical memory usage analysis.'),
        (New-SysTool -Id 'rdcman' -Name 'RDCMan' -Exe 'RDCMan' -Type 'GuiTool' -Risk 'Caution' -Admin $false -Description 'Manage multiple remote-desktop connections.'),
        (New-SysTool -Id 'regdelnull' -Name 'RegDelNull' -Exe 'RegDelNull' -Type 'Command' -Risk 'Caution' -Admin $true -Description 'Delete Registry keys containing embedded null characters.'),
        (New-SysTool -Id 'regjump' -Name 'RegJump' -Exe 'regjump' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'Jump Regedit to the specified registry path.'),
        (New-SysTool -Id 'ru' -Name 'Registry Usage (RU)' -Exe 'ru' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Registry space usage for the specified key.'),
        (New-SysTool -Id 'sdelete' -Name 'SDelete' -Exe 'sdelete' -Type 'Command' -Risk 'Destructive' -Admin $true -Description 'Securely overwrite sensitive files / cleanse free space (DoD-style).'),
        (New-SysTool -Id 'shareenum' -Name 'ShareEnum' -Exe 'ShareEnum' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'Scan network shares and view their security settings.'),
        (New-SysTool -Id 'shellrunas' -Name 'ShellRunas' -Exe 'ShellRunas' -Type 'GuiTool' -Risk 'Caution' -Admin $false -Description 'Launch programs as a different user (shell menu).'),
        (New-SysTool -Id 'sigcheck' -Name 'Sigcheck' -Exe 'sigcheck' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'File version information and digital-signature verification.'),
        (New-SysTool -Id 'streams' -Name 'Streams' -Exe 'streams' -Type 'Command' -Risk 'Safe' -Admin $true -Description 'Reveal NTFS alternate data streams.'),
        (New-SysTool -Id 'strings' -Name 'Strings' -Exe 'strings' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Search ANSI/Unicode strings in binary images.'),
        (New-SysTool -Id 'sync' -Name 'Sync' -Exe 'sync' -Type 'Command' -Risk 'Caution' -Admin $true -Description 'Flush cached data to disk.'),
        (New-SysTool -Id 'sysmon' -Name 'Sysmon' -Exe 'Sysmon' -Type 'Command' -Risk 'Caution' -Admin $true -Description 'Install/configure Sysmon event-log monitoring (service).'),
        (New-SysTool -Id 'tcpview' -Name 'TCPView' -Exe 'tcpview' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'Active socket viewer (GUI).'),
        (New-SysTool -Id 'tcpvcon' -Name 'TcpVcon' -Exe 'tcpvcon' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'Active socket viewer (console).'),
        (New-SysTool -Id 'testlimit' -Name 'TestLimit' -Exe 'Testlimit' -Type 'GuiTool' -Risk 'Caution' -Admin $false -Description 'Allocate memory/handles until limits are reached (stress testing).'),
        (New-SysTool -Id 'vmmap' -Name 'VMMap' -Exe 'vmmap' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'Process virtual/physical memory analysis.'),
        (New-SysTool -Id 'volumeid' -Name 'VolumeID' -Exe 'Volumeid' -Type 'Command' -Risk 'Caution' -Admin $true -Description 'Set volume ID (serial number) of FAT/NTFS drives.'),
        (New-SysTool -Id 'whois' -Name 'Whois' -Exe 'whois' -Type 'Command' -Risk 'Safe' -Admin $false -Description 'See who owns an Internet address.'),
        (New-SysTool -Id 'winobj' -Name 'WinObj' -Exe 'Winobj' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'Object Manager namespace viewer.'),
        (New-SysTool -Id 'zoomit' -Name 'ZoomIt' -Exe 'ZoomIt' -Type 'GuiTool' -Risk 'Safe' -Admin $false -Description 'Presentation zoom and drawing overlay.')
    )

    $installTool = @($tools | Where-Object { $_.Id -eq 'sysinternals-install' } | Select-Object -First 1)[0]
    $installTool | Add-Member -NotePropertyName 'InstallLocationDefault' -NotePropertyValue 'C:\Sysinternals' -Force
    $installTool | Add-Member -NotePropertyName 'SupportsCustomLocation' -NotePropertyValue $true -Force

    return $tools
}

Export-ModuleMember -Function @('Get-SysinternalsTools')
