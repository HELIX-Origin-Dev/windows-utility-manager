Set-StrictMode -Version Latest

function Show-PauseMessage {
    param(
        [string]$Message,
        [ConsoleColor]$Color = 'Green'
    )
    Write-Host ''
    Write-Host "  $Message" -ForegroundColor $Color
    Write-Host '  Press any key to continue...' -ForegroundColor DarkGray
    $null = Read-TuiKey
}

function Show-CategoryToolsView {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$Catalog,
        [Parameter(Mandatory = $true)]
        [psobject]$Category,
        [Parameter(Mandatory = $true)]
        [psobject]$EnvStatus,
        [string]$AppTitle = '',
        [object[]]$ToolsOverride
    )

    $tools = @()
    if ($null -ne $ToolsOverride) {
        $tools = @($ToolsOverride)
    } else {
        $tools = @($Catalog.Tools | Where-Object { $_.Category -eq $Category.Id })
    }
    $isAdmin = [bool]$EnvStatus.IsAdministrator

    if ($tools.Count -eq 0) {
        Write-TuiHeader -ViewTitle $Category.Label -IsAdministrator $isAdmin -AppTitle $AppTitle
        Show-PauseMessage -Message "No tools in '$($Category.Label)' yet. Catalog packs land in Phase 3 (see ROADMAP.md)." -Color Yellow
        return
    }

    # Gate admin-only and undetected-optional tools (list shows [!], refuses toggle).
    $settingsForGate = Get-UtilitySettings
    $sysGate = Get-SysinternalsStatus -ConfiguredPath ([string]$settingsForGate.SysinternalsPath)
    $ptInstalled = [bool](Get-PowerToysInstallPath)

    $tools = @($tools | ForEach-Object {
        $copy = $_ | Select-Object *
        $canRun = ((-not $_.RequiresAdmin) -or $isAdmin)
        $reason = ''
        if (-not $canRun) {
            $reason = 'Requires Administrator (press [E] on the dashboard to elevate).'
        } elseif ($_.Category -eq 'sysinternals' -and $_.Id -ne 'sysinternals-install' -and -not $sysGate.Installed) {
            $canRun = $false
            $reason = 'Sysinternals suite not found. Run sysinternals-install (opt-in) or set SysinternalsPath in settings.'
        } elseif ($_.Category -eq 'powertoys' -and $_.Id -ne 'install-powertoys' -and -not $ptInstalled) {
            $canRun = $false
            $reason = 'PowerToys not found. Run install-powertoys (opt-in).'
        } elseif ($_.PSObject.Properties['DetectCommand'] -and $_.DetectCommand -and $_.Id -notlike 'install-*') {
            # Catalog packs are trusted local code (same trust as importing them);
            # Phase 2 runner replaces probes with structured detection.
            $detected = $false
            try { $detected = [bool](Invoke-Expression ([string]$_.DetectCommand)) } catch { $detected = $false }
            if (-not $detected) {
                $canRun = $false
                $reason = 'Not detected. Use its install tool in Optional Features (opt-in).'
            }
        }
        $copy | Add-Member -NotePropertyName 'CanAllow' -NotePropertyValue $canRun -Force
        if (-not $canRun) {
            $copy | Add-Member -NotePropertyName 'SummaryReason' -NotePropertyValue $reason -Force
        }
        $copy
    })

    while ($true) {
        $res = Invoke-TuiMultiSelectList `
            -ViewTitle $Category.Label `
            -IsAdministrator $isAdmin `
            -AppTitle $AppTitle `
            -Items $tools `
            -PrimaryActionLabel 'Run Selected' `
            -CustomKeys @([char]'F') `
            -ExtraHints '[F] Toggle Favorite' `
            -FormatRow {
                param($it)
                return [pscustomobject]@{
                    Badge        = "[$($it.Risk)]"
                    BadgeColor   = Get-RiskColor -RiskLevel $it.Risk
                    Label        = "$($it.Name) — $($it.Target)"
                    TruncateLeft = $false
                    SearchText   = "$($it.Id) $($it.Name) $($it.Description) $($it.Target) $($it.Risk)"
                }
            } `
            -FormatDetail {
                param($it)
                $detail = "$($it.Description) | $($it.ActionType): $($it.Target) | Risk: $($it.Risk)"
                if ($it.Notes) { $detail = "$detail | $($it.Notes)" }
                return $detail
            }

        if ($res.Action -eq 'Back') { return }

        if ($res.Action -eq 'CustomKey' -and $res.Key -eq 'F' -and $res.Current) {
            $favSettings = Get-UtilitySettings
            $favIds = @()
            if ($favSettings.Favorites) {
                $favIds = @(([string]$favSettings.Favorites -split ',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
            }
            if ($favIds -contains $res.Current.Id) {
                $favIds = @($favIds | Where-Object { $_ -ne $res.Current.Id })
                $favMsg = "Removed '$($res.Current.Name)' from Favorites."
            } else {
                $favIds += $res.Current.Id
                $favMsg = "Added '$($res.Current.Name)' to Favorites."
            }
            $favSettings.Favorites = ($favIds -join ',')
            Save-UtilitySettings -Settings $favSettings
            Show-PauseMessage -Message $favMsg -Color Cyan
            continue
        }

        if ($res.Action -eq 'Confirm') {
            if ($res.Selected.Count -eq 0) {
                Show-PauseMessage -Message 'No tools selected. Use Space to select.' -Color Yellow
                continue
            }

            $runSettings = Get-UtilitySettings
            $envForRun = $EnvStatus
            $summaryLines = New-Object System.Collections.Generic.List[string]
            foreach ($tool in $res.Selected) {
                $check = Test-UtilityToolRunnable -Tool $tool -EnvStatus $envForRun -Settings $runSettings
                if (-not $check.CanRun) {
                    $summaryLines.Add("$($tool.Name): SKIPPED - $($check.Reason)")
                    continue
                }

                # Install-location choice for tools that support it: default,
                # drive letter only (same folder, other drive), or full folder.
                $toolInstallDrive = ''
                $toolInstallLocation = ''
                $supportsCustom = ($null -ne $tool.PSObject.Properties['SupportsCustomLocation'] -and [bool]$tool.SupportsCustomLocation)
                if ($check.IsInstallTool -and $supportsCustom) {
                    $defaultLoc = Resolve-UtilityInstallLocation -Tool $tool
                    Write-Host ''
                    Write-Host "  Install location for '$($tool.Name)':" -ForegroundColor White
                    Write-Host "    [1] Default ($($defaultLoc.Path))" -ForegroundColor Cyan
                    Write-Host '    [2] Drive letter only (same folder on another drive)' -ForegroundColor Cyan
                    Write-Host '    [3] Custom install folder' -ForegroundColor Cyan
                    Write-Host '    [Esc] Cancel' -ForegroundColor DarkGray
                    $locCancelled = $false
                    $locDone = $false
                    while (-not $locDone) {
                        $lk = Read-TuiKey
                        if ($lk.Key -eq [ConsoleKey]::Escape) {
                            $locCancelled = $true
                            $locDone = $true
                        } elseif ($lk.KeyChar -eq '1') {
                            $locDone = $true
                        } elseif ($lk.KeyChar -eq '2') {
                            $driveInput = Read-TuiTextInput -Label 'Drive letter' -DefaultValue ''
                            if ($driveInput -match '^[A-Za-z]$') {
                                $toolInstallDrive = $driveInput
                                $locDone = $true
                            } else {
                                Write-Host '  Enter a single drive letter (e.g. D).' -ForegroundColor Yellow
                            }
                        } elseif ($lk.KeyChar -eq '3') {
                            $folderInput = Read-TuiTextInput -Label 'Install folder path' -DefaultValue ''
                            if ($folderInput) {
                                $toolInstallLocation = $folderInput
                                $locDone = $true
                            }
                        }
                    }
                    if ($locCancelled) {
                        $summaryLines.Add("$($tool.Name): CANCELLED")
                        continue
                    }
                    # Persist explicit choices per tool (config/tools/<id>.ini Location=);
                    # choosing [1] Default leaves any saved location untouched.
                    try {
                        if ($toolInstallDrive) {
                            $chosenPath = (Resolve-UtilityInstallLocation -Tool $tool -InstallDrive $toolInstallDrive).Path
                            if ($chosenPath) {
                                Save-UtilityToolConfig -ToolId ([string]$tool.Id) -Values @{ Location = $chosenPath }
                            }
                        } elseif ($toolInstallLocation) {
                            Save-UtilityToolConfig -ToolId ([string]$tool.Id) -Values @{ Location = $toolInstallLocation }
                        }
                    } catch {
                        # Persistence is best-effort; the chosen location still applies to this run.
                    }
                }

                # Console tools may take arguments: prompt with catalog/INI defaults.
                $toolArguments = ''
                if ([string]$tool.ActionType -eq 'Command' -and -not $check.IsInstallTool) {
                    $defaultArgs = ''
                    if ($tool.PSObject.Properties['DefaultArguments'] -and $tool.DefaultArguments) {
                        $defaultArgs = [string]$tool.DefaultArguments
                    } elseif ($tool.PSObject.Properties['Arguments'] -and $tool.Arguments) {
                        $defaultArgs = [string]$tool.Arguments
                    }
                    $toolArguments = Read-TuiTextInput -Label "Arguments for '$($tool.Name)'" -DefaultValue $defaultArgs
                }

                if ([bool]$runSettings.DryRunByDefault) {
                    $dryResult = Invoke-UtilityTool -Tool $tool -EnvStatus $envForRun -Settings $runSettings -Arguments $toolArguments -InstallDrive $toolInstallDrive -InstallLocation $toolInstallLocation -WhatIfMode
                    $dryFirst = (@($dryResult.Output -split "`n") | Where-Object { $_.Trim() } | Select-Object -First 1)
                    if ($dryFirst) {
                        $summaryLines.Add("$($tool.Name): DRY-RUN - $($dryFirst.Trim())")
                    } else {
                        $summaryLines.Add("$($tool.Name): DRY-RUN")
                    }
                    continue
                }

                $confirmed = $true
                if ([string]$tool.Risk -in @('Caution', 'Destructive') -and [bool]$runSettings.ConfirmDestructive) {
                    $confirmed = Read-TuiConfirmation -Prompt "Run '$($tool.Name)'?" -Detail $check.Preview
                }
                if (-not $confirmed) {
                    $summaryLines.Add("$($tool.Name): CANCELLED")
                    continue
                }

                $runResult = Invoke-UtilityTool -Tool $tool -EnvStatus $envForRun -Settings $runSettings -Arguments $toolArguments -InstallDrive $toolInstallDrive -InstallLocation $toolInstallLocation -Confirmed
                $statusWord = if ($runResult.Success) { 'OK' } else { 'FAILED' }
                $firstLine = (@($runResult.Output -split "`n") | Where-Object { $_.Trim() } | Select-Object -First 1)
                if ($firstLine) {
                    $summaryLines.Add("$($tool.Name): $statusWord - $($firstLine.Trim())")
                } else {
                    $summaryLines.Add("$($tool.Name): $statusWord")
                }
            }

            $summaryText = ($summaryLines -join "`n")
            $summaryColor = if ($summaryText -match 'FAILED|SKIPPED') { 'Yellow' } else { 'Green' }
            Show-PauseMessage -Message $summaryText -Color $summaryColor
        }
    }
}

