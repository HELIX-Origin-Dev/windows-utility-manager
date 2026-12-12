================================================================================
WINDOWS UTILITY MANAGER - DOCUMENTATION (Windows Only)
================================================================================

PURPOSE
-------
Windows Utility Manager is a compact PowerShell 5.1 & 7+ TUI and CLI built by
HELIX Origin: a single place for managing the built-in native Windows
administrative tools and utilities, without memorizing MMC snap-in names,
netsh incantations, or buried Settings pages.

WHAT IT DOES
------------
- One catalog for every native tool: system repair (DISM/SFC), shell/UI/audio,
  network & NetOps, storage & cleanup, diagnostics, security & Defender,
  quick admin tools, power & boot, WinGet maintenance, and optional
  Sysinternals suite tools (only when installed; install is opt-in only).
- Compact two-pane TUI: cyan title bar, action/list panel beside a
  DETAILS & STATUS panel, segmented hint footer. Arrow-key lists with live
  search and a selection progress bar.
- Safe by default: Safe/Caution/Destructive tiers, dry-run previews,
  confirmation for destructive tools, scoped one-key elevation.
- Headless CLI: -List, -Version, -Json today; -Run <id> with the Phase 2
  runner.
- Drop-in custom packs: add a .psm1 exporting Get-CustomTools to src/Modules.

LAUNCH
------
Double-click Start-WindowsUtilityManager.cmd, or run:
  powershell -ExecutionPolicy Bypass -File .\Start-WindowsUtilityManager.ps1
  pwsh -ExecutionPolicy Bypass -File .\Start-WindowsUtilityManager.ps1

REQUIREMENTS
------------
Windows 10/11, Windows PowerShell 5.1 (built in) or PowerShell 7+.
No other dependencies.

STATUS
------
Planning / scaffold phase. See ROADMAP.md in the repository for the phased
revival plan and catalog schema.

HELIX Origin Dev
================================================================================
