# Windows Utility Manager — Revival Plan & Roadmap

Single source of truth for the revival of the original Windows Utilities Menu as **Windows Utility Manager**: one PowerShell TUI/CLI place for all built-in native Windows admin and utility tools/commands.

This is a fresh build. The discarded archive scaffold is **not** used as a source (it was empty placeholders); only its intent survives — a catalog of native tools across repair, shell, network, storage, diagnostics, security, admin, power, and WinGet categories — re-expressed on the current HELIX module/TUI standards from Windows CFA Manager and Windows MKLink TUI.

---

## 1. Vision

Open one window, see every useful built-in Windows tool organized by category, search it, preview exactly what will run, confirm if it's destructive, and go — from a dense, professional, keyboard-driven TUI that matches the other HELIX console tools. Every tool also runs headless by id for scripts.

Windows Utility Manager is slated to become the **first TUI flagship project** in the HELIX lineup (given how much it provides), so its branding/docs/hub polish in Phase 5 is flagship-grade. The app version has a single source of truth — repo-root `VERSION` — read by the Start script and the TUI title bar, so a release bumps exactly one file (packaged in the release zip).

## 2. Design principles (locked)

1. **Three-pane TUI standard (shared with CFA Manager / MKLink TUI).** Framed title bar (app/version + view left, `PS x.y | READY`/`READ-ONLY` right); sky-bordered ACTIONS/list panel beside a gray DETAILS & STATUS panel, with a wide CONSOLE pane below tailing output/results; framed segmented hint bar. Frames draw once per view+size and update in place (no flicker); the window is never auto-maximized and fits terminal/cmd as-is. Colors map to the HELIX gradient (sky `#38BDF8`, indigo `#818CF8`, crimson `#F43F5E`).
2. **Solid rendering in every console.** Rounded line glyphs in UTF-8 (forced by the Start scripts/launchers), solid block elements in OEM codepages, ASCII fallback last. Dual-shell PowerShell 5.1 & 7+ retained — 5.1 was never the render blocker.
3. **Catalog-driven, never hard-coded.** Tools are data definitions in per-category packs (`src/Catalog/*.psm1`); custom packs in `src/Modules/*.psm1` are auto-discovered at startup. Adding a tool = adding a definition.
4. **Safe by default.** Three risk tiers; destructive tools require explicit confirmation and offer dry-run preview; admin tools are gated (read-only until one-key elevation with `E`); optional daily logs with pruning.
5. **Headless parity.** Every TUI action is a CLI flag (`-List`, `-Run <id>`, `-WhatIf`, `-Json`, `-Category`, `-Search`).
6. **Self-contained.** Zero dependencies beyond Windows + PowerShell 5.1/7+. Single entry point + double-click `.cmd`.
7. **Modular config folder (HELIX TUI standard).** User-configurable state lives in a project-root `config/` folder as small INI files: `app.ini` (global settings), `categories/<id>.ini` (per-category toggles), `tools/<tool-id>.ini` (per-tool overrides: enabled, target, default arguments, risk, admin, confirm, notes). Hand-editable, portable with the app, and manageable in-TUI over time. Runtime data (logs) stays in AppData. All HELIX TUI scripts should follow this standard (CFA/MKLink migration is a separate standardization change).
8. **Optional installs, never automatic.** Sysinternals tools appear for users who already have the suite installed (detected via configured path, local Tools folder, `C:\Sysinternals`, Program Files, or PATH — a winget install registers command aliases on PATH, so it is picked up natively). Installation is an explicit opt-in catalog tool (`sysinternals-install`, Caution tier, confirmation + dry-run) that prefers `winget install --id Microsoft.Sysinternals.Suite --exact` and falls back to the direct suite zip — detection must never install anything by itself. The same rule governs PowerShell 7: launchers prefer `pwsh` when present and silently fall back to 5.1 otherwise; installing PowerShell 7 is only ever the explicit opt-in `install-powershell7` tool (winget `Microsoft.PowerShell`, confirmation + dry-run), never a startup auto-install. Generalized, this is the **Optional Features** framework: any companion tool that benefits Windows management (Windows Terminal, PowerToys, 7-Zip, Everything, Scoop…) ships as a detected launch tool plus its own opt-in winget install tool in the Optional Features category — detection gates, installs are always chosen by the user. Where an installer supports custom locations, the user chooses either a **drive letter only** (the default install path with its drive swapped, remainder unchanged) or a **full install folder** (sets drive + base path) — in the TUI run prompt and via headless `-InstallDrive`/`-InstallLocation`, persisted per-tool as `Location=` in `config/tools/<id>.ini`. MSIX-only installers that cannot honor custom locations simply ignore the choice (noted in the preview).

