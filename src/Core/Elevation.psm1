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

# Hidden elevated worker (org PS TUI standard, DDCM reference): run the
# entry script elevated in a SEPARATE minimized process that hides its
# own console, pipe progress (JSONL temp file, polled here) and the
# result (JSON temp file) back to this parent process, and merge the
# result. The parent window/session survives untouched. Throws when
# elevation is cancelled or no result comes back.
function Invoke-HiddenElevatedWorker {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$EntryScriptPath,
        [string[]]$WorkerArgs = @(),
        [scriptblock]$ProgressCallback
    )

    $shellExe = if ($PSVersionTable.PSEdition -eq 'Core') {
        (Get-Process -Id $PID).Path
    } else {
        Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    }
    if (-not $shellExe) { $shellExe = 'powershell.exe' }

    $token = [Guid]::NewGuid().ToString('N')
    $resultFile = Join-Path ([IO.Path]::GetTempPath()) "wum-elev-result-$token.json"
    $progressFile = Join-Path ([IO.Path]::GetTempPath()) "wum-elev-progress-$token.jsonl"
    try {
        $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$EntryScriptPath`"") + @($WorkerArgs) + @('-WorkerResultFile', "`"$resultFile`"", '-WorkerProgressFile', "`"$progressFile`"")
        $proc = Start-Process -FilePath $shellExe -ArgumentList ($argList -join ' ') -Verb RunAs -WindowStyle Minimized -PassThru

        $seenLines = 0
        while (-not $proc.HasExited) {
            if ($ProgressCallback -and (Test-Path -LiteralPath $progressFile)) {
                $lines = @(Get-Content -LiteralPath $progressFile -ErrorAction SilentlyContinue)
                for ($li = $seenLines; $li -lt $lines.Count; $li++) {
                    try {
                        $o = $lines[$li] | ConvertFrom-Json
                        $null = & $ProgressCallback ([int]$o.pct) ([string]$o.status) ([string]$o.detail)
                    } catch { }
                }
                $seenLines = $lines.Count
            }
            Start-Sleep -Milliseconds 250
            $proc.Refresh()
        }
        if ($ProgressCallback -and (Test-Path -LiteralPath $progressFile)) {
            $lines = @(Get-Content -LiteralPath $progressFile -ErrorAction SilentlyContinue)
            for ($li = $seenLines; $li -lt $lines.Count; $li++) {
                try {
                    $o = $lines[$li] | ConvertFrom-Json
                    $null = & $ProgressCallback ([int]$o.pct) ([string]$o.status) ([string]$o.detail)
                } catch { }
            }
        }

        if (-not (Test-Path -LiteralPath $resultFile)) {
            throw "elevated worker produced no result (exit $($proc.ExitCode))"
        }
        return (Get-Content -LiteralPath $resultFile -Raw -Encoding UTF8 | ConvertFrom-Json)
    } finally {
        if (Test-Path -LiteralPath $resultFile) { Remove-Item -LiteralPath $resultFile -Force -ErrorAction SilentlyContinue }
        if (Test-Path -LiteralPath $progressFile) { Remove-Item -LiteralPath $progressFile -Force -ErrorAction SilentlyContinue }
    }
}

Export-ModuleMember -Function @(
    'Test-IsAdministrator',
    'Get-UtilityEnvironmentStatus',
    'Request-ElevatedRestart',
    'Invoke-HiddenElevatedWorker'
)
