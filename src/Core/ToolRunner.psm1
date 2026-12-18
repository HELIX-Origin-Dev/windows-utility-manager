Set-StrictMode -Version Latest

<#
    Tool runner (Phase 2): resolves catalog targets, applies safety gates
    (admin / detection / confirmation), executes GuiTool/Command/Script and
    opt-in install tools, and logs runs. Dry-run (-WhatIfMode) never executes.
    Console-tool arguments are split naively (whitespace + double-quoted
    spans); quoted-path-heavy invocations arrive with later phases.
#>

function ConvertTo-ArgumentArray {
    [CmdletBinding()]
    param([AllowEmptyString()][string]$Arguments = '')

    $result = New-Object System.Collections.Generic.List[string]
    if (-not $Arguments) { return @() }
    foreach ($match in [regex]::Matches($Arguments, '"([^"]*)"|(\S+)')) {
        if ($match.Groups[1].Success) { $result.Add($match.Groups[1].Value) }
        else { $result.Add($match.Groups[2].Value) }
    }
    return @($result.ToArray())
}

function ConvertTo-InstallPathForDrive {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$DefaultPath,
        [Parameter(Mandatory = $true)]
        [string]$DriveLetter
    )

    # Drive-only choice: swap the drive letter, keep the rest of the path.
    if ($DriveLetter -notmatch '^[A-Za-z]$') { return '' }
    $expanded = [Environment]::ExpandEnvironmentVariables($DefaultPath)
    if ($expanded -match '^([A-Za-z]):\\(.*)$') {
        return ($DriveLetter.ToUpperInvariant() + ':' + [string][char]92 + $Matches[2])
    }
    return ''
}

function Resolve-UtilityInstallLocation {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Tool,
        [string]$InstallDrive = '',
        [string]$InstallLocation = ''
    )

    # Precedence: explicit folder > explicit drive > per-tool INI Location >
    # catalog InstallLocationDefault. No choice is ever made automatically
    # beyond the catalog default path.
    $defaultPath = ''
    if ($Tool.PSObject.Properties['InstallLocationDefault']) { $defaultPath = [string]$Tool.InstallLocationDefault }
    if (-not $defaultPath -and $Tool.PSObject.Properties['InstallLocation']) { $defaultPath = [string]$Tool.InstallLocation }
    $defaultPath = [Environment]::ExpandEnvironmentVariables($defaultPath)

    if ($InstallLocation) {
        return [pscustomobject]@{ Path = [Environment]::ExpandEnvironmentVariables($InstallLocation); Source = 'choice-folder' }
    }
    if ($InstallDrive) {
        $drivePath = ConvertTo-InstallPathForDrive -DefaultPath $defaultPath -DriveLetter $InstallDrive
        if ($drivePath) {
            return [pscustomobject]@{ Path = $drivePath; Source = 'choice-drive' }
        }
        return [pscustomobject]@{ Path = ''; Source = 'invalid-drive' }
    }
    if ($Tool.PSObject.Properties['InstallLocation'] -and $Tool.InstallLocation) {
        return [pscustomobject]@{ Path = [Environment]::ExpandEnvironmentVariables([string]$Tool.InstallLocation); Source = 'ini-location' }
    }
    return [pscustomobject]@{ Path = $defaultPath; Source = 'default' }
}

