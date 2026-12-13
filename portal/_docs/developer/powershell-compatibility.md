---
title: "PowerShell 5.1 & 7+ Standards"
description: "Windows Utility Manager targets Windows PowerShell 5.1 and PowerShell 7+ with zero dependencies, matching the other HELIX console tools."
slug: "developer/powershell-compatibility"
category: "Developer"
weight: 6
---

Windows Utility Manager targets **Windows PowerShell 5.1 and PowerShell 7+** with zero dependencies, matching the other HELIX console tools.

> [!IMPORTANT]
> Code must **parse and run identically on both shells**. The test suite enforces the rules below with an AST token scan over every `.ps1`/`.psm1` — a PS7-only construct fails CI even if it works on the developer's `pwsh`.

- **No PS7-only syntax**: no `&&`/`||` pipeline chains, no `??`/`??=` null operators, no ternary. The test suite enforces this by AST token scan on every `.ps1`/`.psm1`.
- **String repeat pitfall**: `[char] * [int]` is not defined in PowerShell — glyphs must be `[string][char]0x....` before repeating.
- **Encoding**: entry scripts force `[Console]::OutputEncoding = UTF8` and the `.cmd` launcher runs `chcp 65001`, so rounded border glyphs render correctly; OEM codepages fall back to solid block elements (see `Get-TuiGlyphs` modes in `Theme.psm1`).
- **Elevation preserves the shell**: relaunch uses the current process binary under `pwsh` (Core) or the built-in `powershell.exe` path (5.1).
- **Strict mode everywhere**: every module starts with `Set-StrictMode -Version Latest`.

## Syntactic restrictions

| Construct | Windows PowerShell 5.1 | PowerShell 7+ | Rule |
| --- | --- | --- | --- |
| `&&` / `||` pipeline chains | ✗ parse error | ✓ | Never use; nest `if` blocks or use statements sequentially |
| `??` / `??=` null operators | ✗ parse error | ✓ | Use explicit `$null` checks and assignment |
| Ternary `cond ? a : b` | ✗ parse error | ✓ | Use `if`/`else` expression assignment via a helper or block |
| `[char] * [int]` repeat | ✗ not defined | ✗ not defined | Cast first: `[string][char]0x2500 * n` |

## Launcher shell selection

The `.cmd` launcher always prefers `pwsh` when present and falls back to the built-in Windows PowerShell 5.1 host; elevation relaunches preserve whichever binary is running:

```mermaid
flowchart LR
    Cmd["Start-WindowsUtilityManager.cmd<br/>chcp 65001 (UTF-8 console)"] --> Pwsh{"pwsh<br/>available?"}
    Pwsh -->|yes| Core["PowerShell 7+<br/>(pwsh)"]
    Pwsh -->|no| Desk["Windows PowerShell 5.1<br/>(powershell.exe)"]
    Core --> Entry["Start-WindowsUtilityManager.ps1"]
    Desk --> Entry
    Entry --> Elev{"Elevation needed?<br/>(press E in TUI)"}
    Elev -->|UAC relaunch| Same["Same binary<br/>pwsh under pwsh, 5.1 under 5.1"]
```

## Encoding & glyph modes

Entry scripts force `[Console]::OutputEncoding = UTF8` and the `.cmd` launcher runs `chcp 65001`, so rounded border glyphs render correctly in Windows Terminal, the PowerShell console, and legacy `conhost.exe`. When a codepage cannot carry them, `Get-TuiGlyphs` (in `Theme.psm1`) degrades gracefully:

| Mode | When | Borders |
| --- | --- | --- |
| Unicode | UTF-8 console (default via launcher) | Rounded line glyphs |
| OEM | Legacy codepage console | Solid block elements that render as lines in every font |
| ASCII | Last-resort fallback | Plain ASCII characters |
