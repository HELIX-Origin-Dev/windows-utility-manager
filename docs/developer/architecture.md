# Architecture & Modules

```
windows-utility-manager/
├── Start-WindowsUtilityManager.ps1   # Entry: CLI flags + TUI loop
├── Start-WindowsUtilityManager.cmd   # Double-click launcher (UTF-8 console, pwsh preferred)
├── src/
│   ├── Core/
│   │   ├── Config.psm1        # App dirs + settings.json (destructive-confirm, dry-run default, logging)
│   │   ├── Elevation.psm1     # Admin detection, env status, scoped UAC relaunch (pwsh vs powershell preserved)
│   │   └── Catalog.psm1       # Categories, tool-definition validator, pack/module loader
│   ├── Catalog/               # Built-in packs, one per category (definitions only)
│   ├── Modules/               # Drop-in custom packs (auto-discovered Get-CustomTools)
│   └── UI/
│       ├── Theme.psm1         # Two-pane chrome, glyph modes, truncation, risk colors
│       ├── Controls.psm1      # Key reader, prompts, pickers, two-pane multi-select list
│       └── Views.psm1         # Dashboard + category tool views
└── tests/Run-Tests.ps1
```

## Module Responsibilities

| Module | Path | Responsibilities |
| --- | --- | --- |
| **Config** | `src/Core/Config.psm1` | Modular INI config at project root `config/` (`app.ini`, `categories/<id>.ini`, `tools/<tool-id>.ini` per-tool overrides), legacy AppData `settings.json` fallback, app dirs/logs under `%LOCALAPPDATA%\HELIX Origin\Windows Utility Manager`. |
| **Elevation** | `src/Core/Elevation.psm1` | Administrator detection, environment status (PS version/edition, OS), UAC relaunch preserving the active PowerShell binary. |
| **Catalog** | `src/Core/Catalog.psm1` | Category registry, `Test-UtilityToolDefinition` schema validation, built-in pack + custom module discovery (`Get-UtilityCatalog`), duplicate-id protection. |
| **Theme** | `src/UI/Theme.psm1` | Two-pane TUI chrome (cyan title bar, rounded panels, segmented hint footer), adaptive Unicode/OEM/ASCII glyphs, safe console dimension reading, left/right string truncation, and risk colors. |
| **Controls** | `src/UI/Controls.psm1` | Keyboard reader, confirmation/input prompts, native WinForms folder/file pickers, and the two-pane multi-select list (`Invoke-TuiMultiSelectList`). |
| **Views** | `src/UI/Views.psm1` | Dashboard loop (`Start-UtilityManagerTuiLoop`, categories + status pane) and category tool views. |

## Catalog schema

Tool definitions are plain objects validated by `Test-UtilityToolDefinition`: `Id` (kebab-case, unique), `Name`, `Category`, `Description`, `ActionType` (`GuiTool`/`Script`/`Command`), `Target`, optional `Arguments`, `RequiresAdmin`, `Risk` (`Safe`/`Caution`/`Destructive`), optional `WhatIfText`/`Notes`. See `ROADMAP.md` §3.

## Planned

`src/Core/ToolRunner.psm1` (Phase 2): dry-run preview, confirmation/admin gates, execution, logging. Built-in category packs fill in during Phase 3 (definitions only).
