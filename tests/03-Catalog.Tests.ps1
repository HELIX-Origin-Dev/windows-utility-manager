# ── 3. Catalog Schema & Loader ──────────────────────────────────────────────
Write-Host '[3] Catalog Schema & Loader' -ForegroundColor Yellow

$validTool = [pscustomobject]@{
    Id = 'test-tool'; Name = 'Test Tool'; Category = 'diagnostics'
    Description = 'A harmless test definition.'; ActionType = 'GuiTool'
    Target = 'calc.exe'; RequiresAdmin = $false; Risk = 'Safe'
}
$validResult = Test-UtilityToolDefinition -Tool $validTool
Assert-Test -Name 'Accepts a valid tool definition' -Condition ($validResult.Valid) -Detail ($validResult.Errors -join '; ')

$badId = [pscustomobject]@{
    Id = 'Bad_ID'; Name = 'Bad'; Category = 'diagnostics'
    Description = 'x'; ActionType = 'GuiTool'; Target = 'calc.exe'; Risk = 'Safe'
}
Assert-Test -Name 'Rejects non-kebab-case Id' -Condition (-not (Test-UtilityToolDefinition -Tool $badId).Valid)

$badRisk = [pscustomobject]@{
    Id = 'ok-id'; Name = 'Bad'; Category = 'diagnostics'
    Description = 'x'; ActionType = 'GuiTool'; Target = 'calc.exe'; Risk = 'Extreme'
}
Assert-Test -Name 'Rejects unknown Risk tier' -Condition (-not (Test-UtilityToolDefinition -Tool $badRisk).Valid)

$badCategory = [pscustomobject]@{
    Id = 'ok-id'; Name = 'Bad'; Category = 'nowhere'
    Description = 'x'; ActionType = 'GuiTool'; Target = 'calc.exe'; Risk = 'Safe'
}
Assert-Test -Name 'Rejects unknown Category' -Condition (-not (Test-UtilityToolDefinition -Tool $badCategory).Valid)

$catalog = Get-UtilityCatalog -RepoRoot $repoRoot
Assert-Test -Name 'Scaffold catalog loads with zero errors' -Condition (@($catalog.Errors).Count -eq 0) -Detail ($catalog.Errors -join '; ')
Assert-Test -Name 'Catalog exposes 13 categories (12 built-in + custom)' -Condition (@($catalog.Categories).Count -eq 13)
Assert-Test -Name 'Catalog maps Sysinternals per-tool (>=70 entries)' -Condition (@($catalog.Tools | Where-Object { $_.Category -eq 'sysinternals' }).Count -ge 70)
Assert-Test -Name 'Catalog maps PowerToys per-module (>=40 entries)' -Condition (@($catalog.Tools | Where-Object { $_.Category -eq 'powertoys' }).Count -ge 40)
Assert-Test -Name 'Catalog maps Optional Features launch+install pairs (>=15 entries)' -Condition (@($catalog.Tools | Where-Object { $_.Category -eq 'optional' }).Count -ge 15)
$emptyBuiltIns = @()
foreach ($cat in $catalog.Categories) {
    if ($cat.Id -ne 'custom') {
        $catCount = @($catalog.Tools | Where-Object { $_.Category -eq $cat.Id }).Count
        if ($catCount -eq 0) { $emptyBuiltIns += $cat.Id }
    }
}
Assert-Test -Name 'Every built-in category pack defines at least one tool' -Condition ($emptyBuiltIns.Count -eq 0) -Detail ($emptyBuiltIns -join ', ')

$resolveTmp = Join-Path ([System.IO.Path]::GetTempPath()) ("sysresolve-" + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $resolveTmp -Force
try {
    New-Item -ItemType File -Path (Join-Path $resolveTmp 'procexp64.exe') -Force | Out-Null
    $fakeStatus = [pscustomobject]@{ Installed = $true; Path = $resolveTmp; Source = 'test' }
    $fakeTool = [pscustomobject]@{ Target = 'procexp' }
    Assert-Test -Name 'Sysinternals resolver falls back to 64-bit exe in suite folder' -Condition ((Get-SysinternalsToolPath -Tool $fakeTool -Status $fakeStatus) -like '*procexp64.exe')
    New-Item -ItemType File -Path (Join-Path $resolveTmp 'procexp.exe') -Force | Out-Null
    Assert-Test -Name 'Sysinternals resolver prefers base exe over 64-bit variant' -Condition ((Get-SysinternalsToolPath -Tool $fakeTool -Status $fakeStatus) -like '*\procexp.exe')
} finally {
    if (Test-Path -LiteralPath $resolveTmp) {
        Remove-Item -LiteralPath $resolveTmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}
$sysStatus = Get-SysinternalsStatus
Assert-Test -Name 'Get-SysinternalsStatus returns an Installed flag without installing anything' -Condition ($sysStatus.Installed -is [bool])
Assert-Test -Name 'Disabled example module is not auto-discovered' -Condition (@($catalog.CustomModules).Count -eq 0)

