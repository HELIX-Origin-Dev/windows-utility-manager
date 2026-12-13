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

## Launch

Double-click `Start-WindowsUtilityManager.cmd`, or run:

```powershell
.\Start-WindowsUtilityManager.ps1
```

The TUI opens on the Dashboard: categories on the left (ACTIONS), live status on the right (DETAILS & STATUS). Use `Up`/`Down` + `Enter` (or number keys) to open a category, `/` to search (inside a list to filter, on the Dashboard to search **all** tools), `F` on a tool to pin it as a Favorite, and `Esc`/`Q` to go back or quit. Press `E` anywhere on the Dashboard to relaunch elevated as Administrator — admin-only tools stay gated until then.

## Headless check

```powershell
.\Start-WindowsUtilityManager.ps1 -List
.\Start-WindowsUtilityManager.ps1 -List -Json
.\Start-WindowsUtilityManager.ps1 -Version
```

## Custom tools

Drop a `*.psm1` pack exporting `Get-CustomTools` into `src/Modules/` (see `src/Modules/_example.disabled.psm1`) and restart — custom tools appear under **Custom Tools** automatically.
