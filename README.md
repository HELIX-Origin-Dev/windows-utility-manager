# Windows Utility Manager

**Windows Utility Manager** is a compact, keyboard-driven **PowerShell 5.1 & 7+ TUI and CLI** built by **HELIX Origin** — a single place for managing the built-in native Windows administrative tools and utilities, without memorizing MMC snap-in names, `netsh` incantations, or buried Settings pages.

It is the revival of the original Windows Utilities Menu project (whose scaffold was discarded; this is a fresh build on the current HELIX TUI standard proven in Windows CFA Manager and Windows MKLink TUI).

## What it will do

- **One catalog for every native tool** — repair (DISM/SFC), shell & audio, network, storage & cleanup, diagnostics, security & Defender, quick admin tools (Task Manager, Event Viewer, Disk Management…), power & boot, and WinGet maintenance, plus optional Sysinternals suite support for users who have it installed (with an explicit opt-in install tool — never auto-installed) and drop-in custom packs.
- **Safe by default** — every tool is classified `Safe` / `Caution` / `Destructive`; destructive actions require confirmation, support dry-run preview, and are scoped behind one-key UAC elevation (`E`). Nothing runs silently — optional installs (Sysinternals, PowerShell 7, Windows Terminal, PowerToys, and other companion tools) are explicit opt-in winget tools only, never automatic.
- **Compact two-pane TUI** — solid rounded panels, arrow-key lists with a full-width cursor band, live `/` search, a DETAILS & STATUS pane, and a segmented hint footer. Identical layout language to CFA Manager/MKLink TUI.
- **Headless CLI** — every catalog tool is runnable by id from the command line (`-List`, `-Run <id>`, `-WhatIf`, `-Json`) for scripting and automation.

## Design principles

- **Windows-only by design.** Native tools, native shell; no cross-platform abstraction.
- **Catalog-driven.** Tools are data (id, category, target, risk, admin requirement) loaded from per-category packs in `src/Catalog/`; custom packs dropped into `src/Modules/` are auto-discovered. Core code never hard-codes individual tools.
- **Safe by default.** Dry-run previews, confirmation gates for destructive tools, scoped elevation, optional daily logging with pruning.
- **Self-contained.** Zero dependencies beyond Windows PowerShell 5.1 / PowerShell 7+. Single entry point: `Start-WindowsUtilityManager.ps1` (or the double-click `.cmd`).

## Status

**Planning / Phase 0 scaffold.** The revival plan, catalog schema, safety model, and phase sequence are in [ROADMAP.md](ROADMAP.md). The reusable two-pane TUI modules (`src/UI/Theme.psm1`, `src/UI/Controls.psm1`) are in place; the tool catalog and runner land phase by phase.

---
HELIX Origin Dev
