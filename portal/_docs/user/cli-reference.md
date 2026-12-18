---
title: "CLI Reference"
description: "Every interactive action has a headless equivalent with the same safety gates:"
slug: "user/cli-reference"
category: "User"
weight: 3
---

Every interactive action has a headless equivalent with the same safety gates:

## Parameters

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

> [!WARNING]
> Headless `-Run` refuses `Caution`/`Destructive` tools without `-Force` and prints the preview instead — there is no interactive prompt to answer. With the shipped `DryRunByDefault=true`, even `Safe` tools only preview on `-Run` unless `-Force` or `-WhatIf` is given. Check the `Preview` field in `-Json` output before automating around the gates.

## Examples

```powershell
# Browse the catalog (optionally filtered), human- or machine-readable
.\app.ps1 -List
.\app.ps1 -List -Category repair -Json

# Preview a tool without executing it (any risk tier)
.\app.ps1 -Run <tool-id> -WhatIf

# Execute a Caution tool unattended, capturing the structured result
.\app.ps1 -Run <tool-id> -Force -Json

# Install a tool onto another drive / into a custom folder
.\app.ps1 -Run <install-id> -InstallDrive D
.\app.ps1 -Run <install-id> -InstallLocation D:\Tools\Sysinternals
```

## Execution flow

```mermaid
flowchart LR
    Args["Parse flags<br/>(-Run, -WhatIf, -Force, -Json)"] --> Resolve["Resolve tool<br/>by catalog id"]
    Resolve --> Gates{"Admin + detection<br/>gates pass?"}
    Gates -->|no| Refuse["Refuse with reason<br/>+ preview"]
    Gates -->|yes| Preview["Dry-run preview<br/>WhatIfText / target"]
    Preview --> Confirm{"Confirm?<br/>risk tier, -Force,<br/>DryRunByDefault"}
    Confirm -->|preview only| Stop["Stop after preview"]
    Confirm -->|confirmed| Exec["Execute<br/>GuiTool, Script, or Command"]
    Exec --> Result["Result<br/>exit code, log,<br/>-Json structured output"]
```

## Configuration

Settings live in the modular config folder at the project root (the HELIX TUI standard):

- `config/app.ini` — global settings (`ConfirmDestructive`, `DryRunByDefault`, `LogEnabled`, `LogRetentionDays`, `SysinternalsPath`, `Favorites`).
- `config/categories/<id>.ini` — per-category `Enabled=true|false`.
- `config/tools/<tool-id>.ini` — per-tool overrides (`Enabled`, `Target`, `Arguments`, `Risk`, `RequiresAdmin`, `Notes`, `Location` — the persisted install folder chosen in the TUI; `-InstallLocation`/`-InstallDrive` still take precedence for one-off runs).

Run logs are written to `%LOCALAPPDATA%\HELIX Origin\Windows Utility Manager\Logs` (pruned by `LogRetentionDays`).

## Exit codes

| Code | Meaning |
| --- | --- |
| `0` | Success (for `-List`: catalog valid, no validation errors) |
| `2` | Usage error (e.g. unknown `-Category` id — the valid list is printed) or catalog validation errors exist |