## 3. Tool definition schema

Each catalog entry (validated by `Test-UtilityToolDefinition` in `src/Core/Catalog.psm1`):

| Field | Values | Notes |
| --- | --- | --- |
| `Id` | kebab-case, unique | CLI handle (`-Run <id>`); duplicates are loader errors |
| `Name` | display name |  |
| `Category` | one of the built-in category ids (or `custom`) | determines pack + dashboard grouping |
| `DetectCommand` / `InstallCommand` | string (optional) | optional-feature probes / opt-in winget install line (Phase 2 runner) |
| `Description` | one line | shown in list detail pane |
| `ActionType` | `GuiTool` \| `Script` \| `Command` | launch an exe/MMC · run a catalog scriptblock · run a shell command line |
| `Target` | exe name/path, scriptblock name, or command line | resolved at run time |
| `Arguments` | string (optional) | e.g. MMC snap-in path |
| `RequiresAdmin` | bool | tool is gated until elevated |
| `Risk` | `Safe` \| `Caution` \| `Destructive` | badge color + confirmation behavior |
| `WhatIfText` | string (optional) | dry-run preview text; defaults from Target |
| `Notes` | string (optional) | shown in detail pane |

## 4. Catalog categories (built-in packs)

| Pack (`src/Catalog/`) | Covers | Representative tools |
| --- | --- | --- |
| `Repair` | System repair | DISM online cleanup/restore-health, SFC verify/scan, component store cleanup, Windows Update reset |
| `Shell` | Shell, UI & audio | Restart Explorer, refresh icon cache, restart Start menu, restart audio services |
| `Network` | Network & NetOps | Flush DNS, IP renew/release, Winsock/TCP-IP reset, adapter info, port listing, ping test, Wi-Fi profiles, hosts file |
| `Storage` | Storage & cleanup | Disk health, temp cleanup, clipboard clear, recycle bin empty, Disk Cleanup, Storage Sense, TRIM, print spooler reset |
| `Diagnostics` | System diagnostics | OS overview, top processes, recent event errors, startup apps, driver audit, Reliability Monitor, DirectX diagnostics, `msinfo32` |
| `Security` | Security & Defender | Defender status/update/quick scan, firewall status, TPM/BitLocker status, local accounts, Security Center |
| `AdminTools` | Quick admin tools (GUI launchers) | Windows Terminal, Task Manager, Resource Monitor, Services, Event Viewer, Device Manager, Disk Management, Task Scheduler, Registry Editor |
| `Power` | Power & boot | GPU driver restart, power plans, battery report, sleep study, energy report, hibernate toggle, safe-mode reboot, UEFI reboot |
| `Winget` | WinGet maintenance | List/check/upgrade packages, refresh sources, export package list, environment info |
| `Sysinternals` (optional) | Sysinternals suite (only when installed) | Process Explorer/Monitor, Autoruns, TCPView, RAMMap, PsList/PsKill/PsExec, Handle, SDelete (Destructive), plus the opt-in `sysinternals-install` tool |
| `OptionalFeatures` | Companion tools (opt-in installs) | Launch tools gated on detection (PowerShell 7, Windows Terminal, 7-Zip, Everything, Scoop, Chocolatey, Notepad++…) each paired with its own explicit winget install tool; nothing auto-installs |
| `PowerToys` (optional) | PowerToys modules (only when installed) | Per-module entries: Settings entry per module (hosted by runner), PowerToys Run/Settings launchers, documented standalone/CLI entries (Awake, Peek, Image Resizer CLI, File Locksmith CLI, FancyZones CLI/editor, Advanced Paste CLI, DSC), plus opt-in `install-powertoys` |

Custom packs: drop a `*.psm1` exporting `Get-CustomTools` into `src/Modules/` (see `_example.disabled.psm1`).

## 5. Architecture (target)

