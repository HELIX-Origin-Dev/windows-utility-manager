# Changelog

All notable changes to **Windows Utility Manager** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.3.0] - 2026-12-18

### Added

- **Hidden elevated worker for admin tools:** administrator tools run through a separate minimized elevated process with progress piped back into the parent TUI and results merged into the live session. A resident broker started once from `[E]` (one UAC consent) serves later operations silently — no visible worker window.
- **WUM shorthand** in title bars and identifier contexts (test banners, window title) per the org naming scheme, carried into portal catalog cards.

### Changed

- **Config layout standardized:** main ini stays the generic `config/app.ini` (org config-layout standard: purpose-named ini files inside `config\`).
- **Uniform TUI padding:** title bar, bottom bar, and the left actions/list pane now inset text 1 inside their borders, matching the DETAILS/CONSOLE panes (org TUI padding standard).
- **Entry/launcher renamed to the generic scheme:** `Start-WindowsUtilityManager.ps1`/`Start-WindowsUtilityManager.cmd` are now `app.ps1`/`app.cmd` (org naming standard: purpose-generic names, never tool-named). Launchers resolve portable PS7 (`config\powershell.ini`) → installed PS7 → Windows PowerShell 5.1.

### Fixed

- UTF-8 BOMs on the elevation/toolrunner modules for the org global gate (PowerShell 5.1 misreads non-ASCII without BOM).

## [0.2.0] - 2026-12-17

### Changed

- **Three-pane TUI rewrite:** dashboard (dynamic categories + Favorites), category tool lists, settings, global search, the install-location chooser, and argument/confirmation prompts now render on the org three-pane design — framed title bar (app/version + view, PS/READY|READ-ONLY right), aligned actions/list pane beside a wrapped, colorized DETAILS & STATUS pane, a CONSOLE pane logging searches, runs, and results, and a framed segmented hint bar. Frames draw once per view+size with content-only updates on navigation (no flicker, no full redraws); pane text is inset from borders; the terminal is never auto-maximized and fits terminal or cmd windows as-is. New `src/UI/Frame.psm1` carries the shared frame primitives adapted to this project's Theme glyphs; dialogs render in-pane (buffered editor replaces loose `Read-Host` prompts). Catalog packs, ToolRunner safety gates, gating logic, key handling, and all return shapes are unchanged.

### Fixed

- Shared frame denoiser: plugin-timings block exit now terminates at its footer line, so real output following the block is no longer swallowed.

### Fixed

- **Windows PowerShell 5.1 parsing:** UTF-8 BOMs added to the new frame/control scripts. Without a BOM, 5.1 ANSI-decodes UTF-8 literals and byte `0x91` in block glyphs becomes a smart quote that breaks string parsing (`Frame.psm1` AST parse); all scripts parse clean under real 5.1.

## [0.1.1] - 2026-12-12

### Added

- **Headless list filters:** `-List -Category <id>` and `-List -Search <text>` (JSON and grouped output; unknown categories exit `2` with the valid list), completing the documented headless parity with the TUI.
- **Install-location persistence:** explicit drive/folder choices in the TUI install prompt are saved per tool to `config/tools/<id>.ini` (`Location=`) via the new `Save-UtilityToolConfig`, and reused on later runs (headless `-InstallDrive`/`-InstallLocation` still take precedence per run).
- **Modular test suites:** `tests/Run-Tests.ps1` is now a thin runner over per-area `*.Tests.ps1` suites with a shared `_harness.ps1`; run targeted suites with `-Filter` (e.g. `-Filter Config`) or list them with `-ListSuites`.
- **Catalog authoring guide** (`docs/developer/catalog-authoring.md`) and the `config/` folder now ships in the release zip.

### Fixed

- Documentation alignment audit: README/docs/ROADMAP corrected to match the shipped implementation (213 tools across 12 built-in categories, favorites pinning, argument prompts, dashboard global search, shipped status) — the v0.1.0 docs lagged the code.

## [0.1.0] - 2026-12-12

### Added

- **Initial release.** Compact PowerShell 5.1 & 7+ two-pane TUI and headless CLI catalog for built-in Windows administration tools: 9 native tool packs, Sysinternals mapped per-tool (78 entries), PowerToys mapped per-module (41 entries), and Optional Features as launch + opt-in install pairs (17 entries), plus custom user-defined tools.
- **Safety-gated execution** via `ToolRunner`: risk tiers, admin detection, confirmation prompts, dry-run previews, and explicit opt-in `winget` installs — nothing is ever installed automatically.
- **Modular INI config** at project-root `config/` (`app.ini`, `categories/<id>.ini`, `tools/<tool-id>.ini`) and a single-source `VERSION` file read by the TUI title bar.
- Headless modes: `-List`, `-Run <id>` (with `-WhatIf`, `-Force`, `-InstallDrive`, `-InstallLocation`, `-Arguments`, `-Json`).
