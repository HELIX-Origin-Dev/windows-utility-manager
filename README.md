<p align="center">
  <img src=".github/branding/banners/readme-banner-1280x320.png" alt="Windows Utility Manager Banner" width="100%" />
</p>

# Windows Utility Manager

<p>
  <a href="https://github.com/HELIX-Origin-Dev/windows-utility-manager/actions/workflows/ci.yml"><img src="https://img.shields.io/github/actions/workflow/status/HELIX-Origin-Dev/windows-utility-manager/ci.yml?branch=main&amp;label=CI&amp;style=plastic&amp;labelColor=090b12" alt="CI" height="22" /></a>
  <a href="https://windows-utility-manager.helix-origin.club/"><img src="https://img.shields.io/github/actions/workflow/status/HELIX-Origin-Dev/windows-utility-manager/pages.yml?branch=main&amp;label=Docs&amp;style=plastic&amp;labelColor=090b12" alt="Docs" height="22" /></a>
  <a href="https://github.com/HELIX-Origin-Dev/windows-utility-manager/releases"><img src="https://img.shields.io/github/v/release/HELIX-Origin-Dev/windows-utility-manager?display_name=tag&amp;label=Release&amp;style=plastic&amp;labelColor=090b12&amp;color=f43f5e" alt="Release" height="22" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-38bdf8?style=plastic&amp;labelColor=090b12" alt="License: MIT" height="22" /></a>
</p>

A compact, keyboard-driven **PowerShell 5.1 & 7+ TUI and CLI** by **HELIX Origin** — a single place for the built-in native Windows administrative tools and utilities, without memorizing MMC snap-in names, `netsh` incantations, or buried Settings pages.

Open one window: browse **213 catalog tools** by category in a three-pane terminal UI, preview exactly what will run, confirm anything destructive, and go. Every tool is catalog data and every tool also runs headless by id with the same safety gates.

- **Documentation:** [windows-utility-manager.helix-origin.club](https://windows-utility-manager.helix-origin.club/)
- **HELIX Origin Portal:** [www.helix-origin.club](https://www.helix-origin.club/)

---

## Key Features

- **One catalog for every native tool:** 12 built-in categories (repair, shell, network, storage, diagnostics, security, admin tools, power, WinGet, Sysinternals, PowerToys, Optional Features) plus auto-discovered custom packs — Sysinternals mapped per-tool (78 entries), PowerToys per-module (41), companion tools as detected launch + opt-in install pairs (17).
- **Safe by default:** `Safe` / `Caution` / `Destructive` risk tiers, dry-run previews, confirmation gates, scoped one-key UAC elevation (`E`). Nothing runs silently — optional installs (Sysinternals, PowerToys, PowerShell 7, and other companions) are explicit opt-in winget tools only, never automatic.
- **Compact three-pane TUI:** aligned rounded panels, console output tail, cursor-glyph marking, live `/` search (including global search from the Dashboard), `F` favorites pinning, per-tool argument prompts for console tools, an install-location choice (drive letter or full folder, persisted per tool), and a framed segmented hint bar — the shared HELIX console layout. Frames update in place (no flicker) and the window is never auto-maximized.
- **Headless CLI parity:** every tool runs by id (`-Run`, `-WhatIf`, `-Force`, `-Json`); `-List` filters by `-Category` and `-Search` for scripting.
- **Modular config:** hand-editable INI files at the project root (`config/app.ini`, `config/categories/<id>.ini`, `config/tools/<tool-id>.ini`) plus a single-source `VERSION` file.
- **Dual-shell, zero dependencies:** Windows PowerShell 5.1 and PowerShell 7+ with no third-party requirements. Windows-only by design.

---

## Quick Start

### Launch Interactive TUI

Double-click `Start-WindowsUtilityManager.cmd`, or run from PowerShell 5.1 / 7+:

```powershell
.\Start-WindowsUtilityManager.ps1
```

> Without Administrator privileges the TUI opens safely in **Read-Only** mode. Press `E` on the Dashboard to relaunch elevated via UAC. Press `F` on any tool to pin/unpin it as a Favorite.

### Headless CLI Examples

```powershell
# List the full catalog (grouped by category)
.\Start-WindowsUtilityManager.ps1 -List

# Filter by category or free text, as JSON for tooling
.\Start-WindowsUtilityManager.ps1 -List -Json -Category repair
.\Start-WindowsUtilityManager.ps1 -List -Json -Search sysinternals

# Preview a tool without executing anything
.\Start-WindowsUtilityManager.ps1 -Run sysinternals-install -WhatIf

# Run a gated tool non-interactively, onto another drive
.\Start-WindowsUtilityManager.ps1 -Run sysinternals-install -Force -InstallDrive D
```

---

## Project Structure

```text
windows-utility-manager/
├── Start-WindowsUtilityManager.ps1   # Interactive TUI & headless CLI entrypoint
├── Start-WindowsUtilityManager.cmd   # Double-click launcher (prefers pwsh, falls back to powershell)
├── VERSION                           # Single version source (read by TUI title bar and CLI)
├── config/                           # Modular INI config (app.ini, categories/, tools/)
├── src/
│   ├── Core/                         # Config (modular INI), Elevation, Catalog loader/validator, ToolRunner (safety gates)
│   ├── Catalog/                      # Built-in tool packs, one per category (definitions only)
│   ├── Modules/                      # Drop-in custom packs (auto-discovered Get-CustomTools)
│   └── UI/                           # Theme, Frame, Controls, Views (three-pane TUI)
├── portal/                       # Obsidian-theme documentation site (source in portal/_docs/)
└── tests/                            # Modular zero-dependency test suites (runner + per-area suites)
```

Add tools by adding catalog definitions — core code never hard-codes individual tools. See the [catalog authoring guide](https://windows-utility-manager.helix-origin.club/developer/catalog-authoring.html) for custom packs.

---

## Testing

```powershell
# Full suite (works on both Windows PowerShell 5.1 and PowerShell 7+)
pwsh -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1

# Targeted suites only
pwsh -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1 -Filter Config
pwsh -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1 -Filter Catalog
```

## License

MIT — see [LICENSE](LICENSE).