function Resolve-UtilityToolTarget {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Tool,
        [psobject]$SysStatus,
        [string]$PowerToysPath = ''
    )

    $targetText = [string]$Tool.Target
    if ($Tool.PSObject.Properties['InstallCommand'] -and $Tool.InstallCommand) {
        return $targetText
    }
    if ([string]$Tool.Id -like 'install-*' -or [string]$Tool.Id -like '*-install') {
        return $targetText
    }

    if ($Tool.Category -eq 'sysinternals' -and $null -ne $SysStatus) {
        $resolved = Get-SysinternalsToolPath -Tool $Tool -Status $SysStatus
        if ($resolved) { return $resolved }
        return ''
    }

    if ($Tool.Category -eq 'powertoys') {
        if (-not $PowerToysPath) { $PowerToysPath = Get-PowerToysInstallPath }
        if ($PowerToysPath) {
            $candidate = Join-Path $PowerToysPath $targetText
            if (Test-Path -LiteralPath $candidate) { return $candidate }
        }
        $cmd = Get-Command -Name $targetText -ErrorAction SilentlyContinue
        if ($cmd) { return [string]$cmd.Source }
        return ''
    }

    $expanded = [Environment]::ExpandEnvironmentVariables($targetText)
    if ($expanded -like '*\*' -or $expanded -like '*/*' -or $expanded -like '*:*') {
        if (Test-Path -LiteralPath $expanded) { return $expanded }
        return ''
    }

    $cmd = Get-Command -Name $expanded -ErrorAction SilentlyContinue
    if ($cmd) { return [string]$cmd.Source }
    $cmd = Get-Command -Name "$expanded.exe" -ErrorAction SilentlyContinue
    if ($cmd) { return [string]$cmd.Source }
    return ''
}

function Test-UtilityToolRunnable {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Tool,
        [Parameter(Mandatory = $true)]
        [psobject]$EnvStatus,
        [psobject]$Settings,
        [psobject]$SysStatus,
        [string]$PowerToysPath = ''
    )

    $isInstallTool = ([string]$Tool.Id -like 'install-*' -or [string]$Tool.Id -like '*-install')
    if ($Tool.Category -eq 'sysinternals' -and $null -eq $SysStatus) {
        $configuredPath = ''
        if ($null -ne $Settings -and $null -ne $Settings.PSObject.Properties['SysinternalsPath']) {
            $configuredPath = [string]$Settings.SysinternalsPath
        }
        $SysStatus = Get-SysinternalsStatus -ConfiguredPath $configuredPath
    }
    if ($Tool.Category -eq 'powertoys' -and -not $PowerToysPath) {
        $PowerToysPath = Get-PowerToysInstallPath
    }

    $resolved = Resolve-UtilityToolTarget -Tool $Tool -SysStatus $SysStatus -PowerToysPath $PowerToysPath

    $preview = ''
    if ($Tool.PSObject.Properties['WhatIfText'] -and $Tool.WhatIfText) {
        $preview = [string]$Tool.WhatIfText
    } elseif ($Tool.PSObject.Properties['InstallCommand'] -and $Tool.InstallCommand) {
        $preview = [string]$Tool.InstallCommand
    } else {
        $preview = $resolved
        if (-not $preview) { $preview = [string]$Tool.Target }
    }

    $reason = ''
    if ($Tool.RequiresAdmin -and -not $EnvStatus.IsAdministrator) {
        $reason = 'Requires Administrator (relaunch elevated with [E] on the dashboard).'
    } elseif ($Tool.Category -eq 'sysinternals' -and -not $isInstallTool -and $null -ne $SysStatus -and -not $SysStatus.Installed) {
        $reason = 'Sysinternals suite not found. Run sysinternals-install (opt-in) or set SysinternalsPath in settings.'
    } elseif ($Tool.Category -eq 'powertoys' -and -not $isInstallTool -and -not $PowerToysPath) {
        $reason = 'PowerToys not found. Run install-powertoys (opt-in).'
    } elseif ($Tool.PSObject.Properties['DetectCommand'] -and $Tool.DetectCommand -and -not $isInstallTool) {
        $detected = $false
        try { $detected = [bool](Invoke-Expression ([string]$Tool.DetectCommand)) } catch { $detected = $false }
        if (-not $detected) {
            $reason = 'Not detected. Use its install tool in Optional Features (opt-in).'
        }
    }

    if (-not $reason -and -not $isInstallTool -and -not $resolved) {
        $reason = "Executable not found: $($Tool.Target)"
    }

    return [pscustomobject]@{
        CanRun         = (-not $reason)
        Reason         = $reason
        ResolvedTarget = $resolved
        Preview        = $preview
        IsInstallTool  = $isInstallTool
    }
}

