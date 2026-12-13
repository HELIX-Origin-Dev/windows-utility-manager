---
title: "Catalog Authoring"
description: "Windows Utility Manager is catalog-driven: tools are data, not code paths. This page covers adding built-in categories, custom packs, and per-tool configuration overrides."
slug: "developer/catalog-authoring"
category: "Developer"
weight: 5
---

Windows Utility Manager is catalog-driven: tools are **data**, not code paths. This page covers adding built-in categories, custom packs, and per-tool configuration overrides.

## Tool Definition Schema

Every definition is validated by `Test-UtilityToolDefinition` (`src/Core/Catalog.psm1`) at load time; invalid definitions are reported as catalog errors (and fail CI).

> [!WARNING]
> `Id` values must be unique across built-in **and** custom packs — duplicates are loader errors, not warnings. Pick the kebab-case id first (it is the permanent CLI handle), then write the definition around it.

| Field | Values | Notes |
| --- | --- | --- |
| `Id` | kebab-case, unique | CLI handle (`-Run <id>`); duplicates are loader errors |
| `Name` | display name | Shown in lists and details |
| `Category` | one of the built-in category ids (or `custom`) | Determines pack + dashboard grouping |
| `Description` | one line | Shown in the detail pane |
| `ActionType` | `GuiTool` \| `Script` \| `Command` | Launch an exe/MMC · run a catalog scriptblock · run a command line |
| `Target` | exe name/path, scriptblock name, or command line | Resolved at run time |
| `Arguments` | string (optional) | Default arguments (e.g. MMC snap-in path); INI `Arguments=` overrides it |
| `RequiresAdmin` | bool | Gated until elevated |
| `Risk` | `Safe` \| `Caution` \| `Destructive` | Badge color + confirmation behavior |
| `WhatIfText` | string (optional) | Dry-run preview; defaults from `Target` |
| `Notes` | string (optional) | Shown in the detail pane |

Optional-feature fields (used by the Optional Features / Sysinternals / PowerToys packs):

| Field | Notes |
| --- | --- |
| `DetectCommand` | Probe that gates the launch tool until the companion tool is detected |
| `InstallCommand` | Opt-in winget install line for the paired install tool (always explicit, never automatic) |
| `InstallLocationDefault` | Default install path used by drive-swap location choices |
| `SupportsCustomLocation` | bool — honor `-InstallDrive`/`-InstallLocation`/TUI location prompt |

## Built-in Packs

One file per category in `src/Catalog/` exporting a `Get-<Category>Tools` function that returns an array of definitions. Definitions only — execution semantics stay in `ToolRunner`. Keep new entries schema-clean and re-run the suite (`tests/Run-Tests.ps1`, Catalog suite) before committing.

## Custom Packs (Drop-in)

1. Copy `src/Modules/_example.disabled.psm1` to e.g. `src/Modules/MyTools.psm1` (files matching `*.disabled.*` are ignored).
2. Implement `Get-CustomTools` returning definitions with `Category = 'custom'`.
3. Restart the TUI — custom tools appear under **Custom Tools** automatically, and are runnable headless by id like any built-in.

## Per-Tool INI Overrides

`config/tools/<tool-id>.ini` (`[tool]` section) overrides catalog values without editing packs:

```ini
[tool]
Enabled=false
Arguments=-Online /Cleanup-Image
Location=D:\Tools\Sysinternals
Notes=Availability depends on the lab image
```

`Location=` is also **written by the TUI**: when you explicitly choose a drive letter or custom folder in the install-location prompt, the resolved path is saved here (via `Save-UtilityToolConfig`, merged so other keys survive) and reused on later runs. Headless `-InstallLocation`/`-InstallDrive` still take precedence for one-off runs.

Category toggles live in `config/categories/<id>.ini` (`[category] Enabled=false` hides the whole category).

```mermaid
flowchart LR
    Start["Copy _example.disabled.psm1<br/>or edit a built-in pack"] --> Write["Write definitions<br/>(Id, Category, ActionType, Target, Risk)"]
    Write --> Validate{"Test-UtilityToolDefinition<br/>at load time"}
    Validate -->|invalid| Fix["Fix schema errors<br/>(duplicate Id, bad category/risk)"]
    Fix --> Validate
    Validate -->|valid| Suite["Run Catalog test suite<br/>(-Filter Catalog)"]
    Suite --> Restart["Restart TUI / -List"]
    Restart --> Visible["Tools appear<br/>(Custom Tools or their category)"]
```

## Verifying Your Pack

```powershell
# Schema + loader validation, duplicate-id detection
pwsh -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1 -Filter Catalog

# See your tools in the catalog
.\Start-WindowsUtilityManager.ps1 -List -Category custom
.\Start-WindowsUtilityManager.ps1 -Run <your-tool-id> -WhatIf
```
