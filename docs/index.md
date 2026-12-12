# Windows Utility Manager

**Windows Utility Manager** is a compact, keyboard-driven **PowerShell 5.1 & 7+ TUI and CLI** built by **HELIX Origin** — a single place for managing the built-in native Windows administrative tools and utilities.

Instead of hunting through MMC snap-ins, Settings pages, and `netsh` syntax, open one window: browse tools by category in a two-pane terminal UI, preview exactly what will run, confirm anything destructive, and go. Every tool is catalog data, and every catalog tool also runs headless by id.

## Core Capabilities

| Feature | Description |
| --- | --- |
| **Catalog-Driven** | Eleven built-in categories (repair, shell, network, storage, diagnostics, security, admin tools, power, WinGet, optional Sysinternals, optional companion features) plus auto-discovered custom packs in `src/Modules/`. |
| **Safe by Default** | `Safe`/`Caution`/`Destructive` risk tiers, dry-run previews, confirmation gates, scoped one-key elevation (`E`). |
| **Two-Pane TUI** | Cyan title bar, action/list panel beside a DETAILS & STATUS panel, segmented hint footer — the shared HELIX console layout (CFA Manager, MKLink TUI). |
| **Headless CLI** | `-List`, `-Version`, `-Json` today; `-Run <id>` with `-WhatIf` arrives with the Phase 2 runner. |
| **Dual-Shell Native** | Zero-dependency PowerShell modules for Windows PowerShell 5.1 and PowerShell 7+. |

## Status

Scaffold / Phase 1 in progress — see the repository `ROADMAP.md` for the phased revival plan.

## Where to Start

- **New users:** Start with [Getting Started](user/getting-started.md) and the [TUI Navigation & Views](user/tui-guide.md) guide.
- **Scripting:** See the [Headless CLI & Automation](user/cli-reference.md) reference.
- **Contributors:** See [Architecture & Modules](developer/architecture.md) and [PowerShell 5.1 & 7+ Standards](developer/powershell-compatibility.md).
