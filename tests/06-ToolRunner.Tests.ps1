# ── 6. ToolRunner Gates & Dry-Run ───────────────────────────────────────────
Write-Host '[6] ToolRunner Safety Gates' -ForegroundColor Yellow
$runnerCatalog = Get-UtilityCatalog -RepoRoot $repoRoot
$installTool = @($runnerCatalog.Tools | Where-Object { $_.Id -eq 'sysinternals-install' } | Select-Object -First 1)[0]
$fakeEnv = [pscustomobject]@{ IsAdministrator = $true }
$fakeSettings = Get-DefaultUtilitySettings

$dryRun = Invoke-UtilityTool -Tool $installTool -EnvStatus $fakeEnv -Settings $fakeSettings -WhatIfMode
Assert-Test -Name 'Dry-run of install tool previews winget without executing' -Condition ($dryRun.DryRun -and $dryRun.Success -and $dryRun.Output -match 'winget')

$needsConfirm = Invoke-UtilityTool -Tool $installTool -EnvStatus $fakeEnv -Settings $fakeSettings
Assert-Test -Name 'Caution tool refuses to run without confirmation or -Force' -Condition ($needsConfirm.NeedsConfirmation -and -not $needsConfirm.Success)

$accessTool = @($runnerCatalog.Tools | Where-Object { $_.Id -eq 'accesschk' } | Select-Object -First 1)[0]
$sysNow = Get-SysinternalsStatus
$accessCheck = Test-UtilityToolRunnable -Tool $accessTool -EnvStatus $fakeEnv -Settings $fakeSettings
if ($sysNow.Installed) {
    Assert-Test -Name 'Sysinternals tool runnable when suite detected' -Condition ($accessCheck.CanRun -or [bool]$accessCheck.ResolvedTarget)
} else {
    Assert-Test -Name 'Sysinternals tool gated when suite not detected' -Condition (-not $accessCheck.CanRun)
}

$runJson = & $shellExe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot 'Start-WindowsUtilityManager.ps1') -Run sysinternals-install -WhatIf -Json
$runOk = $false
try {
    $parsedRun = ($runJson -join "`n") | ConvertFrom-Json
    $runOk = ($parsedRun.ToolId -eq 'sysinternals-install' -and $parsedRun.DryRun -eq $true)
} catch {
    $runOk = $false
}
Assert-Test -Name 'Headless -Run sysinternals-install -WhatIf smoke (subprocess)' -Condition $runOk -Detail ($runJson | Select-Object -First 3 | Out-String)

Assert-Test -Name 'Drive-only choice swaps drive letter and keeps the remainder' -Condition ((ConvertTo-InstallPathForDrive -DefaultPath 'C:\Sysinternals' -DriveLetter 'd') -eq 'D:\Sysinternals')
Assert-Test -Name 'Invalid drive choice yields no path' -Condition ((ConvertTo-InstallPathForDrive -DefaultPath 'C:\Sysinternals' -DriveLetter 'DD') -eq '')

$driveDryRun = Invoke-UtilityTool -Tool $installTool -EnvStatus $fakeEnv -Settings $fakeSettings -InstallDrive 'D' -WhatIfMode
Assert-Test -Name 'Drive choice appends --location with swapped drive' -Condition ($driveDryRun.Success -and $driveDryRun.Preview -match '--location "D:\\Sysinternals"') -Detail $driveDryRun.Preview

$psInstallTool = @($runnerCatalog.Tools | Where-Object { $_.Id -eq 'install-powershell7' } | Select-Object -First 1)[0]
$psDryRun = Invoke-UtilityTool -Tool $psInstallTool -EnvStatus $fakeEnv -Settings $fakeSettings -InstallDrive 'D' -WhatIfMode
Assert-Test -Name 'Unsupported-location installer ignores drive choice (MSIX)' -Condition ($psDryRun.Success -and $psDryRun.Preview -notmatch '--location')

$driveJson = & $shellExe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot 'Start-WindowsUtilityManager.ps1') -Run sysinternals-install -WhatIf -InstallDrive D -Json
$driveOk = $false
try {
    $parsedDrive = ($driveJson -join "`n") | ConvertFrom-Json
    $driveOk = ($parsedDrive.Preview -match 'D:\\Sysinternals')
} catch {
    $driveOk = $false
}
Assert-Test -Name 'Headless -InstallDrive flows into the dry-run preview' -Condition $driveOk -Detail ($driveJson | Select-Object -First 3 | Out-String)

