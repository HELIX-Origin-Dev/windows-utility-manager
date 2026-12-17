---
title: "Architecture & Modules"
description: "Module map and responsibilities for Config, Elevation, Catalog, and ToolRunner plus the TUI Theme, Controls, and Views modules, and the catalog-driven execution pipeline."
slug: "developer/architecture"
category: "Developer"
weight: 4
---

```
windows-utility-manager/
├── Start-WindowsUtilityManager.ps1   # Entry: CLI flags + TUI loop
├── Start-WindowsUtilityManager.cmd   # Double-click launcher (UTF-8 console, pwsh preferred)
├── src/
│   ├── Core/
│   │   ├── Config.psm1        # Modular INI config (config/app.ini, categories/, tools/), app dirs/logs
│   │   ├── Elevation.psm1     # Admin detection, env status, scoped UAC relaunch (pwsh vs powershell preserved)
│   │   ├── Catalog.psm1       # Categories, tool-definition validator, pack/module loader
│   │   └── ToolRunner.psm1    # Safety gates: resolve, detect/admin checks, preview, confirm, execute, log
│   ├── Catalog/               # Built-in packs, one per category (definitions only)
│   ├── Modules/               # Drop-in custom packs (auto-discovered Get-CustomTools)
│   └── UI/
│       ├── Theme.psm1         # Canonical glyph standard, truncation, risk colors
│       ├── Frame.psm1         # Three-pane frame (boxes/bars/console, diff updates)
│       ├── Controls.psm1      # Key reader, prompts, pickers, three-pane multi-select list
│       └── Views.psm1         # Dashboard + category tool views
└── tests/Run-Tests.ps1
```

```mermaid
flowchart TD
    Entry["Start-WindowsUtilityManager.ps1<br/>CLI flags + TUI loop"] --> Views["Views<br/>Dashboard + category tool lists"]
    Entry --> Config["Config<br/>modular INI settings, app dirs, logs"]
    Entry --> Catalog["Catalog<br/>built-in packs, custom discovery, validation"]
    Views --> Controls["Controls<br/>key reader, prompts, pickers, multi-select"]
    Views --> Theme["Theme<br/>glyph modes, risk colors"]
    Views --> Frame["Frame<br/>three-pane rendering, console tail"]
    Catalog --> Runner["ToolRunner<br/>resolve, safety gates, preview, execute, log"]
    Config --> Runner
    Controls --> Runner
    Elevation["Elevation<br/>admin detection, scoped UAC relaunch"] --> Runner
```

## Module Responsibilities

| Module | Path | Responsibilities |
| --- | --- | --- |
| **Config** | `src/Core/Config.psm1` | Modular INI config at project root `config/` (`app.ini`, `categories/<id>.ini`, `tools/<tool-id>.ini` per-tool overrides), legacy AppData `settings.json` fallback, app dirs/logs under `%LOCALAPPDATA%\HELIX Origin\Windows Utility Manager`. |
| **Elevation** | `src/Core/Elevation.psm1` | Administrator detection, environment status (PS version/edition, OS), UAC relaunch preserving the active PowerShell binary. |
| **Catalog** | `src/Core/Catalog.psm1` | Category registry, `Test-UtilityToolDefinition` schema validation, built-in pack + custom module discovery (`Get-UtilityCatalog`), duplicate-id protection, per-tool INI override application. |
| **ToolRunner** | `src/Core/ToolRunner.psm1` | Target resolution, runnable checks (admin/detection), dry-run previews, confirmation gates, install-location resolution (explicit folder > drive > per-tool INI `Location=` > catalog default), execution, and daily-log pruning. |
| **Theme** | `src/UI/Theme.psm1` | Canonical glyph standard (adaptive Unicode/OEM/ASCII sets), safe console dimension reading, left/right string truncation, and risk colors. |
| **Frame** | `src/UI/Frame.psm1` | Three-pane rendering (framed title/console/bottom bars, aligned panes, content-diff updates, wrap/colorize/denoise helpers); glyphs via Theme + `ConvertTo-FrameGlyphs`. |
| **Controls** | `src/UI/Controls.psm1` | Keyboard reader, confirmation/input prompts, native WinForms folder/file pickers, and the three-pane multi-select list (`Invoke-TuiMultiSelectList`). |
| **Views** | `src/UI/Views.psm1` | Dashboard loop (`Start-UtilityManagerTuiLoop`, categories + status pane) and category tool views. |

## Execution pipeline

Every tool — TUI or headless — flows through the same `ToolRunner` pipeline, so safety behavior cannot drift between entry points:

```mermaid
flowchart LR
    Select["Select tool<br/>(TUI list or -Run id)"] --> Resolve["Resolve target<br/>explicit folder, drive,<br/>INI Location=, catalog default"]
    Resolve --> Checks{"Admin / detection<br/>checks pass?"}
    Checks -->|no| Blocked["Refuse with reason<br/>(gated until elevated/detected)"]
    Checks -->|yes| Preview["Dry-run preview<br/>WhatIfText / target"]
    Preview --> Confirm{"Confirmation<br/>(risk tier, -Force)"}
    Confirm -->|declined| Stop["Stop, nothing executed"]
    Confirm -->|confirmed| Exec["Execute<br/>GuiTool, Script, or Command"]
    Exec --> Log["Write daily log<br/>+ prune old logs"]
```

## Catalog schema

Tool definitions are plain objects validated by `Test-UtilityToolDefinition`: `Id` (kebab-case, unique), `Name`, `Category`, `Description`, `ActionType` (`GuiTool`/`Script`/`Command`), `Target`, optional `Arguments`, `RequiresAdmin`, `Risk` (`Safe`/`Caution`/`Destructive`), optional `WhatIfText`/`Notes`. See `ROADMAP.md` §3.

## Catalog at a Glance

213 tools across the 12 built-in categories (Sysinternals 78 per-tool entries, PowerToys 41 per-module, Optional Features 17 launch/install entries, plus the 9 native packs), plus auto-discovered custom packs. See [Catalog Authoring](/developer/catalog-authoring/) to add tools.
