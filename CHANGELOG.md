# Changelog

All notable changes to **Windows Utility Manager** will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.0] - 2026-12-12

### Added

- **Initial release.** Compact PowerShell 5.1 & 7+ two-pane TUI and headless CLI catalog for built-in Windows administration tools: 9 native tool packs, Sysinternals mapped per-tool (78 entries), PowerToys mapped per-module (41 entries), and Optional Features as launch + opt-in install pairs (17 entries), plus custom user-defined tools.
- **Safety-gated execution** via `ToolRunner`: risk tiers, admin detection, confirmation prompts, dry-run previews, and explicit opt-in `winget` installs — nothing is ever installed automatically.
- **Modular INI config** at project-root `config/` (`app.ini`, `categories/<id>.ini`, `tools/<tool-id>.ini`) and a single-source `VERSION` file read by the TUI title bar.
- Headless modes: `-List`, `-Run <id>` (with `-WhatIf`, `-Force`, `-InstallDrive`, `-InstallLocation`, `-Arguments`, `-Json`).
