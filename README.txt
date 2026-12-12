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
- One catalog of 213 tools in 12 built-in categories: system repair
  (DISM/SFC), shell/UI/audio, network & NetOps, storage & cleanup,
  diagnostics, security & Defender, quick admin tools, power & boot, WinGet
  maintenance, Sysinternals (per-tool, when installed), PowerToys
  (per-module, when installed), and Optional Features companion tools.
  Custom packs can be dropped into src/Modules automatically.
- Compact two-pane TUI: cyan title bar, action/list panel beside a
  DETAILS & STATUS panel, segmented hint footer. Live search, favorites
  pinning (F), per-tool argument prompts, and install-location choices.
- Safe by default: Safe/Caution/Destructive tiers, dry-run previews,
  confirmation for destructive tools, scoped one-key elevation. Optional
  installs (Sysinternals, PowerToys, PowerShell 7, ...) are explicit
  opt-in tools only - never automatic.
- Headless CLI parity: -List (with -Category/-Search filters), -Run <id>
  with -WhatIf/-Force/-Json and -InstallDrive/-InstallLocation, -Version.
- Modular configuration in the shipped config/ folder (INI files).
  Version is read from the VERSION file.

LAUNCH
------
Double-click Start-WindowsUtilityManager.cmd, or run:
  powershell -ExecutionPolicy Bypass -File .\Start-WindowsUtilityManager.ps1
  pwsh -ExecutionPolicy Bypass -File .\Start-WindowsUtilityManager.ps1

REQUIREMENTS
------------
Windows 10/11, Windows PowerShell 5.1 (built in) or PowerShell 7+.
No other dependencies.

Full documentation: https://windows-utility-manager.helix-origin.club/

HELIX Origin Dev
================================================================================
