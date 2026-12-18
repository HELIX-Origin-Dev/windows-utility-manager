Set-StrictMode -Version Latest

# Views.psm1 — screen logic on the shared three-pane frame (Frame.psm1).
# View logic, key handling, gating, and flows are preserved from the
# pre-three-pane version; rendering goes through Draw-ThreePane (left
# actions/list, DETAILS & STATUS right, CONSOLE tail below, framed bar).

function Show-PauseMessage {
    param(
        [string]$Message,
        [ConsoleColor]$Color = 'Green'
    )
    $msgLines = @($Message -split "`n")
    foreach ($ml in $msgLines) { Add-TuiConsoleLine -Line $ml }
    $detailLines = @($msgLines) + @('', 'Press any key to continue...')
    $null = Draw-ThreePane -Key "pause|$Message" -Title 'WUM' -LeftTitle 'MESSAGE' `
        -LeftLines @('Press any key to continue...') -DetailLines $detailLines `
        -BottomLeft 'Press any key to continue' -BottomRight 'Message'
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
                    $locCancelled = $false
                    $locDone = $false
                    while (-not $locDone) {
                        $null = Draw-ThreePane -Key 'install-location' -Title 'Install Location' `
                            -RightText (Get-TuiRightText -IsAdministrator $isAdmin) -LeftTitle 'LOCATION' `
                            -LeftLines @("[1] Default ($($defaultLoc.Path))", '[2] Drive letter only (same folder on another drive)', '[3] Custom install folder', '[Esc] Cancel') `
                            -DetailLines @("Install location for '$($tool.Name)':") `
                            -BottomLeft '[1] Default  [2] Drive  [3] Custom Folder  [Esc] Cancel' -BottomRight $tool.Name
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
                                Add-TuiConsoleLine -Line 'Enter a single drive letter (e.g. D).'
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

        $toggleLines = @(
            @{ Key = '1'; Label = 'Confirm destructive tools'; Value = [bool]$current.ConfirmDestructive },
            @{ Key = '2'; Label = 'Dry-run by default (TUI runs preview only)'; Value = [bool]$current.DryRunByDefault },
            @{ Key = '3'; Label = 'Logging'; Value = [bool]$current.LogEnabled }
        )
        $leftLines = @()
        foreach ($toggle in $toggleLines) {
            $tag = if ($toggle.Value) { '[ON ]' } else { '[OFF]' }
            $leftLines += "[$($toggle.Key)] $tag $($toggle.Label)"
        }
        $sysPathDisplay = if ($current.SysinternalsPath) { [string]$current.SysinternalsPath } else { '(auto-detect)' }
        $leftLines += "[4] Sysinternals path: $sysPathDisplay"
        $leftLines += "[5] Log retention days: $($current.LogRetentionDays)"
        $leftLines += "[6] Favorites: $(if ($current.Favorites) { [string]$current.Favorites } else { '(none — press F in a list)' })"

        $null = Draw-ThreePane -Key 'settings' -Title 'Settings & Configuration' `
            -RightText (Get-TuiRightText -IsAdministrator ([bool]$EnvStatus.IsAdministrator)) -LeftTitle 'SETTINGS' `
            -LeftLines $leftLines -DetailLines @('Changes save immediately on toggle/edit.') `
            -BottomLeft '[1-3] Toggle  [4-5] Edit  [Esc] Back (saved immediately)' -BottomRight 'Settings'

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
    $appTitle = "WUM v$AppVersion"
    $catalog = Get-UtilityCatalog -RepoRoot $RepoRoot
    $settings = Get-UtilitySettings
    $sysStatus = Get-SysinternalsStatus -ConfiguredPath ([string]$settings.SysinternalsPath)

    try { [Console]::CursorVisible = $false } catch { }
    $cursor = 0
    try {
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

            $privValue = if ($envStatus.IsAdministrator) { 'Administrator' } elseif (Test-ElevatedBrokerActive) { 'Standard (elevated worker active)' } else { 'Standard (read-only)' }
            $customCount = @($catalog.CustomModules).Count
            $detailLines = @(
                "Tools: $($catalog.Tools.Count)",
                "Categories: $($catalog.Categories.Count)",
                "Custom Modules: $customCount",
                "Privilege: $privValue",
                "PowerShell: PS $($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)",
                "Sysinternals: $(if ($sysStatus.Installed) { 'Installed (optional)' } else { 'Not found (optional)' })",
                '',
                'NOTES:'
            )
            if ($catalog.Errors.Count -gt 0) {
                $detailLines += "Catalog errors: $($catalog.Errors.Count) (run with -List)"
            } elseif (Test-ElevatedBrokerActive) {
                $detailLines += 'Admin tools run via the hidden elevated worker in this window.'
            } elseif (-not $envStatus.IsAdministrator) {
                $detailLines += 'Running in READ-ONLY mode.'
                $detailLines += 'Press [E] to start the hidden elevated worker.'
            } else {
                $detailLines += 'Running as Administrator.'
                $detailLines += 'All actions available.'
            }

            $leftLines = @()
            for ($i = 0; $i -lt $menuItems.Count; $i++) {
                $mark = if ($i -eq $cursor) { [string]$g.Ptr } else { ' ' }
                $leftLines += "$mark [$($menuItems[$i].Key)] $($menuItems[$i].Title)"
            }
            $leftLines += ''
            $leftLines += $menuItems[$cursor].Desc

            $elevHint = if (-not $envStatus.IsAdministrator -and -not (Test-ElevatedBrokerActive)) { '[E] Elevate Admin  ' } else { '' }
            $null = Draw-ThreePane -Key 'dashboard' -Title "$appTitle - Dashboard" `
                -RightText (Get-TuiRightText -IsAdministrator ([bool]$envStatus.IsAdministrator)) -LeftTitle 'ACTIONS' `
                -LeftLines $leftLines -DetailLines $detailLines `
                -BottomLeft "[Up/Dn] Navigate  [Enter / 1-9] Open  [/] Search  $elevHint[R] Refresh  [Q] Quit" -BottomRight 'Dashboard'

            $k = Read-TuiKey
            $selectedItem = $null
            switch ($k.Key) {
                ([ConsoleKey]::UpArrow)   { $cursor = if ($cursor -gt 0) { $cursor - 1 } else { $menuItems.Count - 1 } }
                ([ConsoleKey]::DownArrow) { $cursor = ($cursor + 1) % $menuItems.Count }
                ([ConsoleKey]::Enter)     { $selectedItem = $menuItems[$cursor] }
                ([ConsoleKey]::Q)         { Stop-ElevatedBroker; Clear-Host; return }
                ([ConsoleKey]::Escape)    { Stop-ElevatedBroker; Clear-Host; return }
                ([ConsoleKey]::R)         { $catalog = Get-UtilityCatalog -RepoRoot $RepoRoot; $sysStatus = Get-SysinternalsStatus -ConfiguredPath ([string]$settings.SysinternalsPath); continue }
                ([ConsoleKey]::E)         {
                    if (-not $envStatus.IsAdministrator -and -not (Test-ElevatedBrokerActive)) {
                        try {
                            if (Start-ElevatedBroker -EntryScriptPath $EntryScriptPath) {
                                Reset-TuiFrame
                            } else {
                                Show-PauseMessage -Message 'Elevation cancelled or failed: broker did not signal ready (UAC declined or timed out).' -Color Yellow
                            }
                        } catch {
                            Show-PauseMessage -Message "Elevation cancelled or failed: $($_.Exception.Message)" -Color Yellow
                        }
                    }
                }
                default {
                    if ($k.KeyChar -eq '/') {
                        $query = Read-TuiTextInput -Label 'Search all tools' -DefaultValue ''
                        Add-TuiConsoleLine -Line "Search: $query"
                        if ($query) {
                            $found = @($catalog.Tools | Where-Object { "$($_.Id) $($_.Name) $($_.Description) $($_.Target)" -like "*$query*" })
                            if ($found.Count -eq 0) {
                                Show-PauseMessage -Message "No tools match '$query'." -Color Yellow
                            } else {
                                $searchCategory = [pscustomobject]@{ Id = 'search'; Label = "Search: $query" }
                                Show-CategoryToolsView -Catalog $catalog -Category $searchCategory -EnvStatus $envStatus -AppTitle $appTitle -ToolsOverride $found
                                Reset-TuiFrame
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
                Reset-TuiFrame
            }
        }
    } catch {
        $errText = ($_ | Out-String)
        $logPath = Join-Path $RepoRoot 'logs\utility-manager-tui.log'
        try {
            $null = New-Item -ItemType Directory -Path (Split-Path -Parent $logPath) -Force
            $nl = [Environment]::NewLine
            ('[' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ']' + $nl + $errText + $nl + '---' + $nl) | Out-File -LiteralPath $logPath -Append -Encoding utf8
        } catch { }
        try { [Console]::CursorVisible = $true } catch { }
        Clear-Host
        Write-Host 'Windows Utility Manager — crashed. Error:' -ForegroundColor Red
        Write-Host $errText -ForegroundColor Yellow
        Write-Host "Full error logged to: $logPath" -ForegroundColor Gray
        Write-Host 'Press any key to exit...'
        try { $null = [Console]::ReadKey($true) } catch { }
        exit 1
    } finally {
        try { [Console]::CursorVisible = $true } catch { }
    }
}

Export-ModuleMember -Function @('Start-UtilityManagerTuiLoop')