function Write-UtilityToolLog {
    param(
        [psobject]$Tool,
        [psobject]$Result,
        [psobject]$Settings
    )

    if ($null -eq $Settings -or $null -eq $Settings.PSObject.Properties['LogEnabled'] -or -not $Settings.LogEnabled) {
        return
    }
    try {
        $dirs = Get-UtilityAppDirs
        $logFile = Join-Path $dirs.LogDir ("utility-manager-{0}.log" -f (Get-Date -Format 'yyyy-MM-dd'))
        $line = "{0} {1} risk={2} dryRun={3} success={4}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Tool.Id, $Tool.Risk, $Result.DryRun, $Result.Success
        Add-Content -LiteralPath $logFile -Value $line -Encoding UTF8

        $retention = 14
        if ($null -ne $Settings.PSObject.Properties['LogRetentionDays']) {
            $retention = [int]$Settings.LogRetentionDays
        }
        if ($retention -gt 0) {
            $cutoff = (Get-Date).AddDays(-$retention)
            Get-ChildItem -LiteralPath $dirs.LogDir -Filter 'utility-manager-*.log' -File -ErrorAction SilentlyContinue |
                Where-Object { $_.LastWriteTime -lt $cutoff } |
                ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue }
        }
    } catch {
        # Logging must never break a tool run.
    }
}

