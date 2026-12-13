---
title: "PowerShell 5.1 & 7+ Standards"
description: "Windows Utility Manager targets Windows PowerShell 5.1 and PowerShell 7+ with zero dependencies, matching the other HELIX console tools."
slug: "developer/powershell-compatibility"
category: "Developer"
weight: 6
---

Windows Utility Manager targets **Windows PowerShell 5.1 and PowerShell 7+** with zero dependencies, matching the other HELIX console tools.

- **No PS7-only syntax**: no `&&`/`||` pipeline chains, no `??`/`??=` null operators, no ternary. The test suite enforces this by AST token scan on every `.ps1`/`.psm1`.
- **String repeat pitfall**: `[char] * [int]` is not defined in PowerShell — glyphs must be `[string][char]0x....` before repeating.
- **Encoding**: entry scripts force `[Console]::OutputEncoding = UTF8` and the `.cmd` launcher runs `chcp 65001`, so rounded border glyphs render correctly; OEM codepages fall back to solid block elements (see `Get-TuiGlyphs` modes in `Theme.psm1`).
- **Elevation preserves the shell**: relaunch uses the current process binary under `pwsh` (Core) or the built-in `powershell.exe` path (5.1).
- **Strict mode everywhere**: every module starts with `Set-StrictMode -Version Latest`.
