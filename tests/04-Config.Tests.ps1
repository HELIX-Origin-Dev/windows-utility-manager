# ── 4. Config Roundtrip (Isolated Env) ──────────────────────────────────────
Write-Host '[4] Config Settings (Isolated Sandbox)' -ForegroundColor Yellow
$sandboxRoot = Join-Path ([System.IO.Path]::GetTempPath()) ("utility-mgr-env-" + [guid]::NewGuid().ToString('N'))
$origLocalAppData = $env:LOCALAPPDATA
try {
    $env:LOCALAPPDATA = Join-Path $sandboxRoot 'Local'

    $dirs = Get-UtilityAppDirs
    Assert-Test -Name 'Creates LocalAppData directory structure' -Condition ((Test-Path $dirs.ConfigDir) -and (Test-Path $dirs.LogDir))

    $cfgRoot = Join-Path $sandboxRoot 'config'
    $custom = Get-DefaultUtilitySettings
    $custom.LogRetentionDays = 30
    $custom.DryRunByDefault = $false
    Save-UtilitySettings -Settings $custom -ConfigRoot $cfgRoot

    Assert-Test -Name 'Save writes modular config/app.ini (not AppData settings)' -Condition (Test-Path -LiteralPath (Join-Path $cfgRoot 'app.ini'))

    $reloaded = Get-UtilitySettings -ConfigRoot $cfgRoot
    Assert-Test -Name 'Persists and reloads modular INI settings cleanly' -Condition ($reloaded.LogRetentionDays -eq 30 -and $reloaded.DryRunByDefault -eq $false)

    $null = New-Item -ItemType Directory -Path (Join-Path $cfgRoot 'tools') -Force
    Set-Content -LiteralPath (Join-Path $cfgRoot 'tools\accesschk.ini') -Value "[tool]`nEnabled=false" -Encoding UTF8
    $null = New-Item -ItemType Directory -Path (Join-Path $cfgRoot 'categories') -Force
    Set-Content -LiteralPath (Join-Path $cfgRoot 'categories\powertoys.ini') -Value "[category]`nEnabled=false" -Encoding UTF8

    $overrideCatalog = Get-UtilityCatalog -RepoRoot $repoRoot -ConfigRoot $cfgRoot
    Assert-Test -Name 'Per-tool INI Enabled=false hides the tool' -Condition (@($overrideCatalog.Tools | Where-Object { $_.Id -eq 'accesschk' }).Count -eq 0)
    Assert-Test -Name 'Category INI Enabled=false hides the category tools' -Condition (@($overrideCatalog.Tools | Where-Object { $_.Category -eq 'powertoys' }).Count -eq 0)

    Save-UtilityToolConfig -ToolId 'sysinternals-install' -Values @{ Location = 'D:\Tools\Sysinternals' } -ConfigRoot $cfgRoot
    $toolCfgReloaded = Get-UtilityToolConfig -ToolId 'sysinternals-install' -ConfigRoot $cfgRoot
    Assert-Test -Name 'Save-UtilityToolConfig persists Location= and reloads it' -Condition ($toolCfgReloaded['Location'] -eq 'D:\Tools\Sysinternals')

    Save-UtilityToolConfig -ToolId 'sysinternals-install' -Values @{ Enabled = 'true' } -ConfigRoot $cfgRoot
    $toolCfgMerged = Get-UtilityToolConfig -ToolId 'sysinternals-install' -ConfigRoot $cfgRoot
    Assert-Test -Name 'Save-UtilityToolConfig merges without dropping existing keys' -Condition ($toolCfgMerged['Location'] -eq 'D:\Tools\Sysinternals' -and $toolCfgMerged['Enabled'] -eq 'true')
} finally {
    $env:LOCALAPPDATA = $origLocalAppData
    if (Test-Path -LiteralPath $sandboxRoot) {
        Remove-Item -LiteralPath $sandboxRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

