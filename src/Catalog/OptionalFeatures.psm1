Set-StrictMode -Version Latest

<#
    Optional Features pack: companion tools that benefit Windows management
    but are not built into Windows. Framework (see ROADMAP principle 7):
      - Launch tools carry DetectCommand (probe evaluated by the Phase 2
        runner / Views gating); when undetected they gate with an install
        pointer instead of failing.
      - Install tools are explicit opt-in winget commands (Caution tier,
        confirmation + dry-run in the runner). Nothing installs automatically.
    Winget ids verified against official docs/manifests 2026-12-11
    (see .opencode/research/optional-tools-mapping.md).
#>

function New-OptTool {
    param(
        [string]$Id,
        [string]$Name,
        [string]$Type,
        [string]$Target,
        [string]$Risk,
        [bool]$Admin,
        [string]$Description,
        [string]$Notes = '',
        [string]$DetectCommand = '',
        [string]$InstallCommand = '',
        [string]$InstallLocationDefault = '',
        [bool]$SupportsCustomLocation = $false
    )
    $tool = [pscustomobject]@{
        Id = $Id; Name = $Name; Category = 'optional'
        Description = $Description; ActionType = $Type; Target = $Target
        RequiresAdmin = $Admin; Risk = $Risk; Notes = $Notes
    }
    if ($DetectCommand) { $tool | Add-Member -NotePropertyName 'DetectCommand' -NotePropertyValue $DetectCommand }
    if ($InstallCommand) { $tool | Add-Member -NotePropertyName 'InstallCommand' -NotePropertyValue $InstallCommand }
    if ($InstallLocationDefault) { $tool | Add-Member -NotePropertyName 'InstallLocationDefault' -NotePropertyValue $InstallLocationDefault }
    $tool | Add-Member -NotePropertyName 'SupportsCustomLocation' -NotePropertyValue $SupportsCustomLocation
    return $tool
}

