# ── 9. Hidden Elevated Worker (minimized separate process, piped progress) ──
# Start-Process is stubbed: this suite must never trigger a real UAC
# prompt (org rule). The stub plays the elevated worker: it writes one
# progress line and the result JSON the parent then merges.
Write-Host '[9] Hidden Elevated Worker' -ForegroundColor Yellow

$script:capturedStart = $null
function Start-Process {
    param([string]$FilePath, [string]$ArgumentList, [string]$Verb, [string]$WindowStyle, [switch]$Wait, [switch]$PassThru)
    $script:capturedStart = @{ FilePath = $FilePath; ArgumentList = $ArgumentList; Verb = $Verb; WindowStyle = $WindowStyle }
    if ($ArgumentList -like '*-ElevatedWorker*') {
        $quoted = [regex]::Matches($ArgumentList, '"([^"]+)"') | ForEach-Object { $_.Groups[1].Value }
        $resultPath = $quoted | Where-Object { $_ -like '*wum-elev-result-*' } | Select-Object -First 1
        $progressPath = $quoted | Where-Object { $_ -like '*wum-elev-progress-*' } | Select-Object -First 1
        if ($progressPath) {
            [pscustomobject]@{ pct = 0; status = 'Running test-admin-tool elevated...'; detail = '' } |
                ConvertTo-Json -Compress | Set-Content -LiteralPath $progressPath -Encoding UTF8
        }
        @{ ToolId = 'test-admin-tool'; Success = $true; ExitCode = 0; Output = 'worker ran ok'; Preview = 'calc.exe' } |
            ConvertTo-Json -Depth 3 | Set-Content -LiteralPath $resultPath -Encoding UTF8
        return [pscustomobject]@{ ExitCode = 0; HasExited = $true }
    }
    return [pscustomobject]@{ ExitCode = 0; HasExited = $true }
}

$script:workerCbSeen = @()
$workerCb = {
    param($pct, $status, $detailPath)
    $script:workerCbSeen += "$pct|$status|$detailPath"
}
$directResult = Invoke-HiddenElevatedWorker -EntryScriptPath (Join-Path $repoRoot 'app.ps1') -WorkerArgs @('-ElevatedWorker', '-Run', 'test-admin-tool') -ProgressCallback $workerCb
Assert-Test -Name 'Hidden worker launches minimized with RunAs' -Condition ($script:capturedStart.WindowStyle -eq 'Minimized' -and $script:capturedStart.Verb -eq 'RunAs')
Assert-Test -Name 'Worker progress piped back to parent callback' -Condition (@($script:workerCbSeen) -contains '0|Running test-admin-tool elevated...|')
Assert-Test -Name 'Hidden worker result merges back to parent' -Condition ([bool]$directResult.Success -and [string]$directResult.Output -eq 'worker ran ok')

# ToolRunner admin gate: a RequiresAdmin tool from a standard token runs
# via the hidden worker instead of blocking.
$fakeAdminTool = [pscustomobject]@{
    Id = 'test-admin-tool'; Name = 'Test Admin Tool'; Category = 'test'
    RequiresAdmin = $true; Risk = 'Safe'; ActionType = 'Command'; Target = 'calc.exe'
}
$standardEnv = [pscustomobject]@{ IsAdministrator = $false }
$defaultSettings = Get-DefaultUtilitySettings
$mergedRun = Invoke-UtilityTool -Tool $fakeAdminTool -EnvStatus $standardEnv -Settings $defaultSettings -Confirmed
Assert-Test -Name 'Admin tool from standard token runs via hidden worker' -Condition ($mergedRun.Success -and [string]$mergedRun.Output -eq 'worker ran ok')
Assert-Test -Name 'Admin tool worker path reports target ToolId' -Condition ([string]$mergedRun.ToolId -eq 'test-admin-tool')

$leftovers = @(Get-ChildItem -LiteralPath ([IO.Path]::GetTempPath()) -Filter 'wum-elev-*' -ErrorAction SilentlyContinue)
Assert-Test -Name 'Hidden worker temp files cleaned up' -Condition ($leftovers.Count -eq 0)
