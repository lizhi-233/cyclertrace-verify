# Validation report — 0.1.2

See [current results and run links](evidence.md). Reproduction commands below apply to the current checkout.

## Historical baseline 0.1.1


- 105 distinct MoonBit test cases: 105/105 native and 105/105 Wasm-GC, not 210 different tests. See final restore log for actual commands.
- Independent CLI audit: 17 specified cases including seven reproduced v0.1.0 mismatches; v0.1.1 all 17 match. Plus 72 Fraction cases with exact expectation or explicitly conservative unknown; see v0.1.1-core-audit.log for raw outcomes.
- Actual browser regressions exercise sample switch, text editing, file import, format, completeness, canceled or failed file reads, oversize, failed verification and report download. Logs retained; original stale download reproduced.
- Bounded stress: 50k valid and 50k rows each with two violations, plus invalid resource cases. See actual v0.1.1-stress.log.
- Fresh SDK install (pinned versions), local archive consumed by an external module natively and in Wasm-GC, package extraction checked, restored bundle verification. Public registry upload/install and hosted CI are not yet verified here.
- Genuine public BDF check re-executed on v0.1.1: same pinned hash, 25,162 rows, 4 segments, insufficient against hypothesis. No new experiments.

Current reproduction commands: `moon fmt --check`, `moon check --target native --deny-warn`, `moon check --target wasm-gc --deny-warn`, `moon test --target native --deny-warn`, `moon test --target wasm-gc --deny-warn`, `moon build --target native --release`, `python3 scripts/smoke_cli.py`, `python3 scripts/audit_oracle.py`, `python3 scripts/stress_audit.py`, `python3 scripts/smoke_consumer.py`, `moon build --target wasm-gc --release web`, `node scripts/smoke_wasm.mjs`, `python3 scripts/build_demo.py`; optionally `python3 scripts/real_bdf_check.py` (public input only) and `CHROME_PATH=... python3 scripts/smoke_browser.py`.

See [quality audit](quality-audit.md), [release checklist](release-checklist.md) and [change log](../CHANGELOG.md).

## Historical v0.1.0, 2026-12-29 Beijing


This is a factual local run report, not a contest acceptance decision. The full sequence output is in [verification/final-run.log](../verification/final-run.log), with machine-specific absolute path prefix redacted; test counts and outcomes unchanged.

| Check | Actual result |
|---|---|
| MoonBit fmt and native check --deny-warn | passed |
| Native MoonBit tests | **93/93** passed |
| Wasm-GC same 93 tests | **93/93** passed (same cases, not 186 distinct tests) |
| Independent enumerative oracles | included in 93: 46 short segment sequences vs exhaustive embeddings; 784 integer interval predicates; enumerated duration boundary possibilities |
| Native release CLI | built; pass/fail/insufficient exit 0/1/2; malformed usage/overwrite exit 3; JSON + findings CSV, BDF/generic match, compile DOT, diff, batch all tested |
| Wasm-GC browser bridge | compiled and verified via Node v24.24.0, three verdicts and BDF |
| Offline HTML in Chrome for Testing 151.0.7922.34 | offline desktop viewport and 390px mobile viewport; all four presets, report download (parsed JSON), no page errors, no horizontal document overflow at mobile size |
| Local MoonBit package | generated ZIP successfully by moon package; warns repository URL unset intentionally (not published). Public CI not run. |

All unit tests executed on Linux x86-64 using moon 0.1.20261218 and moonc v1.0.0-rc3+59b6157b9. Windows and actual Android hardware not yet tested. Wasm browser UI uses embedded engine; Node and Chrome were separately exercised. The CI manifest runs equivalent core/CLI/build checks after a public repo is authorized; no hosted CI pass is asserted.

## Meaningful tests

Syntax and bounds (unknown/duplicate/negative/nonfinite values, repeat expansion/limits, cutoff feasibility); CSV quoting including quoted newline/BOM, row integrity, explicit mA→A, BDF preferred/machine keys; interval disjoint vs overlap and unknown upper bound; missing rows, missing step, clock and record index reversal, exact endpoint cutoff violation, late cutoff, omitted states, ambiguous repeated states, source location, report exports and difference across protocols. Oracle properties enumerate alternatives independently from the production greedy alignment and interval arithmetic. No tests for general conditional transitions, streaming, or physical safety.

## Public measured data

Reference: [BDF canonical datasets README](https://github.com/battery-data-alliance/battery-data-format/blob/a0f44b4c8c74dd2debd48f5a3195480d2b400d5d/docs/examples/reference/README.md), [SINTEF Li-Gr LANDT CSV (pinned revision)](https://github.com/battery-data-alliance/battery-data-format/blob/a0f44b4c8c74dd2debd48f5a3195480d2b400d5d/docs/examples/reference/SINTEF__LiGrR2032__2024-04-30__25degC__Landt.bdf.csv), [raw reference Zenodo](https://doi.org/10.5281/zenodo.18986774) (CC-BY-4.0 per BDF reference README). Provider SINTEF; coin cell Li-Gr measurement, 25 °C. Canonical BDF artifact registry metadata gives 25,162 rows and raw/converted provenance. GitHub artifact SHA-256 measured locally and matches dataset index `bdf_sha256`:
`6b56bfa3dc0daa651f8982414b4146e17b691d42d6cf4b6d33c2b97b8bb96e28`.

Executed the **unmodified** public BDF file against examples/landt_observation_hypothesis.mcv, an illustrative hypothesis chosen from known recorded sequence, not the original test program. **25,162 recorded rows, four observed segments, verdict insufficient (exit 2)**. Diagnostics: start marker not established, end marker not established, last step duration upper bound unknown. This exercises actual imported step IDs, A/V/s, step time and record indexes and demonstrates why a plausible-looking recorded sequence does not justify claiming verified experimental intent. No experiment performed, no fabricated observations, no claim the real run failed or passed its genuine protocol. The real input is not redistributed; reproducible fetch with SHA-256 check is scripts/real_bdf_check.py.

## Reproduction

From the source directory:

```sh
moon fmt --check
moon check --target native --deny-warn
moon test --target native --deny-warn
moon test --target wasm-gc -p lizhi-233/cyclertrace_verify --deny-warn
moon build --target native --release
python3 scripts/smoke_cli.py
python3 scripts/real_bdf_check.py
moon build --target wasm-gc --release web
node scripts/smoke_wasm.mjs
python3 scripts/build_demo.py
moon package --list
```

Optional browser check: install Playwright in your own environment and set CHROME_PATH to a modern Chromium executable; run `python3 scripts/smoke_browser.py`. The browser download attempted via Playwright CDN failed in cloud; official Chrome for Testing download worked. CI workflow uses official versioned toolchain, not the cloud browser. Some checks produce temporary files; no remote publishing.