function Get-OptionalFeatureTools {
    [CmdletBinding()]
    param()

    $wingetAccept = '--accept-package-agreements --accept-source-agreements'

    return @(
        # PowerShell 7 (preferred shell; launchers fall back to 5.1 silently)
        (New-OptTool -Id 'install-powershell7' -Name 'Install PowerShell 7 (opt-in)' -Type 'Command' -Target "winget install --id Microsoft.PowerShell --exact --source winget $wingetAccept" -Risk 'Caution' -Admin $false -Description 'Opt-in only: installs PowerShell 7 via winget (MSIX by default; side-by-side with 5.1).' -Notes 'Never auto-run at startup.' -InstallCommand "winget install --id Microsoft.PowerShell --exact --source winget $wingetAccept" -InstallLocationDefault '%ProgramFiles%\PowerShell\7'),
        (New-OptTool -Id 'powershell7' -Name 'PowerShell 7' -Type 'GuiTool' -Target 'pwsh.exe' -Risk 'Safe' -Admin $false -Description 'Launch PowerShell 7 (pwsh).' -DetectCommand 'Get-Command pwsh -ErrorAction SilentlyContinue'),

        # Windows Terminal
        (New-OptTool -Id 'install-windows-terminal' -Name 'Install Windows Terminal (opt-in)' -Type 'Command' -Target "winget install --id Microsoft.WindowsTerminal --exact --source winget $wingetAccept" -Risk 'Caution' -Admin $false -Description 'Opt-in only: installs Windows Terminal via winget (already bundled with Windows 11).' -InstallCommand "winget install --id Microsoft.WindowsTerminal --exact --source winget $wingetAccept"),
        (New-OptTool -Id 'windows-terminal' -Name 'Windows Terminal' -Type 'GuiTool' -Target 'wt.exe' -Risk 'Safe' -Admin $false -Description 'Launch Windows Terminal (wt).' -DetectCommand 'Get-Command wt -ErrorAction SilentlyContinue'),

        # 7-Zip: file manager + console compressor are separate entries.
        (New-OptTool -Id 'install-7zip' -Name 'Install 7-Zip (opt-in)' -Type 'Command' -Target "winget install --id 7zip.7zip --exact $wingetAccept" -Risk 'Caution' -Admin $false -Description 'Opt-in only: installs 7-Zip via winget (machine-wide to %ProgramFiles%\7-Zip).' -InstallCommand "winget install --id 7zip.7zip --exact $wingetAccept" -InstallLocationDefault '%ProgramFiles%\7-Zip' -SupportsCustomLocation $true),
        (New-OptTool -Id '7zip-file-manager' -Name '7-Zip File Manager' -Type 'GuiTool' -Target '7zFM.exe' -Risk 'Safe' -Admin $false -Description '7-Zip graphical file manager.' -DetectCommand 'Test-Path "$env:ProgramFiles\7-Zip\7zFM.exe"'),
        (New-OptTool -Id '7zip-cli' -Name '7-Zip CLI' -Type 'Command' -Target '7z.exe' -Risk 'Safe' -Admin $false -Description '7-Zip command-line archiver (7z).' -DetectCommand 'Test-Path "$env:ProgramFiles\7-Zip\7z.exe"'),

        # Everything: GUI + separate CLI package.
        (New-OptTool -Id 'install-everything' -Name 'Install Everything (opt-in)' -Type 'Command' -Target "winget install --id voidtools.Everything --exact $wingetAccept" -Risk 'Caution' -Admin $false -Description 'Opt-in only: installs Everything search (service for NTFS indexing) via winget.' -InstallCommand "winget install --id voidtools.Everything --exact $wingetAccept" -InstallLocationDefault '%ProgramFiles%\Everything' -SupportsCustomLocation $true),
        (New-OptTool -Id 'everything' -Name 'Everything' -Type 'GuiTool' -Target 'Everything.exe' -Risk 'Safe' -Admin $false -Description 'Instant file search by name (Everything service indexes NTFS volumes).' -DetectCommand 'Test-Path "$env:ProgramFiles\Everything\Everything.exe"'),
        (New-OptTool -Id 'install-everything-cli' -Name 'Install Everything CLI (opt-in)' -Type 'Command' -Target "winget install --id voidtools.Everything.Cli --exact $wingetAccept" -Risk 'Caution' -Admin $false -Description 'Opt-in only: installs the Everything command-line interface (es.exe) via winget.' -InstallCommand "winget install --id voidtools.Everything.Cli --exact $wingetAccept"),
        (New-OptTool -Id 'everything-cli' -Name 'Everything CLI (es)' -Type 'Command' -Target 'es.exe' -Risk 'Safe' -Admin $false -Description 'Search Everything index from the command line (es).' -DetectCommand 'Get-Command es -ErrorAction SilentlyContinue'),

        # Scoop (per-user package manager; single CLI entry point by design)
        (New-OptTool -Id 'install-scoop' -Name 'Install Scoop (opt-in)' -Type 'Command' -Target 'irm get.scoop.sh | iex' -Risk 'Caution' -Admin $false -Description 'Opt-in only: installs Scoop per-user via its official bootstrap script (no admin). Verify winget id ScoopInstaller.Scoop at implementation.' -Notes 'If winget carries Scoop at implementation time, prefer: winget install --id ScoopInstaller.Scoop --exact' -InstallCommand 'irm get.scoop.sh | iex' -InstallLocationDefault "$HOME\scoop" -SupportsCustomLocation $true),
        (New-OptTool -Id 'scoop' -Name 'Scoop' -Type 'Script' -Target 'scoop' -Risk 'Safe' -Admin $false -Description 'Scoop package manager CLI (shims in ~/scoop/shims on PATH).' -DetectCommand 'Test-Path "$HOME\scoop\shims\scoop.ps1"'),

        # Chocolatey (package manager; machine-wide PATH)
        (New-OptTool -Id 'install-chocolatey' -Name 'Install Chocolatey (opt-in)' -Type 'Command' -Target "winget install --id Chocolatey.Chocolatey --exact $wingetAccept" -Risk 'Caution' -Admin $false -Description 'Opt-in only: installs Chocolatey via winget (machine PATH edits; installer may prompt UAC).' -InstallCommand "winget install --id Chocolatey.Chocolatey --exact $wingetAccept" -InstallLocationDefault 'C:\ProgramData\Chocolatey' -SupportsCustomLocation $true),
        (New-OptTool -Id 'chocolatey' -Name 'Chocolatey CLI' -Type 'Command' -Target 'choco.exe' -Risk 'Safe' -Admin $false -Description 'Chocolatey package manager CLI (choco).' -DetectCommand 'Get-Command choco -ErrorAction SilentlyContinue'),

        # Notepad++ (config/hosts editing)
        (New-OptTool -Id 'install-notepadplusplus' -Name 'Install Notepad++ (opt-in)' -Type 'Command' -Target "winget install --id Notepad++.Notepad++ --exact $wingetAccept" -Risk 'Caution' -Admin $false -Description 'Opt-in only: installs Notepad++ via winget.' -InstallCommand "winget install --id Notepad++.Notepad++ --exact $wingetAccept" -InstallLocationDefault '%ProgramFiles%\Notepad++' -SupportsCustomLocation $true),
        (New-OptTool -Id 'notepadplusplus' -Name 'Notepad++' -Type 'GuiTool' -Target 'notepad++.exe' -Risk 'Safe' -Admin $false -Description 'Launch Notepad++ (config and hosts-file editing).' -DetectCommand 'Test-Path "$env:ProgramFiles\Notepad++\notepad++.exe"')
    )
}

Export-ModuleMember -Function @('Get-OptionalFeatureTools')
