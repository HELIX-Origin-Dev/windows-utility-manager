# ── 5. Theme Helpers & Headless -List Smoke ─────────────────────────────────
Write-Host '[5] Theme Helpers & -List Smoke' -ForegroundColor Yellow
$glyphs = Get-TuiGlyphs
Assert-Test -Name 'Get-TuiGlyphs returns border glyph set' -Condition (-not [string]::IsNullOrEmpty($glyphs.TLq) -and -not [string]::IsNullOrEmpty($glyphs.BTop))
Assert-Test -Name 'Get-TuiGlyphs returns progress bar glyphs' -Condition (-not [string]::IsNullOrEmpty($glyphs.BarFull) -and -not [string]::IsNullOrEmpty($glyphs.BarEmpty))

$truncRight = Format-TruncatedText -Text 'ABCDEFGHIJKLMNO' -MaxLength 8
$truncLeft  = Format-TruncatedText -Text 'C:\Very\Long\Path\To\Executable.exe' -MaxLength 16 -FromLeft
Assert-Test -Name 'Format-TruncatedText right truncation respects MaxLength' -Condition ($truncRight.Length -eq 8)
Assert-Test -Name 'Format-TruncatedText left truncation preserves filename tail' -Condition ($truncLeft.Length -eq 16 -and $truncLeft.EndsWith('.exe'))
Assert-Test -Name 'Get-RiskColor maps DESTRUCTIVE to Red' -Condition ((Get-RiskColor -RiskLevel 'DESTRUCTIVE') -eq [ConsoleColor]::Red)

$expectedVersion = ''
$versionFile = Join-Path $repoRoot 'VERSION'
if (Test-Path -LiteralPath $versionFile) {
    $expectedVersion = (Get-Content -LiteralPath $versionFile -Raw).Trim()
}
Assert-Test -Name 'VERSION is the single well-formed version source' -Condition ($expectedVersion -match '^\d+\.\d+\.\d+$') -Detail "Got: '$expectedVersion'"

$shellExe = if ($PSVersionTable.PSEdition -eq 'Core') { (Get-Process -Id $PID).Path } else { Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe' }
$listJson = & $shellExe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot 'Start-WindowsUtilityManager.ps1') -List -Json
$listOk = $false
try {
    $parsed = ($listJson -join "`n") | ConvertFrom-Json
    $listOk = ($parsed.Version -eq $expectedVersion -and @($parsed.Errors).Count -eq 0)
} catch {
    $listOk = $false
}
Assert-Test -Name 'Headless -List -Json smoke (subprocess)' -Condition $listOk -Detail ($listJson | Select-Object -First 3 | Out-String)

$catJson = & $shellExe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot 'Start-WindowsUtilityManager.ps1') -List -Json -Category repair
$catOk = $false
try {
    $catParsed = ($catJson -join "`n") | ConvertFrom-Json
    $catTools = @($catParsed.Tools)
    $catOk = ($catTools.Count -gt 0 -and @($catTools | Where-Object { $_.Category -ne 'repair' }).Count -eq 0)
} catch { $catOk = $false }
Assert-Test -Name 'Headless -List -Json -Category filters to one category' -Condition $catOk

$searchJson = & $shellExe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot 'Start-WindowsUtilityManager.ps1') -List -Json -Search sysinternals-install
$searchOk = $false
try {
    $searchParsed = ($searchJson -join "`n") | ConvertFrom-Json
    $searchOk = (@($searchParsed.Tools | Where-Object { $_.Id -eq 'sysinternals-install' }).Count -eq 1)
} catch { $searchOk = $false }
Assert-Test -Name 'Headless -List -Json -Search finds tool by id text' -Condition $searchOk

$badCatJson = & $shellExe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repoRoot 'Start-WindowsUtilityManager.ps1') -List -Json -Category nope-not-real
$badCatOk = $false
try {
    $badCatParsed = ($badCatJson -join "`n") | ConvertFrom-Json
    $badCatOk = (@($badCatParsed.Errors | Where-Object { $_ -match 'Unknown category' }).Count -ge 1)
} catch { $badCatOk = $false }
Assert-Test -Name 'Headless -List -Json -Category rejects unknown category' -Condition $badCatOk

