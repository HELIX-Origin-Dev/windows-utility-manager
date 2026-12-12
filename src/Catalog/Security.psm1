Set-StrictMode -Version Latest

# Security & Defender pack.

function New-SecurityTool {
    param([string]$Id, [string]$Name, [string]$Type, [string]$Target, [string]$Risk, [bool]$Admin, [string]$Description, [string]$Arguments = '', [string]$Notes = '')
    $tool = [pscustomobject]@{
        Id = $Id; Name = $Name; Category = 'security'
        Description = $Description; ActionType = $Type; Target = $Target
        RequiresAdmin = $Admin; Risk = $Risk; Notes = $Notes
    }
    if ($Arguments) { $tool | Add-Member -NotePropertyName 'Arguments' -NotePropertyValue $Arguments }
    return $tool
}

function Get-SecurityTools {
    [CmdletBinding()]
    param()

    return @(
        (New-SecurityTool -Id 'defender-status' -Name 'Defender Status' -Type 'Script' -Target 'Get-MpComputerStatus | Select-Object RealTimeProtectionEnabled,AntivirusEnabled,BehaviorMonitorEnabled,FullScanAge,QuickScanAge | Format-List' -Risk 'Safe' -Admin $false -Description 'Microsoft Defender protection status and scan ages.'),
        (New-SecurityTool -Id 'defender-update' -Name 'Update Defender Signatures' -Type 'Script' -Target 'Update-MpSignature' -Risk 'Caution' -Admin $true -Description 'Download latest Defender intelligence update.'),
        (New-SecurityTool -Id 'defender-quick-scan' -Name 'Defender Quick Scan' -Type 'Script' -Target 'Start-MpScan -ScanType QuickScan' -Risk 'Caution' -Admin $true -Description 'Start a Microsoft Defender quick scan.'),
        (New-SecurityTool -Id 'firewall-status' -Name 'Firewall Status' -Type 'Script' -Target 'Get-NetFirewallProfile | Select-Object Name,Enabled,DefaultInboundAction,DefaultOutboundAction | Format-Table -AutoSize' -Risk 'Safe' -Admin $false -Description 'Windows Defender Firewall profile states.'),
        (New-SecurityTool -Id 'tpm-status' -Name 'TPM Status' -Type 'Script' -Target 'Get-Tpm | Format-List' -Risk 'Safe' -Admin $false -Description 'Trusted Platform Module state.'),
        (New-SecurityTool -Id 'bitlocker-status' -Name 'BitLocker Status' -Type 'Script' -Target 'Get-BitLockerVolume | Select-Object MountPoint,VolumeStatus,ProtectionStatus,EncryptionMethod | Format-Table -AutoSize' -Risk 'Safe' -Admin $false -Description 'BitLocker volume encryption/protection status.'),
        (New-SecurityTool -Id 'local-accounts' -Name 'Local Accounts' -Type 'Script' -Target 'Get-LocalUser | Select-Object Name,Enabled,LastLogon | Format-Table -AutoSize' -Risk 'Safe' -Admin $false -Description 'Local user accounts and enabled state.'),
        (New-SecurityTool -Id 'security-center' -Name 'Windows Security Settings' -Type 'GuiTool' -Target 'explorer.exe' -Arguments 'ms-settings:windowsdefender' -Risk 'Safe' -Admin $false -Description 'Open the Windows Security settings page.')
    )
}

Export-ModuleMember -Function @('Get-SecurityTools')
