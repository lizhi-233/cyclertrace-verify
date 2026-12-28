# API guide

The library module name is provisionally `mooncell/verify`. Import in `moon.pkg`:

```
import { "mooncell/verify" @verify }
```

Use `@verify.compile_protocol(text)` and `@verify.import_trace(csv_text, @verify.Generic)` or `@verify.Bdf`. Both return `Result[... , String]`; handle Err explicitly. Feed the typed Protocol and Trace to `@verify.verify(protocol, trace, complete_asserted=false)`. Pure deterministic computation; no network or file access. `complete_asserted` deliberately defaults false.

```moonbit
fn check(protocol_src : String, trace_src : String) -> Result[String, String] {
  let protocol = match @verify.compile_protocol(protocol_src) {
    Ok(p) => p
    Err(e) => return Err(e)
  }
  let trace = match @verify.import_trace(trace_src, Generic) {
    Ok(t) => t
    Err(e) => return Err(e)
  }
  let result = @verify.verify(protocol, trace)
  Ok(@verify.report_json(protocol, result).stringify(indent=2))
}
```

- Protocol.states: compiled one-based occurrence, Step with original DSL line, next_state (null/None terminal). Use compiler-produced Protocol and importer-produced Trace; do not manually construct invalid fields.
- Trace.observations: source row, physical line, optional step/time/current/voltage/elapsed/index, explicit event. Missing values stay None. import diagnostics distinct from protocol violation.
- Report.verdict: Pass / Fail / Insufficient. report.steps has matched unambiguous states, row span, duration and four predicate verdicts. report.findings contains complete diagnostics; use code and line, not message parsing, for programmatic decisions.
- `range_verdict`, `threshold_verdict`, `measured_interval`, `combine` expose pure evidence algebra. `parse_csv`, `csv_escape`, `csv_record` are reusable.
- `protocol_json`, `protocol_dot`, `report_json`, `findings_csv`, `diff_protocol` return serialization for diagnostics and integration.
- Generated interface: `pkg.generated.mbti` (regenerate via `moon info`). The `web` adapter exports verify_text through Wasm-GC; no independent JavaScript verification logic. CLI performs filesystem IO only.
- Module organization uses one composable pure library package with focused source files, separate native CLI and browser bridge. The project does not depend on non-core Mooncakes packages.


External consuming module: run `python3 scripts/smoke_consumer.py` (creates local package ZIP, extracts it to a temporary workspace, imports the module through a separate consumer using moon.work, then runs on native and Wasm-GC). This performs no registry install or publish. When an actual authorized owner/name is chosen, change the module/imports and registry-dependent examples; do not advertise `moon add mooncell/verify` as currently downloadable. See release-checklist.md.
