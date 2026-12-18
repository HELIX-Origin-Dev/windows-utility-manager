---
title: "Windows Utility Manager Documentation"
description: "User and developer documentation for Windows Utility Manager — compact PowerShell 5.1 & 7+ TUI and CLI for built-in native Windows admin tools and utilities."
permalink: /
layout: docs
book: docs
modal: false
hero:
  eyebrow: HELIX Origin • Documentation
  title: "Windows Utility Manager"
  lead: "Windows Utility Manager is a compact, keyboard-driven PowerShell 5.1 & 7+ TUI and CLI built by HELIX Origin — a single place for managing the built-in native Windows administrative tools and utilities."
  actions:
    - label: "Getting Started"
      url: /user/getting-started/
      style: primary
    - label: GitHub Repository
      url: https://github.com/HELIX-Origin-Dev/windows-utility-manager
---

**Windows Utility Manager** is a compact, keyboard-driven **PowerShell 5.1 & 7+ TUI and CLI** built by **HELIX Origin** — a single place for managing the built-in native Windows administrative tools and utilities.

Instead of hunting through MMC snap-ins, Settings pages, and `netsh` syntax, open one window: browse tools by category in a three-pane terminal UI, preview exactly what will run, confirm anything destructive, and go. Every tool is catalog data, and every catalog tool also runs headless by id.

```mermaid
flowchart LR
    subgraph User["User"]
        TUI["Three-pane TUI<br/>(Dashboard, categories, favorites)"]
        CLI["Headless CLI<br/>(-List, -Run, -Version)"]
    end
    TUI --> Catalog["Catalog<br/>213 tools, 12 categories + custom packs"]
    CLI --> Catalog
    Catalog --> Gates["ToolRunner gates<br/>resolve, admin/detection checks, preview, confirm"]
    Gates --> Run["Execute tool<br/>(GUI, script, or command)"]
    Run --> Log["Daily log<br/>+ config writes (Location, favorites)"]
```

> [!TIP]
> Safe by default: `Destructive` tools always confirm, dry-run previews show exactly what will run, and with the shipped `DryRunByDefault=true` headless `-Run` previews only unless you pass `-Force` or `-WhatIf` — see [Headless CLI & Automation](/user/cli-reference/).

![Windows Utility Manager TUI — three-pane dashboard](/assets/img/tui-preview.png)
## Core Capabilities

| Feature | Description |
| --- | --- |
| **Catalog-Driven** | 213 tools across twelve built-in categories (repair, shell, network, storage, diagnostics, security, admin tools, power, WinGet, Sysinternals, PowerToys, Optional Features) plus auto-discovered custom packs in `src/Modules/`. |
| **Safe by Default** | `Safe`/`Caution`/`Destructive` risk tiers, dry-run previews, confirmation gates, scoped one-key elevation (`E`). |
| **Three-Pane TUI** | Cyan title bar, action/list panel beside DETAILS & STATUS with a streaming console below, segmented hint footer — the shared HELIX console layout (CFA Manager, MKLink TUI). |
| **Headless CLI** | `-List` (with `-Category`/`-Search` filters), `-Version`, `-Run <id>` with `-WhatIf`/`-Force`/`-Json` and install-location choices — same safety gates as the TUI. |
| **Dual-Shell Native** | Zero-dependency PowerShell modules for Windows PowerShell 5.1 and PowerShell 7+. |

## Status

Shipped — see the repository `CHANGELOG.md` for release history and `ROADMAP.md` for the revival plan and design record.

## Where to Start

- **New users:** Start with [Getting Started](/user/getting-started/) and the [TUI Navigation & Views](/user/tui/) guide.
- **Scripting:** See the [Headless CLI & Automation](/user/cli-reference/) reference.
- **Contributors:** See [Architecture & Modules](/developer/architecture/) and [PowerShell 5.1 & 7+ Standards](/developer/powershell-compatibility/).