function Show-SettingsView {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [psobject]$EnvStatus,
        [string]$AppTitle = ''
    )

    while ($true) {
        $current = Get-UtilitySettings
        Write-TuiHeader -ViewTitle 'Settings & Configuration' -IsAdministrator ([bool]$EnvStatus.IsAdministrator) -AppTitle $AppTitle
        Write-Host ''

        $toggleLines = @(
            @{ Key = '1'; Label = 'Confirm destructive tools'; Value = [bool]$current.ConfirmDestructive },
            @{ Key = '2'; Label = 'Dry-run by default (TUI runs preview only)'; Value = [bool]$current.DryRunByDefault },
            @{ Key = '3'; Label = 'Logging'; Value = [bool]$current.LogEnabled }
        )
        foreach ($toggle in $toggleLines) {
            $tag = if ($toggle.Value) { '[ON ]' } else { '[OFF]' }
            Write-Host "  [$($toggle.Key)] " -NoNewline -ForegroundColor Cyan
            Write-Host "$tag " -NoNewline -ForegroundColor $(if ($toggle.Value) { 'Green' } else { 'Yellow' })
            Write-Host $toggle.Label -ForegroundColor Gray
        }

        $sysPathDisplay = if ($current.SysinternalsPath) { [string]$current.SysinternalsPath } else { '(auto-detect)' }
        Write-Host '  [4] ' -NoNewline -ForegroundColor Cyan
        Write-Host "Sysinternals path: " -NoNewline -ForegroundColor Gray
        Write-Host $sysPathDisplay -ForegroundColor White
        Write-Host '  [5] ' -NoNewline -ForegroundColor Cyan
        Write-Host "Log retention days: " -NoNewline -ForegroundColor Gray
        Write-Host ([string]$current.LogRetentionDays) -ForegroundColor White
        Write-Host '  [6] ' -NoNewline -ForegroundColor Cyan
        Write-Host "Favorites: " -NoNewline -ForegroundColor Gray
        Write-Host $(if ($current.Favorites) { [string]$current.Favorites } else { '(none — press F in a list)' }) -ForegroundColor White

        Write-Host ''
        Write-TuiFooter -HintText '[1-3] Toggle  [4-5] Edit  [Esc] Back (saved immediately)'

        $k = Read-TuiKey
        if ($k.Key -eq [ConsoleKey]::Escape -or $k.Key -eq [ConsoleKey]::Q) { return }

        switch ($k.KeyChar) {
            '1' {
                $current.ConfirmDestructive = -not [bool]$current.ConfirmDestructive
                Save-UtilitySettings -Settings $current
            }
            '2' {
                $current.DryRunByDefault = -not [bool]$current.DryRunByDefault
                Save-UtilitySettings -Settings $current
            }
            '3' {
                $current.LogEnabled = -not [bool]$current.LogEnabled
                Save-UtilitySettings -Settings $current
            }
            '4' {
                $val = Read-TuiTextInput -Label 'Sysinternals path (blank = auto-detect)' -DefaultValue ([string]$current.SysinternalsPath)
                $current.SysinternalsPath = [string]$val
                Save-UtilitySettings -Settings $current
            }
            '5' {
                $val = Read-TuiTextInput -Label 'Log retention days (0 = keep forever)' -DefaultValue ([string]$current.LogRetentionDays)
                $parsedDays = 0
                if ([int]::TryParse($val, [ref]$parsedDays) -and $parsedDays -ge 0) {
                    $current.LogRetentionDays = $parsedDays
                    Save-UtilitySettings -Settings $current
                }
            }
        }
    }
}

