Set-StrictMode -Version Latest

# Network & NetOps pack.

function New-NetworkTool {
    param([string]$Id, [string]$Name, [string]$Type, [string]$Target, [string]$Risk, [bool]$Admin, [string]$Description, [string]$Arguments = '', [string]$Notes = '')
    $tool = [pscustomobject]@{
        Id = $Id; Name = $Name; Category = 'network'
        Description = $Description; ActionType = $Type; Target = $Target
        RequiresAdmin = $Admin; Risk = $Risk; Notes = $Notes
    }
    if ($Arguments) { $tool | Add-Member -NotePropertyName 'Arguments' -NotePropertyValue $Arguments }
    return $tool
}

function Get-NetworkTools {
    [CmdletBinding()]
    param()

    return @(
        (New-NetworkTool -Id 'flush-dns' -Name 'Flush DNS' -Type 'Command' -Target 'ipconfig.exe' -Arguments '/flushdns' -Risk 'Safe' -Admin $false -Description 'Flush the DNS resolver cache.'),
        (New-NetworkTool -Id 'renew-ip' -Name 'Renew IP Address' -Type 'Command' -Target 'ipconfig.exe' -Arguments '/renew' -Risk 'Safe' -Admin $false -Description 'Renew DHCP lease for all adapters.'),
        (New-NetworkTool -Id 'release-ip' -Name 'Release IP Address' -Type 'Command' -Target 'ipconfig.exe' -Arguments '/release' -Risk 'Caution' -Admin $false -Description 'Release DHCP leases (connectivity drops until renew).'),
        (New-NetworkTool -Id 'reset-winsock' -Name 'Reset Winsock' -Type 'Command' -Target 'netsh.exe' -Arguments 'winsock reset' -Risk 'Caution' -Admin $true -Description 'Reset Winsock catalog (reboot usually required).'),
        (New-NetworkTool -Id 'reset-tcpip' -Name 'Reset TCP/IP Stack' -Type 'Command' -Target 'netsh.exe' -Arguments 'int ip reset' -Risk 'Caution' -Admin $true -Description 'Reset TCP/IP stack to defaults (reboot usually required).'),
        (New-NetworkTool -Id 'adapter-info' -Name 'Adapter Info' -Type 'Script' -Target 'Get-NetAdapter | Format-Table Name,InterfaceDescription,Status,LinkSpeed -AutoSize' -Risk 'Safe' -Admin $false -Description 'Network adapters with status and link speed.'),
        (New-NetworkTool -Id 'port-listening' -Name 'Listening Ports' -Type 'Script' -Target 'Get-NetTCPConnection -State Listen | Sort-Object LocalPort | Select-Object LocalAddress,LocalPort,OwningProcess | Format-Table -AutoSize' -Risk 'Safe' -Admin $false -Description 'TCP ports in LISTEN state with owning processes.'),
        (New-NetworkTool -Id 'ping-test' -Name 'Ping Test (loopback)' -Type 'Command' -Target 'ping.exe' -Arguments '127.0.0.1 -n 4' -Risk 'Safe' -Admin $false -Description 'Ping loopback four times as a stack sanity check.'),
        (New-NetworkTool -Id 'wifi-profiles' -Name 'Wi-Fi Profiles' -Type 'Command' -Target 'netsh.exe' -Arguments 'wlan show profiles' -Risk 'Safe' -Admin $false -Description 'Saved Wi-Fi network profiles.'),
        (New-NetworkTool -Id 'hosts-file' -Name 'Edit Hosts File' -Type 'GuiTool' -Target 'notepad.exe' -Arguments '%SystemRoot%\System32\drivers\etc\hosts' -Risk 'Caution' -Admin $true -Description 'Open the hosts file in Notepad for editing (saving requires elevation).')
    )
}

Export-ModuleMember -Function @('Get-NetworkTools')
