Set-StrictMode -Version Latest

function Test-IsAdministrator {
    [CmdletBinding()]
    param()

    try {
        $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = New-Object Security.Principal.WindowsPrincipal($identity)
        return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch {
        return $false
    }
}

function Get-UtilityEnvironmentStatus {
    [CmdletBinding()]
    param()

    $osVersion = ''
    try {
        $os = Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop
        $osVersion = [string]$os.Caption
    } catch {
        try { $osVersion = [Environment]::OSVersion.VersionString } catch { $osVersion = 'Unknown' }
    }

    return [pscustomobject]@{
        IsAdministrator = (Test-IsAdministrator)
        PsVersion       = $PSVersionTable.PSVersion.ToString()
        PsEdition       = [string]$PSVersionTable.PSEdition
        Is64BitProcess  = [Environment]::Is64BitProcess
        OSVersion       = $osVersion
    }
}

function Request-ElevatedRestart {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$EntryScriptPath,
        [string[]]$PassThruArgs = @()
    )

    $shellExe = if ($PSVersionTable.PSEdition -eq 'Core') {
        (Get-Process -Id $PID).Path
    } else {
        Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    }

    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$EntryScriptPath`"")
    if ($PassThruArgs -and $PassThruArgs.Count -gt 0) {
        $argList += $PassThruArgs
    }

    Start-Process -FilePath $shellExe -ArgumentList $argList -Verb RunAs
}

Export-ModuleMember -Function @(
    'Test-IsAdministrator',
    'Get-UtilityEnvironmentStatus',
    'Request-ElevatedRestart'
)
