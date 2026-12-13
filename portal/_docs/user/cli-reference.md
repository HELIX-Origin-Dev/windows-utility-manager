---
title: "Headless CLI & Automation"
description: "Every interactive action has a headless equivalent with the same safety gates:"
slug: "user/cli-reference"
category: "User"
weight: 3
---

Every interactive action has a headless equivalent with the same safety gates:

| Flag | Effect |
| --- | --- |
| `-List` | Print the tool catalog grouped by category, with risk tiers and `[ADMIN]` markers. Exits non-zero if catalog validation errors exist. |
| `-List -Json` | Emit `{ Version, Tools, Errors }` as JSON for scripting/tooling. |
| `-List -Category <id>` | Only list tools in a category id (e.g. `repair`), by id as shown in `-List` group headers. Unknown ids exit `2` with the valid list. |
| `-List -Search <text>` | Only list tools whose id, name, description, or target contains the text (case-insensitive). |
| `-Version` | Print the app version from the repo-root `VERSION` file (`-Json` for structured output). |
| `-Run <id>` | Execute one catalog tool by id, with the same risk/admin/detection gates as the TUI. |
| `-Run <id> -WhatIf` | Dry-run preview only; never executes. |
| `-Run <id> -Force` | Confirm `Caution`/`Destructive` tools without an interactive prompt. Without `-Force`, headless runs refuse and print the preview. With `DryRunByDefault=true` (the shipped default), `-Run` previews only unless `-Force` or `-WhatIf` is given. |
| `-Run <id> -Arguments <string>` | Pass arguments to the tool (blank uses catalog arguments or the per-tool INI `Arguments=` override). In the TUI, console tools prompt for arguments with those defaults prefilled. |
| `-Run <id> -Json` | Structured result (`ToolId`, `Success`, `DryRun`, `ExitCode`, `Output`, `Preview`). |
| `-Run <install-id> -InstallDrive <letter>` | Install onto another drive: swaps the drive letter of the default install path, keeping the remainder. Only for tools that support custom locations. |
| `-Run <install-id> -InstallLocation <path>` | Install into a full custom folder (sets drive + base folder). Takes precedence over `-InstallDrive`. |
| `-Help` | Show command help (standard PowerShell comment-based help). |

## Configuration

Settings live in the modular config folder at the project root (the HELIX TUI standard):

- `config/app.ini` — global settings (`ConfirmDestructive`, `DryRunByDefault`, `LogEnabled`, `LogRetentionDays`, `SysinternalsPath`, `Favorites`).
- `config/categories/<id>.ini` — per-category `Enabled=true|false`.
- `config/tools/<tool-id>.ini` — per-tool overrides (`Enabled`, `Target`, `Arguments`, `Risk`, `RequiresAdmin`, `Notes`, `Location` — the persisted install folder chosen in the TUI; `-InstallLocation`/`-InstallDrive` still take precedence for one-off runs).

Run logs are written to `%LOCALAPPDATA%\HELIX Origin\Windows Utility Manager\Logs` (pruned by `LogRetentionDays`).
