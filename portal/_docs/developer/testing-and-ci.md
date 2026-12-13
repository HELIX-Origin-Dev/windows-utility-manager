---
title: "Testing & CI"
description: "Run the zero-dependency suite locally:"
slug: "developer/testing-and-ci"
category: "Developer"
weight: 7
---

Run the zero-dependency suite locally:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1

# Targeted suites (modular layout: -Filter matches suite file names)
pwsh -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1 -Filter Config
pwsh -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1 -Filter Catalog
pwsh -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1 -ListSuites
```

The runner (`tests/Run-Tests.ps1`) discovers per-area suites (`*.Tests.ps1`) and dot-sources them over the shared harness (`tests/_harness.ps1`: `Assert-Test` counters, repo root, module pre-imports), so any suite can also run alone via `-Filter`. Suites, in order:

1. **AST parse + PS 5.1 compatibility** (`01-AstCompatibility`) — every `.ps1`/`.psm1` parses clean and contains no PS7-only operators (`&&`, `||`, `??`, `??=`).
2. **Module imports** (`02-ModuleImports`) — all Core/UI modules load.
3. **Catalog schema & loader** (`03-Catalog`) — valid/invalid definitions (kebab Id, known category, risk tier), catalog loads with zero errors, per-category mapping counts, disabled example modules are ignored.
4. **Config roundtrip** (`04-Config`) — isolated `LOCALAPPDATA` sandbox save/reload of modular INI settings and per-tool overrides (including `Location=` persistence).
5. **Theme helpers + headless smoke** (`05-ThemeHeadless`) — glyph sets (borders, progress bar), truncation, risk colors, subprocess `-List -Json` incl. `-Category`/`-Search` filters.
6. **ToolRunner safety gates** (`06-ToolRunner`) — dry-run never executes, confirmation/admin/detection gating, headless `-Run -WhatIf` smoke, install-drive/location resolution.

```mermaid
flowchart LR
    Push["Push / PR to main"] --> AST["01 AST parse +<br/>PS 5.1 compatibility"]
    AST --> Imports["02 Module imports"]
    Imports --> Catalog["03 Catalog schema<br/>+ loader"]
    Catalog --> Config["04 Config roundtrip<br/>(sandboxed LOCALAPPDATA)"]
    Config --> Theme["05 Theme helpers +<br/>headless smoke"]
    Theme --> Runner["06 ToolRunner<br/>safety gates"]
    Runner --> CIPass{"CI pass on<br/>powershell + pwsh?"}
    CIPass -->|yes| Release["Release workflow<br/>re-run suite, stage zip,<br/>SHA256SUMS"]
    CIPass -->|no| Fix["Fix and push again"]
    Fix --> Push
```

CI (`.github/workflows/ci.yml`) runs the suite on both `powershell` (5.1) and `pwsh` (7) on `windows-latest`, plus a `-List -Json` smoke test.

## Release packaging

The release workflow re-runs the full suite before packaging a staged zip containing exactly `Start-WindowsUtilityManager.ps1`/`.cmd`, `src/**/*.psm1`, `config/`, `README.txt`, `LICENSE`, and `VERSION` — zero `.md` files — with `SHA256SUMS`. If a change adds a new runtime file outside those paths, update the staging list in the release workflow in the same commit, or the packaged build will silently miss it.
