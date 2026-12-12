# Testing & CI

Run the zero-dependency suite locally:

```powershell
pwsh -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\Run-Tests.ps1
```

The suite covers:

1. **AST parse + PS 5.1 compatibility** — every `.ps1`/`.psm1` parses clean and contains no PS7-only operators (`&&`, `||`, `??`, `??=`).
2. **Module imports** — all Core/UI modules load.
3. **Catalog schema & loader** — valid/invalid definitions (kebab Id, known category, risk tier), scaffold catalog loads with zero errors, disabled example modules are ignored.
4. **Config roundtrip** — isolated `LOCALAPPDATA` sandbox save/reload.
5. **Theme helpers + headless smoke** — glyph sets (borders, progress bar), truncation, risk colors, and a subprocess `-List -Json` run.

CI (`.github/workflows/ci.yml`) runs the suite on both `powershell` (5.1) and `pwsh` (7) on `windows-latest`, plus a `-List -Json` smoke test. The release workflow re-runs the suite before packaging a staged zip (`Start-WindowsUtilityManager.ps1/.cmd` + `src/**/*.psm1` + `README.txt` + `LICENSE`, zero `.md` files) with SHA256SUMS.