```
windows-utility-manager/
├── Start-WindowsUtilityManager.ps1   # Entry: CLI flags + TUI loop; forces UTF-8 output
├── Start-WindowsUtilityManager.cmd   # Double-click launcher (chcp 65001, pwsh -> powershell fallback)
├── ROADMAP.md / README.md / README.txt / LICENSE
├── config/                      # Modular INI config (HELIX TUI standard)
│   ├── app.ini                  # Global settings ([app])
│   ├── categories/<id>.ini      # Per-category Enabled toggles
│   └── tools/<tool-id>.ini      # Per-tool overrides (Enabled/Target/Arguments/Risk/Admin/Notes)
├── src/
│   ├── Core/
│   │   ├── Config.psm1        # Modular INI config (config/), app dirs/logs (LOCALAPPDATA\HELIX Origin\Windows Utility Manager)
│   │   ├── Elevation.psm1     # Admin detection, env status, scoped UAC relaunch (pwsh vs powershell preserved)
│   │   ├── Catalog.psm1       # Categories, definition validation, pack/module discovery + loader
│   │   └── ToolRunner.psm1    # Dry-run preview, confirmation, launch/exec, logging
│   ├── Catalog/               # Built-in packs (one per category, schema above)
│   │   ├── Repair.psm1  Shell.psm1  Network.psm1  Storage.psm1  Diagnostics.psm1
│   │   ├── Security.psm1  AdminTools.psm1  Power.psm1  Winget.psm1  Sysinternals.psm1  OptionalFeatures.psm1
│   ├── Modules/               # Drop-in custom packs (auto-discovered; *.disabled.* ignored)
│   └── UI/
│       ├── Theme.psm1         # Canonical glyph standard, truncation, risk colors
│       ├── Frame.psm1         # Three-pane frame: title/console/bottom bars, diff updates
│       ├── Controls.psm1      # Key reader, prompts, folder/file pickers, three-pane multi-select list
│       └── Views.psm1         # Dashboard (categories + status) and category tool views
├── tests/Run-Tests.ps1        # Zero-dependency suite (AST, PS5.1 ops, imports, catalog validation, config)
├── docs/                      # mdBook (user + developer guides)
└── .github/workflows/         # ci.yml, pages.yml, release.yml, cleanup-runs.yml
```

## 6. Phases

### Phase 0 — Plan & Layout
- [x] Repo layout mirroring CFA Manager/MKLink TUI (src split, tests, docs, workflows, README/LICENSE).
- [x] This roadmap + README product definition.
- [x] Reusable two-pane `Theme`/`Controls` modules adapted (generic header/list APIs).
- [x] Core: Config (dirs/settings), Elevation (admin + relaunch), Catalog loader/validator skeleton.
- [x] Category pack stubs + custom-module example (empty catalogs are valid).
- [x] Local git init; GitHub repo + Pages created (`HELIX-Origin-Dev/windows-utility-manager`, custom domain live).

### Phase 1 — TUI shell + catalog browsing
- [x] Dashboard: categories with live tool counts; DETAILS & STATUS pane (env, catalog totals, custom modules, notes).
- [x] Category view: two-pane list (tools left with risk badges, item details + selection progress right), live `/` search, admin gating for `RequiresAdmin` tools when not elevated.
- [x] Headless `-List` (grouped) and `-Json`; `-Version`, `-Help`.
- [x] Tests: AST/imports, catalog schema validation (bad defs, duplicate ids), config roundtrip, `-List` smoke.

### Phase 2 — Tool runner & safety
- [x] `ToolRunner`: resolve target, dry-run preview (`WhatIfText`/command preview), confirmation for `Caution`/`Destructive`, admin gate + one-key elevation hint, execute (`GuiTool` launch / `Command` capture / `Script` invoke), capture result line.
- [x] Daily logging (`%LOCALAPPDATA%\HELIX Origin\Windows Utility Manager\Logs`, pruning by `LogRetentionDays`).
- [x] Headless `-Run <id>` (+ `-WhatIf`, `-Json`, `-Force`) with the same gates (non-interactive refuses Caution/Destructive without `-Force`).
- [x] Tests: runner dry-run never executes, confirmation gating, detection/admin gating, headless `-Run -WhatIf` smoke.

