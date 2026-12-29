# Changelog

## 0.1.2 — public source candidate, 2026-12-29 Beijing

- Reject inconsistent elapsed-time evidence at step start and across missing optional readings. Add three regression tests.
- Set the repository and candidate module name. Test packaged consumers and support Wasm-only development.
- Add a synthetic discharge case, linked source diagnostics, and a live single-file demo. See [evidence](docs/evidence.md).

## 0.1.1 — local release candidate, 2026-12-29 Beijing

- Reproduced and fixed stale browser report: changing any input invalidates report, chart, verdict and download; async file processing cancels stale reads and prevents verification during import. Actual historical failure and updated regression logs in verification/.
- Fixed inward rounding of tiny measurement/time uncertainty, numerical underflow being mistaken for zero, and unsafe cutoff verdict in contradictory timing evidence. Use outward binary64 interval endpoints.
- Enforced bounded input sizes, rows, columns and batch; added spreadsheet-safe diagnostic CSV export. JSON reports identify engine version.
- Native CLI target explicitly marked; package archive retains source, examples and exact core licenses/notices, excludes legacy code and local verification logs. External module imports tested on two backends.
- Added 12 core regression tests (105 distinct total), independent CLI rational cases, stress checks, and browser invalidation tests. Actual results, caveats and reproducible commands are in docs/quality-audit.md and verification/.
- Expanded release gates and beginner guide. No new major functionality.

## 0.1.0 — local prototype

- BatteryLab initial exploration, pivot to protocol verification, finite DSL/state compiler, generic/BDF imports, tri-state evidence model, bounded loops, batch, diff and source-linked reports.
- 93 core tests on native and Wasm-GC; offline browser demo and a real public BDF ingestion check against a hypothesis.
- Genuine local Git commits, no public continuous development or registry publication attributed to this version.
