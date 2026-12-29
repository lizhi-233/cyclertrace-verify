# CyclerTrace Verify

An evidence-aware **battery experiment protocol trace verification engine** implemented in MoonBit. [中文 README](README.md).

Given a predeclared finite step protocol and a recorded time series, compile a finite state sequence, align observed step identifiers, check current/voltage ranges, infer conservative duration intervals, and examine terminal cutoff evidence. Outcomes: **pass** within the declared sampled-observation model, **fail** when an observed violation is established, or **insufficient** when missing data or uncertainty prevents a conclusion. Fail dominates unknown; unknown is never silently treated as pass.

[Live demo](https://lizhi-233.github.io/cyclertrace-verify/) · [CI](https://github.com/lizhi-233/cyclertrace-verify/actions/workflows/ci.yml) · [Architecture](docs/evidence.md)

## Quick start

In the demo choose 放电迟停 (delayed discharge), then 运行一致性验证 (run). The observed voltage at 2 s is already below the cutoff even with measurement error. Another sample at 4 s exceeds the 1 s delay allowance. Change 2.98 to 3.05 in the synthetic CSV and run again to obtain pass. Change the final 2.95 to 3.00 to see insufficient evidence.

Install the [MoonBit toolchain](https://www.moonbitlang.com/download). Tested: moon 0.1.20261218, moonc v1.0.0-rc3+59b6157b9, Linux x86-64.

```sh
git clone https://github.com/lizhi-233/cyclertrace-verify.git
cd cyclertrace-verify
moon check --target native --deny-warn
moon test --target native --deny-warn
moon test --target wasm-gc -p lizhi-233/cyclertrace_verify --deny-warn
moon run --target native cmd/main -- verify examples/cc_cv_rest.mcv examples/synthetic_pass.csv
moon run --target native cmd/main -- verify examples/cc_cv_rest.mcv examples/synthetic_bdf.csv --format bdf
moon run --target native cmd/main -- compile examples/cc_cv_rest.mcv --dot states.dot
moon run --target native cmd/main -- diff examples/cc_cv_rest.mcv examples/cc_cv_rest.mcv
moon build --target native --release
python3 scripts/smoke_cli.py
```

Use the built executable for exit codes: 0 pass/success, 1 violation, 2 insufficient, 3 invalid input/IO. Add `--report new.json` and `--findings new.csv` to single-trace verification; output paths must not exist. `batch PROTOCOL TRACE...` aggregates results. See CLI help.

## Offline browser

```sh
moon build --target wasm-gc --release web
node scripts/smoke_wasm.mjs
python3 scripts/build_demo.py
```

Open `dist/cyclertrace-verify.html` in a modern Chromium browser supporting Wasm-GC and JS String Builtins. The file embeds exactly the MoonBit engine, uses no server or remote resources, and provides state visualization, sampled current/voltage scatter plots and report download. No data is uploaded. Python packages the HTML only.

## Scope and evidence

Input is one cell/test per file. Generic and BDF column subsets are supported; vendor raw conversion and full BDF schema validation are intentionally out of scope. Required step constraints are explicit numeric intervals in A, V and s. A bounded sequence and nested repeats are supported, not conditional branching or general temporal logic. A maximum observation gap and absolute measurement error characterize the evidence model. No reordering, silent repairs, or current-sign step guessing. Step time, explicit boundary events, and optional trusted completeness assertions establish duration bounds. A pass does not prove unobserved between-sample behavior, physical safety, or protocol authenticity. See [protocol syntax](docs/protocol.md), [model](docs/verification-model.md), [API](docs/api.md), [validation](docs/validation.md), and [comparison](docs/pivot.md).

All bundled demonstration traces are labeled synthetic. A separate reproducible check processes the public SINTEF LANDT BDF measurement (25,162 rows, checksum pinned) against a **hypothesis, not independently known experimental ground truth**. Its result is insufficient. The original data are not bundled. The predecessor BatteryLab calculation prototype is isolated in `legacy/` and not claimed as new contribution.

Apache-2.0. Public source candidate 0.1.2. Registry ownership and release are pending. Test the packaged API with `python3 scripts/smoke_consumer.py` (add `--wasm-only` on Windows without MSVC). The two targets share 108 tests. Contradictory elapsed clocks now withhold duration and cutoff conclusions.


**v0.1.1:** invalidates prior reports on every input change, rejects stale file reads, fixes inward uncertainty rounding, zero underflow and contradictory cutoff timing, adds bounded input handling and independent oracle/large-file/browser regression tests. See [quality audit](docs/quality-audit.md), [resource limits](docs/protocol.md), [release checklist](docs/release-checklist.md), [changelog](CHANGELOG.md) and [AI disclosure](AI_DEVELOPMENT.md).
