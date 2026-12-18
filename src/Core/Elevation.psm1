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


# Resident hidden elevated broker (org PS TUI standard, DDCM reference):
# one UAC consent at [E] starts a minimized self-hidden broker process
# that stays alive; later admin ops pipe through it (plan/result/
# progress temp files) in THIS window instead of spawning per op.
function Start-ElevatedBroker {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)][string]$EntryScriptPath
    )

    $shellExe = if ($PSVersionTable.PSEdition -eq 'Core') {
        (Get-Process -Id $PID).Path
    } else {
        Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
    }
    if (-not $shellExe) { $shellExe = 'powershell.exe' }
    $brokerDir = Join-Path ([IO.Path]::GetTempPath()) ("wum-broker-" + [Guid]::NewGuid().ToString('N'))
    $null = New-Item -ItemType Directory -Path $brokerDir -Force
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$EntryScriptPath`"", '-ElevatedBroker', '-BrokerDir', "`"$brokerDir`"")
    try {
        $proc = Start-Process -FilePath $shellExe -ArgumentList ($argList -join ' ') -Verb RunAs -WindowStyle Minimized -PassThru
    } catch {
        Remove-Item -LiteralPath $brokerDir -Recurse -Force -ErrorAction SilentlyContinue
        throw
    }
    $readyFile = Join-Path $brokerDir 'broker-ready.flag'
    for ($try = 0; $try -lt 240; $try++) {
        if (Test-Path -LiteralPath $readyFile) {
            $script:ElevatedBrokerDir = $brokerDir
            return $true
        }
        if ($proc.HasExited) { break }
        Start-Sleep -Milliseconds 250
        $proc.Refresh()
    }
    try { Set-Content -LiteralPath (Join-Path $brokerDir 'broker-stop.flag') -Value '' } catch { }
    Remove-Item -LiteralPath $brokerDir -Recurse -Force -ErrorAction SilentlyContinue
    return $false
}

function Get-ElevatedBrokerDir {
    [CmdletBinding()]
    param()

    try { return [string]$script:ElevatedBrokerDir } catch { return '' }
}

function Stop-ElevatedBroker {
    [CmdletBinding()]
    param()

    $brokerDir = $null
    try { $brokerDir = [string]$script:ElevatedBrokerDir } catch { }
    if (-not $brokerDir) { return }
    try { Set-Content -LiteralPath (Join-Path $brokerDir 'broker-stop.flag') -Value '' } catch { }
    try { $script:ElevatedBrokerDir = $null } catch { }
}

function Test-ElevatedBrokerActive {
    [CmdletBinding()]
    param()

    $brokerDir = $null
    try { $brokerDir = [string]$script:ElevatedBrokerDir } catch { }
    if (-not $brokerDir) { return $false }
    if (-not (Test-Path -LiteralPath (Join-Path $brokerDir 'broker-ready.flag'))) { return $false }
    $pidFile = Join-Path $brokerDir 'broker.pid'
    if (Test-Path -LiteralPath $pidFile) {
        $brokerPid = 0
        try { $brokerPid = [int](Get-Content -LiteralPath $pidFile -Raw) } catch { }
        if ($brokerPid -gt 0 -and -not (Get-Process -Id $brokerPid -ErrorAction SilentlyContinue)) { return $false }
    }
    return $true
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
        [scriptblock]$ProgressCallback,
        [hashtable]$BrokerPlan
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

    # Broker path: resident broker alive (started by [E]) — hand the
    # plan over via its command file; no new UAC prompt or window.
    if ($BrokerPlan -and (Test-ElevatedBrokerActive)) {
        $brokerDir = [string]$script:ElevatedBrokerDir
        $brokerRan = $false
        try {
            $bPlanFile = Join-Path $brokerDir "plan-$token.json"
            $bResultFile = Join-Path $brokerDir "result-$token.json"
            $bProgressFile = Join-Path $brokerDir "progress-$token.jsonl"
            ($BrokerPlan | ConvertTo-Json -Depth 5) | Set-Content -LiteralPath $bPlanFile -Encoding UTF8
            $cmdTmp = Join-Path $brokerDir "cmd-$token.tmp"
            [pscustomobject]@{ PlanFile = $bPlanFile; ResultFile = $bResultFile; ProgressFile = $bProgressFile } |
                ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $cmdTmp -Encoding UTF8
            Move-Item -LiteralPath $cmdTmp -Destination (Join-Path $brokerDir 'cmd.json') -Force
            $brokerRan = $true
            $seenLines = 0
            $drainBrokerProgress = {
                if ($ProgressCallback -and (Test-Path -LiteralPath $bProgressFile)) {
                    $lines = @(Get-Content -LiteralPath $bProgressFile -ErrorAction SilentlyContinue)
                    for ($li = $seenLines; $li -lt $lines.Count; $li++) {
                        try {
                            $o = $lines[$li] | ConvertFrom-Json
                            $null = & $ProgressCallback ([int]$o.pct) ([string]$o.status) ([string]$o.detail)
                        } catch { }
                    }
                    $seenLines = $lines.Count
                }
            }
            while (-not (Test-Path -LiteralPath $bResultFile)) {
                & $drainBrokerProgress
                if (-not (Test-ElevatedBrokerActive)) { throw 'elevated broker exited before completing the operation' }
                Start-Sleep -Milliseconds 250
            }
            & $drainBrokerProgress
            return (Get-Content -LiteralPath $bResultFile -Raw -Encoding UTF8 | ConvertFrom-Json)
        } catch {
            if ($brokerRan) { throw }
            # broker unavailable before taking the op: fall through to one-shot spawn
        }
    }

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
    'Invoke-HiddenElevatedWorker',
    'Start-ElevatedBroker',
    'Stop-ElevatedBroker',
    'Test-ElevatedBrokerActive',
    'Get-ElevatedBrokerDir'
)