function Invoke-UtilityTool {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Tool,
        [Parameter(Mandatory = $true)]
        [psobject]$EnvStatus,
        [psobject]$Settings,
        [string]$Arguments = '',
        [string]$InstallDrive = '',
        [string]$InstallLocation = '',
        [switch]$WhatIfMode,
        [switch]$Force,
        [switch]$Confirmed
    )

    if (-not $Arguments -and $Tool.PSObject.Properties['DefaultArguments'] -and $Tool.DefaultArguments) {
        $Arguments = [string]$Tool.DefaultArguments
    }
    if (-not $Arguments -and $Tool.PSObject.Properties['Arguments'] -and $Tool.Arguments) {
        $Arguments = [string]$Tool.Arguments
    }
    $Arguments = [Environment]::ExpandEnvironmentVariables($Arguments)

    $check = Test-UtilityToolRunnable -Tool $Tool -EnvStatus $EnvStatus -Settings $Settings
    $preview = $check.Preview
    if ($Arguments) { $preview = "$preview $Arguments".Trim() }

    # Install-location choice (opt-in tools only): explicit folder/drive or
    # per-tool INI Location appends a location directive; the plain default
    # keeps the canonical install command untouched.
    $installCommandLine = ''
    if ($check.IsInstallTool) {
        $installCommandLine = [string]$Tool.Target
        if ($Tool.PSObject.Properties['InstallCommand'] -and $Tool.InstallCommand) {
            $installCommandLine = [string]$Tool.InstallCommand
        }
        $supportsCustom = ($null -ne $Tool.PSObject.Properties['SupportsCustomLocation'] -and [bool]$Tool.SupportsCustomLocation)
        $location = Resolve-UtilityInstallLocation -Tool $Tool -InstallDrive $InstallDrive -InstallLocation $InstallLocation
        if ($supportsCustom -and $location.Path -and $location.Source -ne 'default') {
            if ([string]$Tool.Id -eq 'install-scoop') {
                $installCommandLine = "`$env:SCOOP='$($location.Path)'; $installCommandLine"
            } elseif ([string]$Tool.Id -eq 'install-chocolatey') {
                $installCommandLine = "`$env:ChocolateyInstall='$($location.Path)'; $installCommandLine"
            } elseif ($installCommandLine -like 'winget *') {
                $installCommandLine = "$installCommandLine --location `"$($location.Path)`""
            } else {
                $installCommandLine = "$installCommandLine # install folder: $($location.Path)"
            }
        }
        $preview = $installCommandLine
        if ($Arguments) { $preview = "$preview $Arguments".Trim() }
    }

    if ($WhatIfMode) {
        $whatIfResult = [pscustomobject]@{
            ToolId         = [string]$Tool.Id
            Success        = [bool]$check.CanRun
            DryRun         = $true
            NeedsConfirmation = $false
            ExitCode       = -1
            ResolvedTarget = $check.ResolvedTarget
            Preview        = $preview
            Output         = $(if ($check.CanRun) { "Preview (dry-run, nothing executed): $preview" } else { "Preview: $preview`nNot runnable: $($check.Reason)" })
        }
        Write-UtilityToolLog -Tool $Tool -Result $whatIfResult -Settings $Settings
        return $whatIfResult
    }

    # Admin-required tool from a standard token: run it in the hidden
    # elevated worker (org PS TUI standard) instead of blocking — the
    # parent session survives and merges the worker result. Confirmation
    # still gates first (same rule as the live path below).
    $inElevatedWorker = $false
    try { $inElevatedWorker = [bool]$script:WumInElevatedWorker } catch { }
    if ($Tool.RequiresAdmin -and -not $EnvStatus.IsAdministrator -and -not $WhatIfMode -and -not $inElevatedWorker) {
        $needsConfirm = ($false -ne $Settings -and $null -ne $Settings.PSObject.Properties['ConfirmDestructive'] -and [bool]$Settings.ConfirmDestructive -and [string]$Tool.Risk -in @('Caution', 'Destructive'))
        if ($needsConfirm -and -not $Force -and -not $Confirmed) {
            return [pscustomobject]@{
                ToolId            = [string]$Tool.Id
                Success           = $false
                DryRun            = $false
                NeedsConfirmation = $true
                ExitCode          = -1
                ResolvedTarget    = $check.ResolvedTarget
                Preview           = $preview
                Output            = "Confirmation required ($($Tool.Risk) tier). Preview: $preview"
            }
        }
        $workerResult = $null
        $workerError = ''
        try {
            $repoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
            $workerArgs = @('-ElevatedWorker', '-Run', [string]$Tool.Id, '-Arguments', $Arguments, '-InstallDrive', $InstallDrive, '-InstallLocation', $InstallLocation)
            if ($Force) { $workerArgs += '-Force' }
            if ($Confirmed) { $workerArgs += '-Confirmed' }
            $brokerPlan = @{
                ToolId = [string]$Tool.Id; Arguments = [string]$Arguments
                InstallDrive = [string]$InstallDrive; InstallLocation = [string]$InstallLocation
                Force = [bool]$Force; Confirmed = [bool]$Confirmed
            }
            $workerResult = Invoke-HiddenElevatedWorker -EntryScriptPath (Join-Path $repoRoot 'app.ps1') -WorkerArgs $workerArgs -BrokerPlan $brokerPlan
        } catch {
            $workerError = $_.Exception.Message
        }
        if ($null -ne $workerResult) {
            $merged = [pscustomobject]@{
                ToolId            = [string]$Tool.Id
                Success           = [bool]$workerResult.Success
                DryRun            = $false
                NeedsConfirmation = $false
                ExitCode          = [int]$workerResult.ExitCode
                ResolvedTarget    = $check.ResolvedTarget
                Preview           = $preview
                Output            = [string]$workerResult.Output
            }
            Write-UtilityToolLog -Tool $Tool -Result $merged -Settings $Settings
            return $merged
        }
        $elevFailResult = [pscustomobject]@{
            ToolId            = [string]$Tool.Id
            Success           = $false
            DryRun            = $false
            NeedsConfirmation = $false
            ExitCode          = -1
            ResolvedTarget    = $check.ResolvedTarget
            Preview           = $preview
            Output            = "Elevation cancelled or failed: $workerError"
        }
        Write-UtilityToolLog -Tool $Tool -Result $elevFailResult -Settings $Settings
        return $elevFailResult
    }

    if (-not $check.CanRun) {
        $blockedResult = [pscustomobject]@{
            ToolId         = [string]$Tool.Id
            Success        = $false
            DryRun         = $false
            NeedsConfirmation = $false
            ExitCode       = -1
            ResolvedTarget = $check.ResolvedTarget
            Preview        = $preview
            Output         = $check.Reason
        }
        Write-UtilityToolLog -Tool $Tool -Result $blockedResult -Settings $Settings
        return $blockedResult
    }

    $confirmRequired = ($false -ne $Settings -and $null -ne $Settings.PSObject.Properties['ConfirmDestructive'] -and [bool]$Settings.ConfirmDestructive -and [string]$Tool.Risk -in @('Caution', 'Destructive'))
    if ($confirmRequired -and -not $Force -and -not $Confirmed) {
        return [pscustomobject]@{
            ToolId         = [string]$Tool.Id
            Success        = $false
            DryRun         = $false
            NeedsConfirmation = $true
            ExitCode       = -1
            ResolvedTarget = $check.ResolvedTarget
            Preview        = $preview
            Output         = "Confirmation required ($($Tool.Risk) tier). Preview: $preview"
        }
    }

    $result = [pscustomobject]@{
        ToolId         = [string]$Tool.Id
        Success        = $false
        DryRun         = $false
        NeedsConfirmation = $false
        ExitCode       = -1
        ResolvedTarget = $check.ResolvedTarget
        Preview        = $preview
        Output         = ''
    }

    try {
        if ($check.IsInstallTool) {
            $commandLine = $installCommandLine
            $shellExe = if ($PSVersionTable.PSEdition -eq 'Core') { (Get-Process -Id $PID).Path } else { Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe' }
            $installOutput = & $shellExe -NoProfile -ExecutionPolicy Bypass -Command $commandLine 2>&1 | Out-String
            $result.ExitCode = $LASTEXITCODE
            $result.Success = ($LASTEXITCODE -eq 0)
            $result.Output = $installOutput.Trim()
        } elseif ([string]$Tool.ActionType -eq 'GuiTool') {
            $startArgs = @()
            if ($Arguments) { $startArgs = ConvertTo-ArgumentArray -Arguments $Arguments }
            if ($startArgs.Count -gt 0) {
                $null = Start-Process -FilePath $check.ResolvedTarget -ArgumentList $startArgs -PassThru
            } else {
                $null = Start-Process -FilePath $check.ResolvedTarget -PassThru
            }
            $result.Success = $true
            $result.ExitCode = 0
            $result.Output = "Launched: $preview"
        } elseif ([string]$Tool.ActionType -eq 'Script') {
            $shellExe = if ($PSVersionTable.PSEdition -eq 'Core') { (Get-Process -Id $PID).Path } else { Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe' }
            $scriptLine = ([string]$Tool.Target + ' ' + $Arguments).Trim()
            $scriptOutput = & $shellExe -NoProfile -ExecutionPolicy Bypass -Command $scriptLine 2>&1 | Out-String
            $result.ExitCode = $LASTEXITCODE
            $result.Success = ($LASTEXITCODE -eq 0)
            $result.Output = $scriptOutput.Trim()
        } else {
            $argArray = ConvertTo-ArgumentArray -Arguments $Arguments
            if ($argArray.Count -gt 0) {
                $cmdOutput = & $check.ResolvedTarget @argArray 2>&1 | Out-String
            } else {
                $cmdOutput = & $check.ResolvedTarget 2>&1 | Out-String
            }
            $result.ExitCode = $LASTEXITCODE
            $result.Success = ($LASTEXITCODE -eq 0)
            $result.Output = $cmdOutput.Trim()
        }
    } catch {
        $result.Success = $false
        $result.Output = $_.Exception.Message
    }

    Write-UtilityToolLog -Tool $Tool -Result $result -Settings $Settings
    return $result
}

Export-ModuleMember -Function @(
    'ConvertTo-ArgumentArray',
    'ConvertTo-InstallPathForDrive',
    'Resolve-UtilityInstallLocation',
    'Resolve-UtilityToolTarget',
    'Test-UtilityToolRunnable',
    'Invoke-UtilityTool'
)