function Start-UtilityManagerTuiLoop {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$EntryScriptPath,
        [Parameter(Mandatory = $true)]
        [string]$RepoRoot,
        [string]$AppVersion = ''
    )

    $g = Get-TuiGlyphs
    if (-not $AppVersion) {
        # Single version source: repo-root VERSION (fallback for dev trees).
        try {
            $versionFile = Join-Path $RepoRoot 'VERSION'
            if (Test-Path -LiteralPath $versionFile) {
                $AppVersion = (Get-Content -LiteralPath $versionFile -Raw).Trim()
            }
        } catch {
            $AppVersion = ''
        }
    }
    if (-not $AppVersion) { $AppVersion = '0.0.0-dev' }
    $appTitle = "WINDOWS UTILITY MANAGER v$AppVersion"
    $catalog = Get-UtilityCatalog -RepoRoot $RepoRoot
    $settings = Get-UtilitySettings
    $sysStatus = Get-SysinternalsStatus -ConfiguredPath ([string]$settings.SysinternalsPath)

    $cursor = 0
    while ($true) {
        $envStatus = Get-UtilityEnvironmentStatus

        # Rebuild actions each frame so Favorites/Settings reflect INI edits.
        $settingsNow = Get-UtilitySettings
        $favIdsNow = @()
        if ($settingsNow.Favorites) {
            $favIdsNow = @(([string]$settingsNow.Favorites -split ',') | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        }
        $menuItems = @()
        if ($favIdsNow.Count -gt 0) {
            $favTools = @($catalog.Tools | Where-Object { $_.Id -in $favIdsNow })
            $menuItems += @{ Key = '1'; Id = 'favorites'; Title = 'Favorites'; Desc = "$($favTools.Count) tools"; Category = [pscustomobject]@{ Id = 'favorites'; Label = 'Favorites' }; ToolsOverride = $favTools; Special = '' }
        }
        foreach ($category in $catalog.Categories) {
            $count = @($catalog.Tools | Where-Object { $_.Category -eq $category.Id }).Count
            $menuItems += @{ Key = [string]($menuItems.Count + 1); Id = $category.Id; Title = $category.Label; Desc = "$count tools"; Category = $category; ToolsOverride = $null; Special = '' }
        }
        $menuItems += @{ Key = [string]($menuItems.Count + 1); Id = 'settings'; Title = 'Settings & Configuration'; Desc = 'config/app.ini'; Category = $null; ToolsOverride = $null; Special = 'settings' }
        if ($cursor -ge $menuItems.Count) { $cursor = $menuItems.Count - 1 }

        Write-TuiHeader -ViewTitle 'Dashboard' -IsAdministrator ([bool]$envStatus.IsAdministrator) -AppTitle $appTitle

        # Two-pane dashboard: ACTIONS (left) + DETAILS & STATUS (right)
        $dimDash = Get-ConsoleDimensions
        $leftW = [Math]::Max(32, [Math]::Min(56, [Math]::Floor($dimDash.Width * 0.44)))
        $rightW = [Math]::Max(24, $dimDash.Width - $leftW - 1)
        $leftInner = [Math]::Max(1, $leftW - 2)
        $rightInner = [Math]::Max(1, $rightW - 2)
        $leftBorder = [ConsoleColor]::Cyan
        $rightBorder = [ConsoleColor]::Gray
        $highlightBg = [ConsoleColor]::DarkBlue

        $privValue = if ($envStatus.IsAdministrator) { 'Administrator' } else { 'Standard (read-only)' }
        $privColor = if ($envStatus.IsAdministrator) { 'Green' } else { 'Yellow' }
        $customCount = @($catalog.CustomModules).Count
        $rightLines = @(
            @{ Kind = 'kv'; Label = 'Tools'; Value = [string]$catalog.Tools.Count; ValueColor = 'White' },
            @{ Kind = 'kv'; Label = 'Categories'; Value = [string]$catalog.Categories.Count; ValueColor = 'White' },
            @{ Kind = 'kv'; Label = 'Custom Modules'; Value = [string]$customCount; ValueColor = 'White' },
            @{ Kind = 'kv'; Label = 'Privilege'; Value = $privValue; ValueColor = $privColor },
            @{ Kind = 'kv'; Label = 'PowerShell'; Value = "PS $($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"; ValueColor = 'White' },
            @{ Kind = 'kv'; Label = 'Sysinternals'; Value = $(if ($sysStatus.Installed) { 'Installed (optional)' } else { 'Not found (optional)' }); ValueColor = $(if ($sysStatus.Installed) { 'Green' } else { 'Gray' }) },
            @{ Kind = 'sep' },
            @{ Kind = 'text'; Text = 'NOTES:'; Fg = 'White' }
        )
        if ($catalog.Errors.Count -gt 0) {
            $rightLines += @{ Kind = 'text'; Text = "Catalog errors: $($catalog.Errors.Count) (run with -List)"; Fg = 'Red' }
        } elseif (-not $envStatus.IsAdministrator) {
            $rightLines += @{ Kind = 'text'; Text = 'Running in READ-ONLY mode.'; Fg = 'Yellow' }
            $rightLines += @{ Kind = 'text'; Text = 'Press [E] to relaunch elevated.'; Fg = 'Yellow' }
        } else {
            $rightLines += @{ Kind = 'text'; Text = 'Running as Administrator.'; Fg = 'Green' }
            $rightLines += @{ Kind = 'text'; Text = 'All actions available.'; Fg = 'Gray' }
        }

        $totalLines = [Math]::Max($menuItems.Count + 2, $rightLines.Count + 2)
        $kvLabelW = 16

        for ($i = 0; $i -lt $totalLines; $i++) {
            if ($i -eq 0) {
                Write-Host ($g.TLq + $g.BTop + ' ') -NoNewline -ForegroundColor $leftBorder
                Write-Host 'ACTIONS' -NoNewline -ForegroundColor Cyan
                Write-Host (' ' + ($g.BTop * [Math]::Max(0, $leftW - 12)) + $g.TRq) -NoNewline -ForegroundColor $leftBorder
            } elseif ($i -eq $totalLines - 1) {
                Write-Host ($g.BLq + ($g.BBottom * [Math]::Max(0, $leftW - 2)) + $g.BRq) -NoNewline -ForegroundColor $leftBorder
            } elseif (($i - 1) -lt $menuItems.Count) {
                $m = $menuItems[$i - 1]
                $isCur = (($i - 1) -eq $cursor)
                $ptr = if ($isCur) { $g.Ptr } else { ' ' }
                $keySeg = " $ptr [$($m.Key)] "
                $avail = [Math]::Max(10, $leftInner - $keySeg.Length)
                $titleFit = Format-TruncatedText -Text $m.Title -MaxLength $avail
                $descFit = ''
                $descRoom = $avail - $titleFit.Length - 3
                if ($descRoom -ge 8) {
                    $descFit = Format-TruncatedText -Text " — $($m.Desc)" -MaxLength $descRoom
                }
                $trailLen = [Math]::Max(0, $leftInner - $keySeg.Length - $titleFit.Length - $descFit.Length)
                $trail = ' ' * $trailLen

                Write-Host $g.BLeft -NoNewline -ForegroundColor $leftBorder
                if ($isCur) {
                    Write-Host $keySeg -NoNewline -ForegroundColor White -BackgroundColor $highlightBg
                    Write-Host $titleFit -NoNewline -ForegroundColor White -BackgroundColor $highlightBg
                    Write-Host ($descFit + $trail) -NoNewline -ForegroundColor Gray -BackgroundColor $highlightBg
                } else {
                    Write-Host $keySeg -NoNewline -ForegroundColor DarkCyan
                    Write-Host $titleFit -NoNewline -ForegroundColor White
                    Write-Host ($descFit + $trail) -NoNewline -ForegroundColor DarkGray
                }
                Write-Host $g.BRight -NoNewline -ForegroundColor $leftBorder
            } else {
                Write-Host $g.BLeft -NoNewline -ForegroundColor $leftBorder
                Write-Host (' ' * $leftInner) -NoNewline
                Write-Host $g.BRight -NoNewline -ForegroundColor $leftBorder
            }

            Write-Host ' ' -NoNewline

            if ($i -eq 0) {
                $rTitle = 'DETAILS & STATUS'
                Write-Host ($g.TLq + $g.BTop + ' ') -NoNewline -ForegroundColor $rightBorder
                Write-Host $rTitle -NoNewline -ForegroundColor White
                Write-Host (' ' + ($g.BTop * [Math]::Max(0, $rightW - 5 - $rTitle.Length)) + $g.TRq) -ForegroundColor $rightBorder
            } elseif ($i -eq $totalLines - 1) {
                Write-Host ($g.BLq + ($g.BBottom * [Math]::Max(0, $rightW - 2)) + $g.BRq) -ForegroundColor $rightBorder
            } else {
                $rl = $null
                if (($i - 1) -lt $rightLines.Count) { $rl = $rightLines[$i - 1] }

                Write-Host $g.BLeft -NoNewline -ForegroundColor $rightBorder
                if ($null -eq $rl) {
                    Write-Host (' ' * $rightInner) -NoNewline
                } elseif ($rl.Kind -eq 'sep') {
                    Write-Host (' ' + ($g.BTop * [Math]::Max(0, $rightInner - 2)) + ' ') -NoNewline -ForegroundColor DarkGray
                } elseif ($rl.Kind -eq 'kv') {
                    $valFit = Format-TruncatedText -Text ([string]$rl.Value) -MaxLength ([Math]::Max(0, $rightInner - 2 - $kvLabelW - 3))
                    $labelSeg = ' ' + ([string]$rl.Label).PadRight($kvLabelW) + ' : '
                    Write-Host $labelSeg -NoNewline -ForegroundColor Gray
                    Write-Host $valFit -NoNewline -ForegroundColor $rl.ValueColor
                    $usedLen = $labelSeg.Length + $valFit.Length
                    if ($usedLen -lt $rightInner) { Write-Host (' ' * ($rightInner - $usedLen)) -NoNewline }
                } else {
                    $fit = Format-TruncatedText -Text ([string]$rl.Text) -MaxLength ([Math]::Max(0, $rightInner - 2))
                    $line = ' ' + $fit
                    if ($line.Length -lt $rightInner) { $line = $line + (' ' * ($rightInner - $line.Length)) }
                    Write-Host $line -NoNewline -ForegroundColor $rl.Fg
                }
                Write-Host $g.BRight -ForegroundColor $rightBorder
            }
        }

        $elevHint = if (-not $envStatus.IsAdministrator) { '[E] Elevate Admin  ' } else { '' }
        Write-TuiFooter -HintText "[Up/Dn] Navigate  [Enter / 1-9] Open  [/] Search  $elevHint[R] Refresh  [Q] Quit"

        $k = Read-TuiKey
        $selectedItem = $null
        switch ($k.Key) {
            ([ConsoleKey]::UpArrow)   { $cursor = if ($cursor -gt 0) { $cursor - 1 } else { $menuItems.Count - 1 } }
            ([ConsoleKey]::DownArrow) { $cursor = ($cursor + 1) % $menuItems.Count }
            ([ConsoleKey]::Enter)     { $selectedItem = $menuItems[$cursor] }
            ([ConsoleKey]::Q)         { Clear-Host; return }
            ([ConsoleKey]::Escape)    { Clear-Host; return }
            ([ConsoleKey]::R)         { $catalog = Get-UtilityCatalog -RepoRoot $RepoRoot; $sysStatus = Get-SysinternalsStatus -ConfiguredPath ([string]$settings.SysinternalsPath); continue }
            ([ConsoleKey]::E)         {
                if (-not $envStatus.IsAdministrator) {
                    try {
                        Request-ElevatedRestart -EntryScriptPath $EntryScriptPath
                        return
                    } catch {
                        Show-PauseMessage -Message "Elevation cancelled or failed: $($_.Exception.Message)" -Color Yellow
                    }
                }
            }
            default {
                if ($k.KeyChar -eq '/') {
                    $query = Read-TuiTextInput -Label 'Search all tools' -DefaultValue ''
                    if ($query) {
                        $found = @($catalog.Tools | Where-Object { "$($_.Id) $($_.Name) $($_.Description) $($_.Target)" -like "*$query*" })
                        if ($found.Count -eq 0) {
                            Show-PauseMessage -Message "No tools match '$query'." -Color Yellow
                        } else {
                            $searchCategory = [pscustomobject]@{ Id = 'search'; Label = "Search: $query" }
                            Show-CategoryToolsView -Catalog $catalog -Category $searchCategory -EnvStatus $envStatus -AppTitle $appTitle -ToolsOverride $found
                        }
                    }
                } elseif ($k.KeyChar -ge '1' -and $k.KeyChar -le '9') {
                    $idx = [int][string]$k.KeyChar - 1
                    if ($idx -lt $menuItems.Count) {
                        $selectedItem = $menuItems[$idx]
                        $cursor = $idx
                    }
                }
            }
        }

        if ($null -ne $selectedItem) {
            if ($selectedItem.Special -eq 'settings') {
                Show-SettingsView -EnvStatus $envStatus -AppTitle $appTitle
            } elseif ($selectedItem.Id -eq 'favorites') {
                Show-CategoryToolsView -Catalog $catalog -Category $selectedItem.Category -EnvStatus $envStatus -AppTitle $appTitle -ToolsOverride $selectedItem.ToolsOverride
            } else {
                Show-CategoryToolsView -Catalog $catalog -Category $selectedItem.Category -EnvStatus $envStatus -AppTitle $appTitle
            }
        }
    }
}

Export-ModuleMember -Function @('Start-UtilityManagerTuiLoop')
