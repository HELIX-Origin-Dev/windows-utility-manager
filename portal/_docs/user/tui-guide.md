---
title: "TUI Navigation & Views"
description: "The interactive TUI is designed to fit cleanly inside compact terminal windows (Windows Terminal, PowerShell console, or legacy conhost.exe ) without visual clutter."
slug: "user/tui-guide"
category: "User"
weight: 2
---

The interactive TUI is designed to fit cleanly inside compact terminal windows (Windows Terminal, PowerShell console, or legacy `conhost.exe`) without visual clutter.

## Layout

The TUI uses the two-pane layout shared by HELIX Origin console tools (future HELIX TUIs should reuse this `Theme`/`Controls` pattern):

- **Title bar:** a full-width rounded bar with the app name/version and current view (left) and environment (`PS x.y | READY`/`READ-ONLY`) on the right.
- **Two panes:** a sky-bordered list/action panel (left) beside a gray **DETAILS & STATUS** panel (right) — dashboard catalog/environment status, or for list views the highlighted tool's details, selection counts/filter, and a compact selection progress bar. The highlighted row is a full-width blue band inside the list panel.
- **Footer:** a rounded hint box with segmented `[Key] Label` hints in sky/gray.

Borders use rounded line glyphs in UTF-8 and solid block elements in OEM codepages so they render as solid lines in every console font; the Start scripts/launchers force UTF-8 output.

## Global Multi-Select Controls

Every list view shares the same compact keyboard layout:

| Key | Action |
| --- | --- |
| `Up` / `Down` | Move cursor one row |
| `PgUp` / `PgDn` | Jump one page |
| `Left` / `Right` | Jump one page (lists are sized to fit the pane; arrows page through them) |
| `Home` / `End` | Jump to top or bottom |
| `Space` | Toggle selection on the highlighted row |
| `A` / `N` | Select all eligible items / Clear selection |
| `/` | Live substring search filter (press `Enter` to keep, `Esc` to clear); on the Dashboard, `/` searches **all** tools across categories |
| `F` | Toggle favorite pin on the highlighted tool (Favorites appear on the Dashboard) |
| `Enter` | Execute primary action (with confirmation prompt) |
| `Esc` / `Q` | Return to Dashboard (or quit from Dashboard) |

Tools that require Administrator show `[!]` and cannot be selected until you elevate with `[E]` on the Dashboard.

## Dashboard Views

1. **Categories (ACTIONS)** — System Repair, Shell/UI & Audio, Network & NetOps, Storage & Cleanup, System Diagnostics, Security & Defender, Quick Admin Tools, Power & Boot, WinGet Maintenance, Sysinternals (when detected), PowerToys (when detected), Optional Features, Custom Tools (when custom packs define tools), and **Favorites** (when you have pinned tools with `F`).
2. **Category tool list** — the two-pane multi-select list described above; the right pane shows the highlighted tool's description, action/target, and risk tier. Console tools prompt for arguments (prefilled with catalog/INI defaults); install tools first ask for an install location — default, drive letter only, or full custom folder — and explicit choices are saved per tool to `config/tools/<id>.ini` (`Location=`).
3. **Settings** — live view of the modular INI settings (including Favorites) that the TUI writes back to `config/app.ini`.
