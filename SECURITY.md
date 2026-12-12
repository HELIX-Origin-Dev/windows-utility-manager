# Security Policy

## Security Design Philosophy

Windows Utility Manager executes built-in Windows administration tools, some of which can change system-wide state. Because a catalog-driven launcher is only as safe as its gates, `ToolRunner` enforces strict guardrails by default:

- **No automatic installs, ever.** Companion tools (Sysinternals, PowerToys, PowerShell 7, Optional Features) are never installed silently — installs are explicit, opt-in catalog tools that preview the exact `winget` command and require confirmation (or `-Force`), with a dry-run/`-WhatIf` preview exposing the full command line, target, and arguments.
- **Risk-tiered confirmation.** Tools are classified `Safe`/`Caution`/`Admin`/`Destructive` from their catalog definitions; elevated or destructive tools refuse to run without Administrator rights and explicit confirmation.
- **Detection before execution.** External suites (Sysinternals, PowerToys) are resolved from detected install locations; a missing suite gates its tools with an explanation instead of guessing paths.
- **Least-privilege elevation hygiene.** The TUI runs read-only until the user explicitly elevates via UAC; headless `-Run` never self-elevates.
- **Portable, auditable config.** All behavior-shaping settings live in the hand-editable modular `config/` INI files — no hidden state, no network calls beyond the explicitly launched tool itself.

## Supported Versions

Security fixes are applied to the latest release on `main` and shipped in the next tagged release.

## Reporting a Vulnerability

If you discover a security flaw — such as a ToolRunner gate bypass, an install-tool that executes without confirmation, an elevation flaw, or catalog argument injection — please report it responsibly:

- Open a **Private Security Advisory** on [GitHub Security Advisories](https://github.com/HELIX-Origin-Dev/windows-utility-manager/security/advisories/new).
- Do not publicly disclose bypasses before a fix is available.
- Include the Windows version, PowerShell version (`$PSVersionTable.PSVersion`), the tool ID from `-List`, reproduction steps, and expected vs. actual behavior.
