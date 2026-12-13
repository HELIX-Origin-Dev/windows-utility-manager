---
title: "Getting Started"
description: "Windows 10/11 - Windows PowerShell 5.1 (built in) or PowerShell 7+ ( pwsh ) — the launcher prefers pwsh when present"
slug: "user/getting-started"
category: "User"
weight: 1
---

## Requirements

- Windows 10/11
- Windows PowerShell 5.1 (built in) **or** PowerShell 7+ (`pwsh`) — the launcher prefers `pwsh` when present

> [!NOTE]
> No dependencies and nothing to install: the modules are pure PowerShell, and the double-click launcher sets a UTF-8 console so the TUI borders render correctly in Windows Terminal, the PowerShell console, and legacy `conhost.exe` alike.

## Launch

Double-click `Start-WindowsUtilityManager.cmd`, or run:

```powershell
.\Start-WindowsUtilityManager.ps1
```

The TUI opens on the Dashboard: categories on the left (ACTIONS), live status on the right (DETAILS & STATUS). Use `Up`/`Down` + `Enter` (or number keys) to open a category, `/` to search (inside a list to filter, on the Dashboard to search **all** tools), `F` on a tool to pin it as a Favorite, and `Esc`/`Q` to go back or quit. Press `E` anywhere on the Dashboard to relaunch elevated as Administrator — admin-only tools stay gated until then.

```mermaid
flowchart LR
    Launch["Launch<br/>(double-click .cmd or .ps1)"] --> Dash["Dashboard<br/>categories + status"]
    Dash -->|"E (optional)"| Elev["Relaunch elevated<br/>as Administrator"]
    Elev --> Dash
    Dash -->|"Enter / number"| Cat["Category tool list"]
    Cat -->|"Enter"| Preview["Preview + confirm<br/>(risk-based)"]
    Preview --> Done["Execute + log"]
```

## Headless check

```powershell
.\Start-WindowsUtilityManager.ps1 -List
.\Start-WindowsUtilityManager.ps1 -List -Json
.\Start-WindowsUtilityManager.ps1 -Version
```

## Custom tools

Drop a `*.psm1` pack exporting `Get-CustomTools` into `src/Modules/` (see `src/Modules/_example.disabled.psm1`) and restart — custom tools appear under **Custom Tools** automatically.

## Next steps

- [TUI Navigation & Views](/user/tui-guide/) — keyboard map, live search, favorites, and elevation.
- [Headless CLI & Automation](/user/cli-reference/) — the full flag reference with `-WhatIf`/`-Force`/`-Json` semantics.
- [Architecture & Modules](/developer/architecture/) — how Config, Catalog, and ToolRunner fit together.