### Phase 3 — Built-in catalog packs (one PR-sized slice per category)
- [x] AdminTools + Diagnostics (read-only/launch-only, safest) — definitions landed, all targets verified resolving on a live Windows machine.
- [x] Shell, Network (mixed), Storage, Power — definitions landed with risk/admin tiers and dry-run previews.
- [x] Repair, Security, Winget — definitions landed (DISM/SFC/repair admin tier; Defender/firewall status + scans; winget maintenance commands).
- [x] Sysinternals definitions+resolution: 78 per-tool entries in `Sysinternals.psm1`, `Get-SysinternalsStatus` detection (incl. winget PATH aliases), `Get-SysinternalsToolPath` resolver (folder → 64-bit variant → PATH), opt-in `sysinternals-install` (winget-first, zip fallback). Execution lands with the Phase 2 runner.
- [x] Optional Features definitions: detection (`DetectCommand`) + launch + opt-in winget install pairs for PowerShell 7, Windows Terminal, 7-Zip (FM/CLI), Everything (+CLI), Scoop, Chocolatey, Notepad++; Views gating wired.
- [x] PowerToys definitions: per-module Settings entries (~30), Run/Settings launchers, documented standalone/CLI entries (Awake, Peek, Image Resizer/File Locksmith/FancyZones/Advanced Paste CLIs, FancyZones Editor, DSC); engine/handler exes excluded by design. Gated on `Get-PowerToysInstallPath`.
- [x] Phase 2 execution for the above (GUI tools launch, console tools run with catalog/default arguments, install tools run with confirmation/dry-run; interactive per-tool argument prompts landed in Phase 4).
- Each pack: definitions only (schema-validated in CI), no behavior hidden in code.

### Phase 4 — Polish
- [x] Global search across categories from the dashboard (`/`).
- [x] Favorites pinning (`F` toggles per tool; Favorites entry on the Dashboard; persisted in `config/app.ini`); interactive per-tool argument prompts for console tools (prefilled with catalog/INI defaults), plus install-location prompts whose explicit choices persist per tool (`config/tools/<id>.ini` `Location=`, via `Save-UtilityToolConfig`).
- [x] Category view niceties: selection counts/filter and compact progress bar in the details pane reflect the live multi-select state.
- [x] Docs: getting-started, TUI guide (link the shared layout), CLI reference (including `-Category`/`-Search` list filters), catalog-authoring guide for custom packs.
- [x] Modular test suites: `tests/Run-Tests.ps1` runner with per-area suites and `-Filter` targeted runs (no monolithic test script).

### Phase 5 — Verification, branding & release
- [x] Branding assets generated locally: custom toolbox icon (per-element SVG-matching gradient), PNG/ICO set, banners, social cards, avatars, `.github/branding/README.md` (`scripts/assets/generate-*.mjs`).
- [x] mdBook site deployment (GitHub Actions Pages, `windows-utility-manager.helix-origin.club`) + hub sync (`HELIX-Origin-Dev.github.io` card assets + `config.js`).
- [x] Release workflow: bump `VERSION` only → verify (PS 5.1 + 7 matrix) → staged zip (scripts + `config/` + `README.txt` + LICENSE + `VERSION`, SHA256SUMS) → draft GitHub release. Tag must match `VERSION` (`v<version>`). Shipped: v0.1.0 (initial), v0.1.1 (completion pass: list filters, location persistence, docs alignment, modular tests).

## 7. Non-goals

- Cross-platform support; GUI/web frontends.
- Installing third-party software (WinGet *maintenance* of already-installed packages only, in v1 scope).
- Registry/service edits beyond what the listed native tools themselves do.

## 8. Risks & mitigations

| Risk | Mitigation |
| --- | --- |
| Destructive native tools (DISM reset, Winsock reset, power changes) | Risk tiers, dry-run previews, confirmation, admin gating, logging |
| Legacy conhost rendering | Glyph modes (rounded UTF-8 / block OEM / ASCII) + forced UTF-8 in entry scripts; lists stay usable in ASCII |
| Catalog drift/duplicates | Schema validation + duplicate-id errors in loader and CI tests |
| Elevation surprises | Scoped relaunch only on `[E]`; read-only browsing always available |
| Accidental Sysinternals install | Detection never installs; install is a single explicit opt-in tool with confirmation/dry-run |

---

HELIX Origin Dev
